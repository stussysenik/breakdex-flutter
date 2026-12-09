import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:breakdex/l10n/gen/app_localizations.dart';
import 'package:breakdex/core/config/widgets/entitlement_gate_prompt.dart';
import 'package:breakdex/core/config/widgets/update_gate_prompt.dart';
import 'package:breakdex/core/design/theme.dart';
import 'package:breakdex/core/services/managed_album_reconciliation_service.dart';
import 'package:breakdex/core/services/boot_coordinator.dart';
import 'package:breakdex/core/services/settings_service.dart';
import 'package:breakdex/core/providers.dart';
import 'package:breakdex/core/sync/video_reliability_runtime.dart';
import 'package:breakdex/app/router.dart';

/// Shared scaffold messenger key so the app's startup-toast gate and anything
/// else that needs a root-level SnackBar can reach the same messenger.
final rootScaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

class BreakdexApp extends ConsumerWidget {
  const BreakdexApp({super.key});

  @override
  Widget build(final BuildContext context, final WidgetRef ref) {
    // Activate manifest sync — watches all DAOs and uploads manifest.json
    ref.watch(manifestSyncTriggerProvider);

    // Auto-retry asset sync when connectivity is restored.
    ref.watch(syncConnectivityTriggerProvider);

    // Reconcile managed Photos album copies with move archive state.
    ref.watch(managedAlbumLifecycleProvider);

    // Launch/runtime self-healing for recent cloud-backed videos.
    ref.watch(videoReliabilityLifecycleProvider);

    // Keep a rolling local DB backup so a regenerated sandbox can self-heal.
    // These three self-healing runtimes are native-only; their start() no-ops on
    // web (no Photos library, no on-disk SQLite file, no local video copies), so
    // watching them here is inert on web — the guard lives at the source in each
    // controller's start(), which is the chokepoint every caller funnels through
    // (BreakdexApp plus the report providers the startup-toast gate listens to).
    ref.watch(automaticDatabaseBackupLifecycleProvider);

    // Scheduled metadata → Drive backup (task 5.3). Native-only + flag-gated OFF
    // (kMetadataDriveBackupEnabled) so this is inert until the owner's Phase M
    // soak flips it on; the manual trigger works regardless.
    ref.watch(metadataBackupLifecycleProvider);

    final themeSetting = ref.watch(themeSettingProvider);
    final viewingMode = ref.watch(viewingModeProvider);
    final fontFamily = ref.watch(fontFamilyProvider);
    // Pack + per-role overrides, not the pre-pack colour providers: those bake
    // the classic fallback into their state, so feeding them here would override
    // the selected pack on every build (see `colorRoleOverridesProvider`).
    final colorPack = ref.watch(colorPackProvider);
    final colorOverrides = ref.watch(colorRoleOverridesProvider);
    final palette = ref.watch(accessiblePaletteProvider);
    final iconPack = ref.watch(iconPackProvider);

    return MaterialApp.router(
      onGenerateTitle: (final context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      scaffoldMessengerKey: rootScaffoldMessengerKey,
      theme: AppTheme.light(
        family: fontFamily,
        pack: colorPack,
        overrides: colorOverrides,
        viewingMode: viewingMode,
        palette: palette,
        iconPack: iconPack,
      ),
      darkTheme: AppTheme.dark(
        family: fontFamily,
        pack: colorPack,
        overrides: colorOverrides,
        viewingMode: viewingMode,
        palette: palette,
        iconPack: iconPack,
      ),
      themeMode: themeSetting.themeMode,
      routerConfig: appRouter,
      builder: (final context, final child) {
        // Config-driven update prompt, wired once at the app root. Inert at the
        // compiled defaults (running build vs min0/latest0 ⇒ UpdateGateNone), so
        // it is behaviour-safe until the owner publishes a minSupportedBuild /
        // latestBuild above the running build via remote config.
        return _BootGateOverlay(
          child: EntitlementGatePrompt(
            child: UpdateGatePrompt(
              child: _StartupReliabilityToastGate(child: child),
            ),
          ),
        );
      },
    );
  }
}

/// Overlay that shows a loading indicator until the core boot gates are cleared.
///
/// While the splash is visible it ticks ~12x/second so the progress bar
/// interpolates smoothly toward the device's historical time-to-ready (rather
/// than freezing between discrete gate completions) and shows a live ETA.
class _BootGateOverlay extends ConsumerStatefulWidget {
  const _BootGateOverlay({required this.child});
  final Widget child;

  @override
  ConsumerState<_BootGateOverlay> createState() => _BootGateOverlayState();
}

class _BootGateOverlayState extends ConsumerState<_BootGateOverlay> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(milliseconds: 80), (_) {
      if (!mounted) return;
      if (ref.read(bootCoordinatorProvider).isReadyForUI) {
        _ticker?.cancel();
        _ticker = null;
        return;
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(final BuildContext context) {
    final boot = ref.watch(bootCoordinatorProvider);

    // Once core gates are cleared, we show the app content.
    // Post-frame background work (migrations, etc.) happens while interactive.
    if (boot.isReadyForUI) {
      return Stack(
        children: [
          widget.child,
          if (!boot.isComplete)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: PreferredSize(
                preferredSize: const Size.fromHeight(2),
                child: LinearProgressIndicator(
                  value: boot.postFrameProgress,
                  backgroundColor: Colors.transparent,
                  color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.5),
                  minHeight: 2,
                ),
              ),
            ),
        ],
      );
    }

    // Determinate splash while core gates are clearing — real progress + ETA.
    final elapsed = DateTime.now().difference(boot.startTime);
    final progress = boot.interpolatedProgress(elapsed);
    final eta = boot.eta(elapsed);
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 40,
              height: 40,
              child: CircularProgressIndicator(
                value: progress > 0 ? progress : null,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '${(progress * 100).round()}%',
              style: theme.textTheme.bodySmall,
            ),
            if (boot.currentTask != null) ...[
              const SizedBox(height: 4),
              Text(
                boot.currentTask!,
                style: theme.textTheme.bodySmall,
              ),
            ],
            if (eta != null && eta.inMilliseconds > 250) ...[
              const SizedBox(height: 4),
              Text(
                '~${eta.inSeconds + 1}s',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.hintColor),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StartupReliabilityToastGate extends ConsumerStatefulWidget {
  const _StartupReliabilityToastGate({required this.child});

  final Widget? child;

  @override
  ConsumerState<_StartupReliabilityToastGate> createState() =>
      _StartupReliabilityToastGateState();
}

class _StartupReliabilityToastGateState
    extends ConsumerState<_StartupReliabilityToastGate> {
  int? _shownStartupReportEpoch;
  int? _shownManagedAlbumReportEpoch;

  @override
  Widget build(final BuildContext context) {
    ref.listen(videoReliabilityReportProvider, (_, final next) {
      final report = next.valueOrNull;
      if (report == null ||
          report.trigger != VideoReliabilityTrigger.startup ||
          !report.hasUserSignal) {
        return;
      }

      final epoch = report.completedAt.millisecondsSinceEpoch;
      if (_shownStartupReportEpoch == epoch) return;
      _shownStartupReportEpoch = epoch;
      _queueStartupSnackBar(report.snackBarMessage);
    });

    ref.listen(managedAlbumLifecycleReportProvider, (_, final next) {
      final report = next.valueOrNull;
      if (report == null ||
          report.trigger != ManagedAlbumReconcileTrigger.startup ||
          !report.hasStartupSignal) {
        return;
      }

      final epoch = report.completedAt.millisecondsSinceEpoch;
      if (_shownManagedAlbumReportEpoch == epoch) return;
      _shownManagedAlbumReportEpoch = epoch;
      _queueStartupSnackBar(report.snackBarMessage);
    });

    return widget.child ?? const SizedBox.shrink();
  }

  void _queueStartupSnackBar(final String message) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final messenger = rootScaffoldMessengerKey.currentState;
      if (messenger == null) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 4),
          behavior: SnackBarBehavior.floating,
        ),
      );
    });
  }
}
