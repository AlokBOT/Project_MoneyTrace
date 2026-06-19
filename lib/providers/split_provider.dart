/// MoneyTrace - Split Provider
///
/// Riverpod state management for the bill-splitting UI.
/// Every mutation recalculates unlocked shares via [recalculateSplit].
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/split_user.dart';
import '../utils/split_logic.dart';

/// Immutable state snapshot for the split screen.
class SplitState {
  final double totalBill;
  final List<SplitUser> users;
  final String category;

  const SplitState({
    this.totalBill = 0.0,
    this.users = const [],
    this.category = 'Misc 📦',
  });

  SplitState copyWith({
    double? totalBill,
    List<SplitUser>? users,
    String? category,
  }) {
    return SplitState(
      totalBill: totalBill ?? this.totalBill,
      users: users ?? this.users,
      category: category ?? this.category,
    );
  }
}

/// Notifier that drives the bill-split state.
class SplitNotifier extends Notifier<SplitState> {
  @override
  SplitState build() => const SplitState();

  // ─── 1. Update Total Bill ───────────────────────────────────────
  void updateTotalBill(double amount) {
    // Reset all participants' isLocked status to false when total bill changes
    final resetUsers = state.users.map((u) => u.copyWith(isLocked: false)).toList();
    final updated = state.copyWith(totalBill: amount, users: resetUsers);
    state = _recalc(updated);
  }

  // ─── 1.5 Update Category ────────────────────────────────────────
  void updateCategory(String category) {
    state = state.copyWith(category: category);
  }

  // ─── 2. Add User ───────────────────────────────────────────────
  void addUser(SplitUser user) {
    // Avoid adding duplicates
    if (state.users.any((u) => u.id == user.id)) return;
    final updated = state.copyWith(users: [...state.users, user]);
    state = _recalc(updated);
  }

  // ─── 2.5 Set Users (For Templates) ─────────────────────────────
  void setUsers(List<SplitUser> newUsers) {
    final updated = state.copyWith(users: List.from(newUsers));
    state = _recalc(updated);
  }

  // ─── 3. Toggle Lock ────────────────────────────────────────────
  void toggleLock(String userId) {
    final updated = state.copyWith(
      users: state.users.map((u) {
        if (u.id == userId) return u.copyWith(isLocked: !u.isLocked);
        return u;
      }).toList(),
    );
    state = _recalc(updated);
  }

  // ─── 4. Update User Amount (auto-locks) ────────────────────────
  void updateUserAmount(String userId, double amount) {
    final updated = state.copyWith(
      users: state.users.map((u) {
        if (u.id == userId) {
          return u.copyWith(amount: amount, isLocked: true);
        }
        return u;
      }).toList(),
    );
    state = _recalc(updated);
  }

  /// Runs [recalculateSplit] and returns a new state with the result.
  SplitState _recalc(SplitState s) {
    return s.copyWith(
      users: recalculateSplit(s.totalBill, s.users),
    );
  }
}

/// Global provider for the split state.
final splitProvider = NotifierProvider<SplitNotifier, SplitState>(
  SplitNotifier.new,
);
