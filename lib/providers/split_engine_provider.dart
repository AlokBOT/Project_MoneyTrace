/// MoneyTrace - Split Engine Provider
///
/// Riverpod state notifier for the live split calculation UI.
/// Manages the dynamic state during the "Lock and Recalculate" flow.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/participant_model.dart';
import '../services/split_engine_service.dart';

/// Provides the singleton SplitEngineService.
final splitEngineServiceProvider = Provider<SplitEngineService>((ref) {
  return SplitEngineService();
});

/// State class for the split adjustment UI.
class SplitState {
  final double totalBill;
  final String description;
  final List<Participant> participants;
  final bool isValid;
  final String? errorMessage;

  const SplitState({
    this.totalBill = 0,
    this.description = '',
    this.participants = const [],
    this.isValid = true,
    this.errorMessage,
  });

  SplitState copyWith({
    double? totalBill,
    String? description,
    List<Participant>? participants,
    bool? isValid,
    String? errorMessage,
  }) {
    return SplitState(
      totalBill: totalBill ?? this.totalBill,
      description: description ?? this.description,
      participants: participants ?? this.participants,
      isValid: isValid ?? this.isValid,
      errorMessage: errorMessage,
    );
  }
}

/// State notifier for managing the live split calculation.
class SplitNotifier extends StateNotifier<SplitState> {
  final SplitEngineService _engine;

  SplitNotifier(this._engine) : super(const SplitState());

  /// Initializes a new split with the given bill and contacts.
  void initializeSplit(double totalBill, String description, List<String> contacts) {
    final participants = _engine.initialSplit(totalBill, contacts);
    state = SplitState(
      totalBill: totalBill,
      description: description,
      participants: participants,
      isValid: true,
    );
  }

  /// Locks a participant's amount and recalculates.
  void lockAmount(String contactName, double amount) {
    final result = _engine.lockAndRecalculate(
      state.totalBill, state.participants, contactName, amount,
    );
    state = state.copyWith(
      participants: result.participants,
      isValid: result.isValid,
      errorMessage: result.errorMessage,
    );
  }

  /// Unlocks a participant and recalculates.
  void unlockAmount(String contactName) {
    final result = _engine.unlockAndRecalculate(
      state.totalBill, state.participants, contactName,
    );
    state = state.copyWith(
      participants: result.participants,
      isValid: result.isValid,
      errorMessage: result.errorMessage,
    );
  }

  /// Resets the split state.
  void reset() {
    state = const SplitState();
  }
}

/// Provider for the split state notifier.
final splitNotifierProvider =
    StateNotifierProvider<SplitNotifier, SplitState>((ref) {
  final engine = ref.watch(splitEngineServiceProvider);
  return SplitNotifier(engine);
});
