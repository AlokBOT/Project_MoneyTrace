/// MoneyTrace - Participant Model
///
/// Represents a single participant in a group transaction.
/// Tracks their owed amount, lock state (for the Split Engine),
/// and payment status (for Auto-Reconciliation).
library;

import 'package:equatable/equatable.dart';

class Participant extends Equatable {
  /// Name pulled from phone contacts
  final String contactName;

  /// The final calculated or manually adjusted amount this person owes
  final double amountOwed;

  /// True if the amount was manually adjusted by the user (locked in Split Engine).
  /// Locked values are preserved during recalculation.
  final bool isLocked;

  /// True if this participant has settled their debt.
  /// Toggled automatically by Auto-Reconciliation or manually by the user.
  final bool hasPaidBack;

  const Participant({
    required this.contactName,
    required this.amountOwed,
    this.isLocked = false,
    this.hasPaidBack = false,
  });

  /// Creates a copy with selective field overrides.
  /// Essential for immutable state updates in the Split Engine.
  Participant copyWith({
    String? contactName,
    double? amountOwed,
    bool? isLocked,
    bool? hasPaidBack,
  }) {
    return Participant(
      contactName: contactName ?? this.contactName,
      amountOwed: amountOwed ?? this.amountOwed,
      isLocked: isLocked ?? this.isLocked,
      hasPaidBack: hasPaidBack ?? this.hasPaidBack,
    );
  }

  /// Serializes to Firestore-compatible map.
  Map<String, dynamic> toJson() {
    return {
      'contact_name': contactName,
      'amount_owed': amountOwed,
      'is_locked': isLocked,
      'has_paid_back': hasPaidBack,
    };
  }

  /// Deserializes from Firestore document data.
  factory Participant.fromJson(Map<String, dynamic> json) {
    return Participant(
      contactName: json['contact_name'] as String,
      amountOwed: (json['amount_owed'] as num).toDouble(),
      isLocked: json['is_locked'] as bool? ?? false,
      hasPaidBack: json['has_paid_back'] as bool? ?? false,
    );
  }

  @override
  List<Object?> get props => [contactName, amountOwed, isLocked, hasPaidBack];

  @override
  String toString() =>
      'Participant(name: $contactName, owes: $amountOwed, '
      'locked: $isLocked, paid: $hasPaidBack)';
}
