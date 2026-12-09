// H.8 lint triage — discarded_futures: intentional fire-and-forget (UI/provider side effects); the rule still guards new sync/codec files.
// ignore_for_file: discarded_futures

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:breakdex/features/moves/domain/move_creation.dart';
import 'package:breakdex/core/providers.dart';
import 'package:breakdex/core/services/storage_action_machine.dart';
import 'package:breakdex/features/moves/state/move_creation/machine.dart';

class MoveCreationNotifier extends Notifier<MoveCreationState> {
  late final MoveCreationMachine _machine;

  @override
  MoveCreationState build() {
    _machine = MoveCreationMachine();
    return Idle();
  }

  void start(final CreateMoveRequest request) {
    _send(StartCreation(request));
  }

  void _send(final MoveCreationEvent event) {
    final next = _machine.transition(state, event);
    if (next != null) {
      state = next;
      _executeEntryActions(next, event);
    }
  }

  void _executeEntryActions(final MoveCreationState s, final MoveCreationEvent e) {
    if (s is Hashing && e is StartCreation) {
      _runCreation(e.request);
    }
  }

  Future<void> _runCreation(final CreateMoveRequest request) async {
    final engine = ref.read(storageActionMachineProvider);
    
    // Listen for "Hot" progress updates
    final subscription = engine.progress.listen((final p) {
      _send(CreationProgress(p.progress));
    });

    try {
      final service = ref.read(moveCreationServiceProvider);
      final result = await service.createMove(request);
      _send(CreationSuccess(result));
    } on Object catch (e) {
      _send(CreationError(e.toString()));
    } finally {
      await subscription.cancel();
    }
  }
}

final moveCreationStateProvider = NotifierProvider<MoveCreationNotifier, MoveCreationState>(
  MoveCreationNotifier.new,
);
