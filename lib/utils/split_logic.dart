/// MoneyTrace - Split Logic Utility
///
/// Pure function that implements the "Lock and Recalculate" algorithm.
/// Locked users keep their amount; the remainder is divided equally
/// among unlocked users.
library;

import '../models/split_user.dart';

/// Recalculates the split for a bill.
///
/// 1. Sums the [amount] of every locked user.
/// 2. Subtracts that total from [totalBill] to get the remainder.
/// 3. Divides the remainder equally among unlocked users.
///
/// Returns a new list with updated amounts (locked users unchanged).
/// If there are no unlocked users the list is returned as-is.
List<SplitUser> recalculateSplit(double totalBill, List<SplitUser> users) {
  final lockedTotal = users
      .where((u) => u.isLocked)
      .fold(0.0, (sum, u) => sum + u.amount);

  final remainder = totalBill - lockedTotal;

  final unlockedCount = users.where((u) => !u.isLocked).length;

  if (unlockedCount == 0) return users;

  final perPerson =
      double.parse((remainder / unlockedCount).toStringAsFixed(2));

  return users.map((u) {
    if (u.isLocked) return u;
    return u.copyWith(amount: perPerson);
  }).toList();
}
