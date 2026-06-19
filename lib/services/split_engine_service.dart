/// MoneyTrace - Split Engine Service
///
/// Implements the "Lock and Recalculate" algorithm from the TDD.
///
/// **Algorithm:**
/// 1. User enters total bill and selects participants.
/// 2. App divides equally: `amount_per_person = total / count`.
/// 3. User can manually adjust (lock) individual amounts.
/// 4. Locked values are preserved; remaining balance is redistributed
///    equally among unlocked participants.
/// 5. Formula: `amount_per_unlocked = (total - lockedTotal) / unlockedCount`
///
/// **Failsafes:**
/// - Disable "Save" if `lockedTotal > totalBill`.
/// - Round to 2 decimal places, assigning remaining cents to first unlocked.
library;

import '../models/participant_model.dart';
import '../config/constants/app_constants.dart';

/// Result of a split calculation, including validation state.
class SplitResult {
  /// The recalculated list of participants
  final List<Participant> participants;

  /// Sum of all locked amounts
  final double lockedTotal;

  /// Remaining amount to distribute among unlocked participants
  final double remainingBalance;

  /// True if the split is valid (lockedTotal <= totalBill)
  final bool isValid;

  /// Human-readable error message if invalid
  final String? errorMessage;

  const SplitResult({
    required this.participants,
    required this.lockedTotal,
    required this.remainingBalance,
    required this.isValid,
    this.errorMessage,
  });
}

class SplitEngineService {
  /// Performs the initial equal split among all participants.
  ///
  /// [totalBill] - The total bill amount.
  /// [contactNames] - List of friend names to split among.
  ///
  /// Returns a list of [Participant] objects with equal amounts.
  List<Participant> initialSplit(double totalBill, List<String> contactNames) {
    if (contactNames.isEmpty) return [];
    if (totalBill <= 0) {
      return contactNames
          .map((name) => Participant(contactName: name, amountOwed: 0))
          .toList();
    }

    final count = contactNames.length;
    final amountPerPerson = _roundCurrency(totalBill / count);

    // Handle rounding remainder — assign extra cents to the first person
    final totalDistributed = _roundCurrency(amountPerPerson * count);
    final remainder = _roundCurrency(totalBill - totalDistributed);

    return contactNames.asMap().entries.map((entry) {
      final isFirst = entry.key == 0;
      return Participant(
        contactName: entry.value,
        amountOwed: isFirst
            ? _roundCurrency(amountPerPerson + remainder)
            : amountPerPerson,
        isLocked: false,
        hasPaidBack: false,
      );
    }).toList();
  }

  /// Recalculates the split after a participant's amount has been locked.
  ///
  /// **Core Algorithm (from TDD):**
  /// `amount_per_unlocked = (totalBill - lockedTotal) / unlockedCount`
  ///
  /// [totalBill] - The total bill amount (immutable).
  /// [participants] - Current participant list with lock states.
  ///
  /// Returns a [SplitResult] with the recalculated participants and
  /// validation state.
  SplitResult recalculate(double totalBill, List<Participant> participants) {
    if (participants.isEmpty) {
      return const SplitResult(
        participants: [],
        lockedTotal: 0,
        remainingBalance: 0,
        isValid: true,
      );
    }

    // Step 1: Sum all locked amounts
    final lockedParticipants = participants.where((p) => p.isLocked).toList();
    final unlockedParticipants =
        participants.where((p) => !p.isLocked).toList();

    final lockedTotal =
        _roundCurrency(lockedParticipants.fold(0.0, (sum, p) => sum + p.amountOwed));

    // Step 2: Validate — locked total must not exceed bill
    if (lockedTotal > totalBill) {
      return SplitResult(
        participants: participants,
        lockedTotal: lockedTotal,
        remainingBalance: _roundCurrency(totalBill - lockedTotal),
        isValid: false,
        errorMessage:
            'Locked amounts (₹${lockedTotal.toStringAsFixed(2)}) exceed '
            'the total bill (₹${totalBill.toStringAsFixed(2)})',
      );
    }

    // Step 3: Calculate remaining balance for unlocked friends
    final remainingBalance = _roundCurrency(totalBill - lockedTotal);

    if (unlockedParticipants.isEmpty) {
      // All participants are locked
      final isExactMatch = (lockedTotal - totalBill).abs() < 0.01;
      return SplitResult(
        participants: participants,
        lockedTotal: lockedTotal,
        remainingBalance: remainingBalance,
        isValid: isExactMatch,
        errorMessage: isExactMatch
            ? null
            : 'All amounts are locked but total doesn\'t match the bill',
      );
    }

    // Step 4: Distribute remaining balance equally among unlocked
    final unlockedCount = unlockedParticipants.length;
    final amountPerUnlocked = _roundCurrency(remainingBalance / unlockedCount);

    // Step 5: Handle rounding remainder
    final totalUnlockedDistributed =
        _roundCurrency(amountPerUnlocked * unlockedCount);
    final roundingRemainder =
        _roundCurrency(remainingBalance - totalUnlockedDistributed);

    // Step 6: Build the recalculated list
    var isFirstUnlocked = true;
    final recalculated = participants.map((p) {
      if (p.isLocked) return p; // Preserve locked values

      final amount = isFirstUnlocked
          ? _roundCurrency(amountPerUnlocked + roundingRemainder)
          : amountPerUnlocked;
      isFirstUnlocked = false;

      return p.copyWith(amountOwed: amount);
    }).toList();

    return SplitResult(
      participants: recalculated,
      lockedTotal: lockedTotal,
      remainingBalance: remainingBalance,
      isValid: true,
    );
  }

  /// Locks a participant's amount and triggers recalculation.
  ///
  /// [totalBill] - The total bill amount.
  /// [participants] - Current participant list.
  /// [contactName] - The participant to lock.
  /// [newAmount] - The manually adjusted amount.
  ///
  /// Returns a [SplitResult] with the locked participant and
  /// recalculated unlocked amounts.
  SplitResult lockAndRecalculate(
    double totalBill,
    List<Participant> participants,
    String contactName,
    double newAmount,
  ) {
    // Update the target participant: set new amount and mark as locked
    final updated = participants.map((p) {
      if (p.contactName == contactName) {
        return p.copyWith(
          amountOwed: _roundCurrency(newAmount),
          isLocked: true,
        );
      }
      return p;
    }).toList();

    // Recalculate all unlocked participants
    return recalculate(totalBill, updated);
  }

  /// Unlocks a participant and triggers recalculation.
  ///
  /// The participant's amount will be recalculated along with
  /// other unlocked participants.
  SplitResult unlockAndRecalculate(
    double totalBill,
    List<Participant> participants,
    String contactName,
  ) {
    final updated = participants.map((p) {
      if (p.contactName == contactName) {
        return p.copyWith(isLocked: false);
      }
      return p;
    }).toList();

    return recalculate(totalBill, updated);
  }

  /// Rounds a value to the configured number of decimal places.
  double _roundCurrency(double value) {
    final factor = _pow10(AppConstants.currencyDecimalPlaces);
    return (value * factor).roundToDouble() / factor;
  }

  /// Returns 10^n as a double.
  double _pow10(int n) {
    var result = 1.0;
    for (var i = 0; i < n; i++) {
      result *= 10;
    }
    return result;
  }
}
