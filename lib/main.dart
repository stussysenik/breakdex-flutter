import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:breakdex/core/database/database.dart';
import 'package:breakdex/core/providers.dart';
import 'package:breakdex/app/app.dart';
import 'package:breakdex/core/services/automation_fixture_service.dart';
import 'package:breakdex/core/services/database_recovery_service.dart';
import 'package:breakdex/core/services/video_path_resolver.dart';
import 'package:breakdex/core/services/video_storage_gate.dart';
import 'package:breakdex/core/services/fsrs_migration_service.dart';
import 'package:breakdex/core/services/provenance_journal_service.dart';
import 'package:breakdex/core/services/settings_service.dart';
import 'package:breakdex/core/sync/asset_hash_service.dart';
import 'package:breakdex/core/sync/legacy_asset_migration.dart';
import 'package:breakdex/core/utils/diagnostics.dart';
import 'package:breakdex/core/services/storage_janitor.dart';
import 'package:breakdex/core/services/boot_coordinator.dart';

// Re-exported for consumers (e.g. patrol_test) that import main.dart and
// reference the root app widget. The widget itself lives in lib/app/app.dart.
export 'package:breakdex/app/app.dart' show BreakdexApp, rootScaffoldMessengerKey;

/// Create a timestamped backup of the database file before migrations run.
Future<void> _backupDatabaseIfNeeded(
  final SharedPreferences prefs,
  final DatabaseRecoveryService recoveryService,
  final ProvenanceJournalService provenanceJournal,
) async {
  final lastBackupSchema = prefs.getInt('last_backup_schema') ?? 0;
  const currentSchema = 19;

  try {
    final createdBackup = await recoveryService.createRollingBackupIfDue(
      force: lastBackupSchema < currentSchema,
    );
    await provenanceJournal.log(
      scope: 'database_recovery',
      eventType: createdBackup ? 'backup_created' : 'backup_skipped',
      status: createdBackup ? 'created' : 'skipped',
      entityType: 'database',
      entityId: DatabaseRecoveryService.databaseFilename,
      message: createdBackup
          ? 'Rolling database backup created.'
          : 'Rolling database backup not needed.',
    );
    if (lastBackupSchema < currentSchema) {
      await prefs.setInt('last_backup_schema', currentSchema);
    }
  } on Object catch (error) {
    unawaited(
      provenanceJournal.log(
        scope: 'database_recovery',
        eventType: 'backup_failed',
        status: 'failed',
        entityType: 'database',
        entityId: DatabaseRecoveryService.databaseFilename,
        message: 'Rolling database backup failed: $error',
      ),
    );
  }
}

/// Open database with crash recovery.
Future<AppDatabase> _openDatabaseSafely(
  final DatabaseRecoveryService recoveryService,
  final ProvenanceJournalService provenanceJournal,
) async {
  Future<AppDatabase> openAndSmokeTest() async {
    final db = AppDatabase();
    try {
      await db.movesDao.count();
      return db;
    } catch (_) {
      await db.close();
      rethrow;
    }
  }

  // On web the database is OPFS-backed (WasmDatabase); the on-disk backup/
  // restore recovery and the file-based provenance journal are native-only, so
  // open directly and skip them (visible degradation — no fake backups).
  if (kIsWeb) {
    return openAndSmokeTest();
  }

  try {
    final db = await openAndSmokeTest();
    await provenanceJournal.log(
      scope: 'database_recovery',
      eventType: 'database_opened',
      status: 'ready',
      entityType: 'database',
      entityId: DatabaseRecoveryService.databaseFilename,
      message: 'Primary database opened successfully.',
    );
    return db;
  } on Object catch (e) {
    debugPrint('DB init failed ($e) — attempting backup recovery');
    await provenanceJournal.log(
      scope: 'database_recovery',
      eventType: 'database_open_failed',
      status: 'failed',
      entityType: 'database',
      entityId: DatabaseRecoveryService.databaseFilename,
      message: 'Primary database open failed: $e',
    );
    try {
      await recoveryService.stashPrimaryAsCorrupt();
      final backups = await recoveryService.listBackupFilesNewestFirst();
      for (final backup in backups) {
        try {
          await provenanceJournal.log(
            scope: 'database_recovery',
            eventType: 'backup_restore_attempted',
            status: 'attempting',
            entityType: 'database_backup',
            entityId: p.basename(backup.path),
            message: 'Attempting database restore from backup.',
          );
          await recoveryService.replacePrimaryWithBackup(backup);
          final db = await openAndSmokeTest();
          await provenanceJournal.log(
            scope: 'database_recovery',
            eventType: 'backup_restored',
            status: 'restored',
            entityType: 'database_backup',
            entityId: p.basename(backup.path),
            message: 'Database restored from backup successfully.',
          );
          return db;
        } on Object catch (backupError) {
          debugPrint(
            'Backup restore failed for ${p.basename(backup.path)}: $backupError',
          );
          await provenanceJournal.log(
            scope: 'database_recovery',
            eventType: 'backup_restore_failed',
            status: 'failed',
            entityType: 'database_backup',
            entityId: p.basename(backup.path),
            message: 'Database restore failed: $backupError',
          );
          await recoveryService.deletePrimaryDatabase();
        }
      }
    } on Object catch (_) {}
    debugPrint('No readable backup found — creating fresh database');
    await provenanceJournal.log(
      scope: 'database_recovery',
      eventType: 'fresh_database_created',
      status: 'created',
      entityType: 'database',
      entityId: DatabaseRecoveryService.databaseFilename,
      message: 'No readable backup remained. Created a fresh database.',
    );
    return AppDatabase();
  }
}

/// Run FSRS data migrations after the first frame has rendered.
Future<void> _runMigrations(final AppDatabase db, final SharedPreferences prefs) async {
  try {
    await FsrsMigrationService.migrateIfNeeded(
      movesDao: db.movesDao,
      fsrsCardsDao: db.fsrsCardsDao,
      prefs: prefs,
    );

    await FsrsMigrationService.migrateComboCards(
      combosDao: db.combosDao,
      fsrsCardsDao: db.fsrsCardsDao,
      prefs: prefs,
    );

    await FsrsMigrationService.ensureIntegrity(
      movesDao: db.movesDao,
      fsrsCardsDao: db.fsrsCardsDao,
      combosDao: db.combosDao,
      prefs: prefs,
    );
  } on Object catch (e) {
    debugPrint('Post-frame migration failed: $e');
  }
}

void main() async {
  final stopwatch = Stopwatch()..start();
  WidgetsFlutterBinding.ensureInitialized();

  DiagnosticsLog.configure(
    threshold: kDebugMode ? LogLevel.trace : LogLevel.info,
    // Retain more than we print, in every build. A release user reporting "sync
    // did nothing" cannot re-run with a higher verbosity, so the detail has to
    // already be in the buffer when they hit Copy diagnostics.
    captureThreshold: LogLevel.debug,
  );
  DiagnosticsLog.setSubsystemThreshold('SwingDetector', LogLevel.trace);
  DiagnosticsLog.setSubsystemThreshold('Party', LogLevel.trace);
  DiagnosticsLog.setSubsystemThreshold('Party(Move)', LogLevel.trace);
  DiagnosticsLog.setSubsystemThreshold('Party(Combo)', LogLevel.trace);
  DiagnosticsLog.setSubsystemThreshold('ShakeDetector', LogLevel.trace);
  DiagnosticsLog.setSubsystemThreshold('VideoPathResolver', LogLevel.trace);
  DiagnosticsLog.setSubsystemThreshold('QuickVideoViewer', LogLevel.trace);
  DiagnosticsLog.info('Boot', 'Breakdex startup — diagnostics online');

  // 1. Initialize synchronous-ish core dependencies first
  final sharedPrefs = await SharedPreferences.getInstance();
  final provenanceJournal = ProvenanceJournalService();
  final recoveryService = DatabaseRecoveryService();

  // 2. Open database with recovery logic.
  // The rolling-backup + restore machinery reads and writes the on-disk SQLite
  // file and is native-only; on web the database lives in OPFS (WasmDatabase)
  // with no file to back up, so these steps are skipped (visible degradation).
  var restoredPrimary = false;
  if (!kIsWeb) {
    restoredPrimary =
        await recoveryService.restoreLatestBackupIfPrimaryUnavailable();
    await _backupDatabaseIfNeeded(sharedPrefs, recoveryService, provenanceJournal);
  }
  final db = await _openDatabaseSafely(recoveryService, provenanceJournal);

  // 3. Create THE container with all final instances
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(sharedPrefs),
      databaseProvider.overrideWithValue(db),
      databaseRecoveryServiceProvider.overrideWithValue(recoveryService),
      provenanceJournalServiceProvider.overrideWithValue(provenanceJournal),
    ],
  );

  final boot = container.read(bootCoordinatorProvider.notifier);
  boot.completeGate(BootGate.database);
  boot.completeGate(BootGate.recovery, detail: restoredPrimary ? 'restored' : 'skipped');
  boot.completeGate(BootGate.preferences);

  // 4. Initialize async plugins in parallel. The on-disk video path/storage
  // services are native-only; on web their gates complete immediately as
  // skipped so the UI becomes ready without them.
  if (kIsWeb) {
    boot.completeGate(BootGate.videoResolver, detail: 'skipped-web');
    boot.completeGate(BootGate.storageGate, detail: 'skipped-web');
  } else {
    unawaited(VideoPathResolver.initialize()
        .then((_) => boot.completeGate(BootGate.videoResolver)));
    unawaited(VideoStorageGate.initialize()
        .then((_) => boot.completeGate(BootGate.storageGate)));
  }

  final automation = AutomationFixtureService();
  await automation.pinSemanticsIfRequested();
  await automation.seedIfRequested(db, prefs: sharedPrefs);

  // --- Global error handlers ---
  FlutterError.onError = (final details) {
    FlutterError.presentError(details);
    unawaited(
      provenanceJournal.log(
        scope: 'crash',
        eventType: 'flutter_error',
        status: 'captured',
        message: details.exceptionAsString(),
      ),
    );
  };
  PlatformDispatcher.instance.onError = (final error, final stack) {
    unawaited(
      provenanceJournal.log(
        scope: 'crash',
        eventType: 'platform_error',
        status: 'captured',
        message: '$error',
      ),
    );
    return true;
  };

  // Global error widget for production resilience
  ErrorWidget.builder = (final details) => Material(
    color: Colors.transparent,
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Text(
            details.exceptionAsString(),
            style: TextStyle(color: Colors.red[400], fontSize: 14),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    ),
  );

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const BreakdexApp(),
    ),
  );
  // BreakdexApp + boot/reliability overlays live in lib/app/app.dart.

  // Run deferred startup work after the first frame renders
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    // Run FSRS migrations
    try {
      await _runMigrations(db, sharedPrefs);
      boot.completeGate(BootGate.migrations);
    } on Object catch (e) {
      debugPrint('FSRS migration failed: $e');
    }

    // Reconcile Filesystem with Database Truth (The Janitor)
    try {
      await container.read(storageJanitorProvider).reconcile();
      boot.completeGate(BootGate.healing);
    } on Object catch (e) {
      debugPrint('Storage reconciliation failed: $e');
    }

    // Migrate existing videos into the content-addressable manifest.
    try {
      final migration = LegacyAssetMigration(
        movesDao: db.movesDao,
        manifestDao: db.assetManifestDao,
        copiesDao: db.assetCopiesDao,
        hashService: AssetHashService(),
        db: db,
      );
      await for (final progress in migration.migrate()) {
        if (progress.currentMoveName != null) {
          debugPrint(
            'Legacy asset migration: ${progress.completed}/${progress.total}'
            ' — ${progress.currentMoveName}',
          );
        }
      }
      boot.completeGate(BootGate.legacyMigration);
    } on Object catch (e) {
      debugPrint('Legacy asset migration failed: $e');
    }
    
    DiagnosticsLog.info('Boot', 'App startup completed in ${stopwatch.elapsedMilliseconds}ms');
    stopwatch.stop();
  });
}
