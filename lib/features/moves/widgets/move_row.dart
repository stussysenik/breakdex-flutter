part of '../screens/move_list_screen.dart';

class _MoveRow extends ConsumerWidget {
  const _MoveRow({required this.move, required this.date, this.index = 0});

  final Move move;

  /// The move's effective date under the active sort, resolved by the sliver.
  final DateTime date;

  final int index;

  @override
  Widget build(final BuildContext context, final WidgetRef ref) {
    final state = LearningState.fromString(move.learningState);
    final stateLabels = ref.watch(learningStateLabelsProvider);
    final stateLabel = resolveLearningStateLabel(stateLabels, state);
    final stateColor = AppSemanticTheme.of(context).colorForState(state);
    final colorScheme = Theme.of(context).colorScheme;

    return Dismissible(
      key: ValueKey(move.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppSpacing.screenEdge),
        color: AppSemanticTheme.of(context).actionAgain,
        child: const AppIconView(AppIcon.delete, color: Colors.white),
      ),
      onDismissed: (_) {
        debugPrint(
          '[MoveRow] onDismissed moveId=${move.id} name="${move.name}"',
        );
        unawaited(HapticFeedback.heavyImpact());
        unawaited(_archiveMove(ref, context));
      },
      confirmDismiss: (final direction) async {
        debugPrint(
          '[MoveRow] confirmDismiss direction=$direction moveId=${move.id}',
        );
        return true;
      },
      child: RepaintBoundary(
        child: Semantics(
          identifier: 'move-row-${move.id}',
          label: '${move.name}, $stateLabel',
          button: true,
          child: InkWell(
            onTap: () => context.go('/moves/move/${move.id}'),
            child:
                Container(
                      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: colorScheme.surface,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: IntrinsicHeight(
                        child: Row(
                          children: [
                            Container(
                              width: 5,
                              decoration: BoxDecoration(
                                color: stateColor,
                                borderRadius: const BorderRadius.only(
                                  topLeft: Radius.circular(AppRadius.sm),
                                  bottomLeft: Radius.circular(AppRadius.sm),
                                ),
                              ),
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                  vertical: AppSpacing.sm,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            move.name,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTypography.bodyMedium
                                                .copyWith(
                                                  color: colorScheme.onSurface,
                                                ),
                                          ),
                                        ),
                                        if (move.videoPath == null &&
                                            move.contentHash == null) ...[
                                          const SizedBox(width: 6),
                                          AppIconView(
                                            AppIcon.videoOff,
                                            size: 14,
                                            color: colorScheme.secondary
                                                .withValues(alpha: 0.5),
                                          ),
                                        ] else if (move.videoPath == null &&
                                            move.contentHash != null) ...[
                                          const SizedBox(width: 6),
                                          AppIconView(
                                            AppIcon.download,
                                            size: 14,
                                            color: Theme.of(context).colorScheme.primary.withValues(
                                              alpha: 0.5,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: AppSpacing.xs),
                                    Wrap(
                                      spacing: AppSpacing.sm,
                                      runSpacing: AppSpacing.xs,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        if (move.category != 'default')
                                          _CategoryLabel(
                                            category: move.category,
                                          ),
                                        StatePill(state: state),
                                        LibraryDateLabel(date: date),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .animate()
                    .fadeIn(
                      duration: AppMotion.moderate01,
                      delay: Duration(milliseconds: index.clamp(0, 15) * 40),
                    )
                    .slideY(
                      begin: 0.03,
                      duration: AppMotion.moderate02,
                      delay: Duration(milliseconds: index.clamp(0, 15) * 40),
                    ),
          ),
        ),
      ),
    );
  }

  Future<void> _archiveMove(
    final WidgetRef ref,
    final BuildContext context,
  ) async {
    debugPrint('[MoveRow] ARCHIVING move: id=${move.id} name="${move.name}"');
    try {
      final repo = ref.read(moveRepositoryProvider);
      await repo.archive(move.id, reason: 'user_swipe');
      debugPrint('[MoveRow] Move ARCHIVED: id=${move.id} name="${move.name}"');
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('"${move.name}" moved to Recently Deleted'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              debugPrint(
                '[MoveRow] UNDO archive: id=${move.id} name="${move.name}"',
              );
              unawaited(_undoArchive(ref));
            },
          ),
          duration: const Duration(seconds: 5),
        ),
      );
    } on Object catch (e, stack) {
      debugPrint('[MoveRow] Archive FAILED: $e\n$stack');
    }
  }

  Future<void> _undoArchive(final WidgetRef ref) async {
    debugPrint('[MoveRow] RESTORING move: id=${move.id} name="${move.name}"');
    try {
      final repo = ref.read(moveRepositoryProvider);
      await repo.restore(move.id);
      debugPrint('[MoveRow] Move RESTORED: id=${move.id}');
    } on Object catch (e, stack) {
      debugPrint('[MoveRow] Restore FAILED: $e\n$stack');
    }
  }
}

/// Small color dot + category name shown inline on each move row/grid cell.
/// Replaces the old filter-chip approach — category is always visible without
/// needing to toggle a filter.
class _CategoryLabel extends ConsumerWidget {
  const _CategoryLabel({required this.category, this.overrideTextColor});

  final String category;
  final Color? overrideTextColor;

  @override
  Widget build(final BuildContext context, final WidgetRef ref) {
    final categories = ref.watch(categoriesProvider);
    final match = categories.where((final c) => c.name == category).firstOrNull;
    final dotColor = match?.color ?? Theme.of(context).colorScheme.secondary;
    final textColor =
        overrideTextColor ?? Theme.of(context).colorScheme.secondary;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
        ),
        const SizedBox(width: AppSpacing.xxs),
        Text(
          category,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.caption.copyWith(color: textColor),
        ),
      ],
    );
  }
}

/// Renders small dots representing the number of moves in a combo.
/// Caps at [_ComboRow._maxDots] and shows a "+N" overflow label.
class _MoveCountDots extends StatelessWidget {
  const _MoveCountDots({required this.count});

  final int count;

  @override
  Widget build(final BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final dotsToShow = count.clamp(0, _ComboRow._maxDots);
    final overflow = count - dotsToShow;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < dotsToShow; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.xs),
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary,
              shape: BoxShape.circle,
            ),
          ).animate().scale(
            begin: const Offset(0, 0),
            end: const Offset(1, 1),
            duration: AppMotion.fast02,
            delay: Duration(milliseconds: i * 20),
            curve: AppMotion.expressive,
          ),
        ],
        if (overflow > 0) ...[
          const SizedBox(width: AppSpacing.xs),
          Text(
            '+$overflow',
            style: AppTypography.caption.copyWith(color: colorScheme.secondary),
          ),
        ],
      ],
    );
  }
}
