// H.8 lint triage — discarded_futures: intentional fire-and-forget (UI/provider side effects); the rule still guards new sync/codec files.
// ignore_for_file: discarded_futures

part of '../providers.dart';

// ---------------------------------------------------------------------------
// Asset Sync Engine — content-addressable video backup & sync
// ---------------------------------------------------------------------------

/// DAO for the content-addressable asset manifest.
final assetManifestDaoProvider = Provider<AssetManifestDao>((final ref) {
  return ref.watch(databaseProvider).assetManifestDao;
});

/// DAO for tracking asset copies across storage providers.
final assetCopiesDaoProvider = Provider<AssetCopiesDao>((final ref) {
  return ref.watch(databaseProvider).assetCopiesDao;
});

/// Where one asset's bytes live and which way they are moving, derived live
/// from the copy ledger. One stream per content hash; the reduction to a
/// residency statement is a pure function, so the display rules are tested
/// without a database (`asset_residency_test.dart`).
final assetResidencyProvider =
    StreamProvider.family<AssetResidency, String>((final ref, final hash) {
  return ref.watch(assetCopiesDaoProvider).watchByHash(hash).map(
        (final rows) => describeResidency(
          rows.map(
            (final r) => AssetCopyFact(provider: r.provider, status: r.status),
          ),
        ),
      );
});

/// DAO for the sync operation queue.
final syncOperationsDaoProvider = Provider<SyncOperationsDao>((final ref) {
  return ref.watch(databaseProvider).syncOperationsDao;
});

/// SHA-256 hashing service (runs in background isolates).
final assetHashServiceProvider = Provider<AssetHashService>((final ref) {
  return AssetHashService();
});

/// Network policy for sync transfer decisions.
final networkPolicyProvider = Provider<NetworkPolicy>((final ref) {
  return NetworkPolicy(ref.watch(sharedPreferencesProvider));
});

/// Two-copy enforcement guard.
final safetyGuardProvider = Provider<SafetyGuard>((final ref) {
  return SafetyGuard(
    ref.watch(assetManifestDaoProvider),
    ref.watch(assetCopiesDaoProvider),
  );
});

/// Configured cloud providers — watches sync_providers table and instantiates
/// the corresponding [CloudProvider] subclass for each enabled row.
final cloudProvidersProvider = StreamProvider<List<CloudProvider>>((final ref) {
  return ref.watch(syncProvidersDaoProvider).watchAll().map((final rows) {
    final providers = <CloudProvider>[];
    for (final row in rows) {
      if (!row.enabled) continue;
      switch (row.providerType) {
        case 'icloud':
          providers.add(ICloudProvider());
        case 'gdrive':
          final gdriveProvider = GDriveProvider();
          // Restore cached folder ID from config to skip lookup
          if (row.configJson != null) {
            try {
              final config =
                  (jsonDecode(row.configJson!) as Map<String, dynamic>);
              gdriveProvider.configFolderId = config['folderId'] as String?;
            } on Object catch (_) {}
          }
          providers.add(gdriveProvider);
        case 's3':
          // Structural provider only: registration completes the registry. Real
          // SigV4/multipart I/O is a separate, owner-credential-gated task, so no
          // setup UI creates this row yet and the sync engine must not treat an
          // S3 row as a verified sink until that lands.
          if (row.configJson != null) {
            try {
              final config = S3ProviderConfig.fromJson(
                jsonDecode(row.configJson!) as Map<String, dynamic>,
              );
              providers.add(S3Provider(config: config));
            } on Object catch (_) {
              // Malformed config: skip this sink; other providers still load.
            }
          }
          break;
        default:
          break;
      }
    }
    return providers;
  });
});

/// Metadata Drive-backup service (task 5.3), or null until a `gdrive` provider
/// is configured + the sync engine has one to write through. Sink = the user's
/// own Drive quota; payload = the tombstone-inclusive v10 JSON export.
final metadataBackupServiceProvider = Provider<MetadataBackupService?>((
  final ref,
) {
  final providers = ref.watch(cloudProvidersProvider).valueOrNull ?? [];
  CloudProvider? gdrive;
  for (final p in providers) {
    if (p.providerType == 'gdrive') {
      gdrive = p;
      break;
    }
  }
  if (gdrive == null) return null;
  return MetadataBackupService(
    ref.watch(databaseProvider),
    ref.watch(sharedPreferencesProvider),
    gdrive,
  );
});

/// Activates the scheduled metadata backup (launch + app-pause). No-op unless
/// [kMetadataDriveBackupEnabled] is flipped on post-soak; the manual trigger via
/// [metadataBackupServiceProvider] works regardless.
final metadataBackupLifecycleProvider = Provider<void>((final ref) {
  final controller = MetadataBackupController(
    resolve: () async => ref.read(metadataBackupServiceProvider),
  );
  controller.start();
  ref.onDispose(() {
    unawaited(controller.dispose());
  });
});

/// Main asset sync engine orchestrator.
final assetSyncEngineProvider = Provider<asset_sync.AssetSyncEngine>((final ref) {
  final engine = asset_sync.AssetSyncEngine(
    manifestDao: ref.watch(assetManifestDaoProvider),
    copiesDao: ref.watch(assetCopiesDaoProvider),
    opsDao: ref.watch(syncOperationsDaoProvider),
    hashService: ref.watch(assetHashServiceProvider),
    networkPolicy: ref.watch(networkPolicyProvider),
    safetyGuard: ref.watch(safetyGuardProvider),
    providers: ref.watch(cloudProvidersProvider).valueOrNull ?? [],
    syncDao: ref.watch(syncDaoProvider),
  );
  ref.onDispose(() => engine.dispose());
  return engine;
});

/// Reactive stream of sync progress for UI display.
final assetSyncProgressProvider = StreamProvider<asset_sync.SyncProgress>((
  final ref,
) {
  return ref.watch(assetSyncEngineProvider).progressStream;
});

/// Dev-only diagnostics over the video-backup tables (manifest, copies, ops).
final syncDiagnosticsProvider = Provider<SyncDiagnostics>((final ref) {
  return SyncDiagnostics(ref.watch(databaseProvider));
});

/// Reconciles `asset_copies` against disk truth — inserts the `local` rows a
/// legacy import never wrote, so an on-disk asset stops reading a copy short.
final localCopyReconcilerProvider = Provider<LocalCopyReconciler>((final ref) {
  return LocalCopyReconciler(
    manifestDao: ref.watch(assetManifestDaoProvider),
    copiesDao: ref.watch(assetCopiesDaoProvider),
  );
});

/// Restores quarantined orphans — zero-owner manifests whose bytes survive in
/// `.lost+found` (design D11, task 4.8). Dev-panel-invoked, never automatic.
final orphanRestoreServiceProvider = Provider<OrphanRestoreService>((final ref) {
  return OrphanRestoreService(
    db: ref.watch(databaseProvider),
    moveRepository: ref.watch(moveRepositoryProvider),
  );
});

/// Integrity verifier for periodic file re-hashing.
final integrityVerifierProvider = Provider<IntegrityVerifier>((final ref) {
  return IntegrityVerifier(
    ref.watch(assetManifestDaoProvider),
    ref.watch(assetCopiesDaoProvider),
    ref.watch(assetHashServiceProvider),
  );
});

/// Legacy asset migration (v9 → v10 schema).
final legacyAssetMigrationProvider = Provider<LegacyAssetMigration>((final ref) {
  return LegacyAssetMigration(
    movesDao: ref.watch(movesDaoProvider),
    manifestDao: ref.watch(assetManifestDaoProvider),
    copiesDao: ref.watch(assetCopiesDaoProvider),
    hashService: ref.watch(assetHashServiceProvider),
    db: ref.watch(databaseProvider),
  );
});

/// Tombstone cleaner for 30-day grace period cleanup.
final tombstoneCleanerProvider = Provider<TombstoneCleaner>((final ref) {
  return TombstoneCleaner(
    manifestDao: ref.watch(assetManifestDaoProvider),
    copiesDao: ref.watch(assetCopiesDaoProvider),
    opsDao: ref.watch(syncOperationsDaoProvider),
    providers: ref.watch(cloudProvidersProvider).valueOrNull ?? [],
  );
});

/// Background sync manager.
final backgroundSyncManagerProvider = Provider<BackgroundSyncManager>((final ref) {
  return BackgroundSyncManager();
});

/// Post-import hook: hash → manifest → copy → queue upload → sync cycle.
final videoImportSyncHookProvider = Provider<VideoImportSyncHook>((final ref) {
  return VideoImportSyncHook(
    hashService: ref.watch(assetHashServiceProvider),
    manifestDao: ref.watch(assetManifestDaoProvider),
    copiesDao: ref.watch(assetCopiesDaoProvider),
    movesDao: ref.watch(movesDaoProvider),
    syncEngine: ref.watch(assetSyncEngineProvider),
    connectivityService: ref.watch(connectivityServiceProvider),
  );
});

// ---------------------------------------------------------------------------
// Manifest sync — debounced upload of manifest.json to cloud storage
// ---------------------------------------------------------------------------

/// Serializes the full library into a compact manifest.json for web viewer.
final manifestSerializerProvider = Provider<ManifestSerializer>((final ref) {
  return ManifestSerializer(
    movesDao: ref.watch(movesDaoProvider),
    combosDao: ref.watch(combosDaoProvider),
    fsrsCardsDao: ref.watch(fsrsCardsDaoProvider),
    reviewsDao: ref.watch(reviewsDaoProvider),
    decksDao: ref.watch(decksDaoProvider),
    db: ref.watch(databaseProvider),
    prefs: ref.watch(sharedPreferencesProvider),
  );
});

/// Debounced manifest uploader — triggers 5s after last metadata change.
final manifestSyncServiceProvider = Provider<ManifestSyncService>((final ref) {
  final service = ManifestSyncService(
    serializer: ref.watch(manifestSerializerProvider),
    getProviders: () => ref.read(cloudProvidersProvider).valueOrNull ?? [],
  );
  ref.onDispose(() => service.dispose());
  return service;
});

/// Reactive trigger: watches all metadata streams and notifies manifest sync.
/// This provider exists solely for its side effect — reading it activates
/// the watch subscriptions that drive manifest uploads.
///
/// Must be read once at app startup (e.g., in BreakdexApp.build) to activate.
final manifestSyncTriggerProvider = Provider<void>((final ref) {
  final syncService = ref.watch(manifestSyncServiceProvider);

  void onChange() => syncService.onMetadataChanged();

  final db = ref.watch(databaseProvider);

  // Every stream whose table contributes to the manifest. Missing any of these
  // means edits to that table never re-upload the manifest, so the web mirror
  // shows a stale structure. Combo/set membership, ordering, notes and plans
  // were previously unwatched — reordering or re-linking a combo silently went
  // unsynced. The 5s upload debounce coalesces bursts across all of them.
  final subscriptions = <StreamSubscription<Object?>>[
    ref.watch(movesDaoProvider).watchAll().listen((_) => onChange()),
    ref.watch(combosDaoProvider).watchAll().listen((_) => onChange()),
    ref.watch(fsrsCardsDaoProvider).watchAll().listen((_) => onChange()),
    ref.watch(reviewsDaoProvider).watchAll().listen((_) => onChange()),
    // Combo membership + ordering (sequenceIndex) and set membership.
    db.select(db.comboMoves).watch().listen((_) => onChange()),
    db.select(db.decks).watch().listen((_) => onChange()),
    db.select(db.deckMoves).watch().listen((_) => onChange()),
    // Journal notes and practice plans.
    db.select(db.comboNoteEntries).watch().listen((_) => onChange()),
    db.select(db.comboPlans).watch().listen((_) => onChange()),
  ];

  ref.onDispose(() {
    for (final sub in subscriptions) {
      sub.cancel();
    }
  });
});

// ---------------------------------------------------------------------------
// iCloud availability + onboarding
// ---------------------------------------------------------------------------

/// Auto-detect iCloud on device (no DB write, just checks entitlement).
final iCloudAvailableProvider = FutureProvider<bool>((final ref) async {
  if (!Platform.isIOS) return false;
  return ICloudProvider().authenticate();
});

/// Whether the sync onboarding card has been shown/dismissed.
final syncOnboardingShownProvider = StateProvider<bool>((final ref) {
  return ref
          .watch(sharedPreferencesProvider)
          .getBool('sync_onboarding_shown') ??
      false;
});

/// One-tap iCloud setup orchestrator.
final iCloudSetupProvider = Provider<ICloudSetupService>((final ref) {
  return ICloudSetupService(
    syncProvidersDao: ref.watch(syncProvidersDaoProvider),
  );
});

/// Google Drive OAuth setup orchestrator.
final gDriveSetupProvider = Provider<GDriveSetupService>((final ref) {
  return GDriveSetupService(
    syncProvidersDao: ref.watch(syncProvidersDaoProvider),
  );
});

/// Email of the Google account holding video backups — silent-read when a
/// session is restorable, configJson cache offline; null when Drive isn't
/// connected. Re-resolves whenever the provider rows change.
final gdriveAccountEmailProvider = FutureProvider<String?>((final ref) async {
  ref.watch(cloudProvidersProvider);
  return ref.watch(gDriveSetupProvider).connectedAccountEmail();
});

/// True on Flutter Web. A provider (not a direct kIsWeb read) so widget tests
/// can exercise the web-only degraded affordances on the VM.
final isWebPlatformProvider = Provider<bool>((final _) => kIsWeb);

// ---------------------------------------------------------------------------
// Free Up Space — local storage management
// ---------------------------------------------------------------------------

/// Space manager for analyzing and freeing local video copies.
final spaceManagerProvider = Provider<SpaceManager>((final ref) {
  return SpaceManager(
    manifestDao: ref.watch(assetManifestDaoProvider),
    copiesDao: ref.watch(assetCopiesDaoProvider),
    safetyGuard: ref.watch(safetyGuardProvider),
  );
});

/// Triggers an asset sync cycle when connectivity changes from offline → online.
/// Must be watched in BreakdexApp.build to activate.
final syncConnectivityTriggerProvider = Provider<void>((final ref) {
  final connectivityService = ref.watch(connectivityServiceProvider);
  ConnectionType? previousType;
  var hasSeenInitialType = false;

  final sub = connectivityService.connectionTypeStream.listen((final type) {
    if (!hasSeenInitialType) {
      hasSeenInitialType = true;
      previousType = type;
      return;
    }

    final wasOffline = previousType == ConnectionType.none;
    final nowOnline = type != ConnectionType.none;
    final changed = previousType != type;
    previousType = type;

    if (changed && wasOffline && nowOnline) {
      debugPrint('[SyncConnectivity] Back online ($type) — triggering sync');
      try {
        ref.read(assetSyncEngineProvider).runSyncCycle(type);
      } on Object catch (e) {
        debugPrint('[SyncConnectivity] Sync trigger failed: $e');
      }
    }
  });

  Future<void>.microtask(() async {
    if (hasSeenInitialType) return;
    previousType = await connectivityService.checkType();
    hasSeenInitialType = true;
  });

  ref.onDispose(() => sub.cancel());
});

// ---------------------------------------------------------------------------
// Sync Health — at-a-glance sync status for settings UI
// ---------------------------------------------------------------------------

/// Overall sync health for the settings badge.
enum SyncHealth {
  /// All assets backed up to cloud.
  allSynced,

  /// Sync engine is actively transferring.
  syncing,

  /// There are queued uploads waiting.
  pendingUpload,

  /// One or more operations have failed.
  error,

  /// No cloud providers configured.
  noProviders,
}

/// Live count of assets still below the copy minimum — the persistent Drift
/// truth behind sync health (design D1), independent of engine mood.
final underprotectedCountProvider = StreamProvider<int>((final ref) {
  return ref.watch(assetManifestDaoProvider).watchUnderprotectedCount();
});

/// Assets that hold a verified cloud copy, so the library can offer a restore
/// affordance only where the bytes can actually be fetched back (task 5.3).
final restorableAssetHashesProvider =
    StreamProvider<Set<String>>((final ref) {
  return ref.watch(assetCopiesDaoProvider).watchRestorableHashes();
});

/// Live per-asset backup state for the Sync Status detail list — read-only
/// over the manifest, its copies, and the operation queue.
final assetSyncDetailsProvider =
    StreamProvider<List<AssetSyncDetail>>((final ref) {
  return ref.watch(assetManifestDaoProvider).watchSyncDetails();
});

/// Computed provider: provider config + engine state + persistent protection
/// state → single health enum (design D1). The engine's progress stream only
/// signals "busy right now"; the verdict `allSynced` is derived from the
/// database count and can never appear while any live asset lacks a verified
/// cloud copy — there is no unemitted-stream default.
final syncHealthProvider = Provider<SyncHealth>((final ref) {
  final providers = ref.watch(cloudProvidersProvider).valueOrNull ?? [];
  if (providers.isEmpty) return SyncHealth.noProviders;

  final engineState = ref.watch(assetSyncProgressProvider).valueOrNull?.state;
  if (engineState == asset_sync.SyncEngineState.uploading ||
      engineState == asset_sync.SyncEngineState.downloading ||
      engineState == asset_sync.SyncEngineState.hashing ||
      engineState == asset_sync.SyncEngineState.verifying) {
    return SyncHealth.syncing;
  }

  final underprotected = ref.watch(underprotectedCountProvider).valueOrNull;
  // Count not read from Drift yet — report "checking", never a defaulted
  // allSynced.
  if (underprotected == null) return SyncHealth.syncing;
  if (underprotected > 0) return SyncHealth.pendingUpload;

  if (engineState == asset_sync.SyncEngineState.error) return SyncHealth.error;
  return SyncHealth.allSynced;
});

/// On-demand downloader for re-downloading freed videos from cloud.
final onDemandDownloaderProvider = Provider<OnDemandDownloader>((final ref) {
  return OnDemandDownloader(
    manifestDao: ref.watch(assetManifestDaoProvider),
    copiesDao: ref.watch(assetCopiesDaoProvider),
    hashService: ref.watch(assetHashServiceProvider),
    getProviders: () => ref.read(cloudProvidersProvider).valueOrNull ?? [],
    syncDao: ref.watch(syncDaoProvider),
  );
});

/// Controller for user-initiated cloud video retrieval.
final videoRetrievalControllerProvider = Provider<VideoRetrievalController>((
  final ref,
) {
  final controller = VideoRetrievalController(
    retriever: ref.watch(onDemandDownloaderProvider),
    manifestDao: ref.watch(assetManifestDaoProvider),
    networkPolicy: ref.watch(networkPolicyProvider),
    getConnectionType: () => ref.read(connectivityServiceProvider).checkType(),
    connectionTypeStream: ref
        .watch(connectivityServiceProvider)
        .connectionTypeStream,
    provenanceJournal: ref.watch(provenanceJournalServiceProvider),
    syncDao: ref.watch(syncDaoProvider),
    clock: ref.watch(appClockProvider),
  );
  ref.onDispose(controller.dispose);
  return controller;
});

final videoRetrievalStatusProvider =
    StreamProvider.family<VideoRetrievalSnapshot, String>((final ref, final contentHash) {
      return ref.watch(videoRetrievalControllerProvider).watch(contentHash);
    });

final videoReliabilityRuntimeProvider = Provider<VideoReliabilityRuntime>((
  final ref,
) {
  final runtime = VideoReliabilityRuntime(
    movesDao: ref.watch(movesDaoProvider),
    moveRepository: ref.watch(moveRepositoryProvider),
    videoService: ref.watch(videoServiceProvider),
    retrievalController: ref.watch(videoRetrievalControllerProvider),
    connectionTypeStream: ref
        .watch(connectivityServiceProvider)
        .connectionTypeStream,
  );
  ref.onDispose(() {
    unawaited(runtime.dispose());
  });
  return runtime;
});

final videoReliabilityLifecycleProvider = Provider<void>((final ref) {
  ref.watch(videoReliabilityRuntimeProvider).start();
});

final videoReliabilityReportProvider = StreamProvider<VideoReliabilityReport>((
  final ref,
) {
  final runtime = ref.watch(videoReliabilityRuntimeProvider);
  final latest = runtime.latestReport;
  if (latest == null) {
    return runtime.reports;
  }
  return Stream<VideoReliabilityReport>.multi((final controller) {
    controller.add(latest);
    final sub = runtime.reports.listen(
      controller.add,
      onError: controller.addError,
    );
    controller.onCancel = sub.cancel;
  });
});
