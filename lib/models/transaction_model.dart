/// MoneyTrace - Transaction Model
///
/// Represents a single group expense transaction.
/// Contains the total bill, description, timestamp, and a list
/// of participants with their individual owed amounts and statuses.
library;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';
import 'participant_model.dart';

class Transaction extends Equatable {
  /// Auto-generated unique identifier
  final String transactionId;

  /// Exact time the bill was paid or logged
  final DateTime timestamp;

  /// Total bill amount (e.g., 1000.00)
  final double totalAmount;

  /// Human-readable description (e.g., "Dinner at Mall")
  final String description;

  /// List of friends involved with their owed cuts and payment status
  final List<Participant> participants;

  /// Firebase UID of the authenticated user who owns this transaction
  final String userId;

  const Transaction({
    required this.transactionId,
    required this.timestamp,
    required this.totalAmount,
    required this.description,
    required this.participants,
    required this.userId,
  });

  /// Creates a copy with selective field overrides.
  Transaction copyWith({
    String? transactionId,
    DateTime? timestamp,
    double? totalAmount,
    String? description,
    List<Participant>? participants,
    String? userId,
  }) {
    return Transaction(
      transactionId: transactionId ?? this.transactionId,
      timestamp: timestamp ?? this.timestamp,
      totalAmount: totalAmount ?? this.totalAmount,
      description: description ?? this.description,
      participants: participants ?? this.participants,
      userId: userId ?? this.userId,
    );
  }

  /// Total amount that has been paid back
  double get totalPaidBack => participants
      .where((p) => p.hasPaidBack)
      .fold(0.0, (total, p) => total + p.amountOwed);

  /// Total amount still pending
  double get totalPending => totalAmount - totalPaidBack;

  /// Whether all participants have paid back
  bool get isFullySettled => participants.every((p) => p.hasPaidBack);

  /// Whether this transaction is within the 24-hour ledger window
  bool get isWithin24Hours =>
      DateTime.now().difference(timestamp).inHours < 24;

  /// Serializes to Firestore-compatible map.
  Map<String, dynamic> toJson() {
    return {
      'transaction_id': transactionId,
      'timestamp': Timestamp.fromDate(timestamp),
      'total_amount': totalAmount,
      'description': description,
      'participants': participants.map((p) => p.toJson()).toList(),
      'user_id': userId,
    };
  }

  /// Deserializes from Firestore document data.
  factory Transaction.fromJson(Map<String, dynamic> json) {
    return Transaction(
      transactionId: json['transaction_id'] as String,
      timestamp: (json['timestamp'] as Timestamp).toDate(),
      totalAmount: (json['total_amount'] as num).toDouble(),
      description: json['description'] as String,
      participants: (json['participants'] as List<dynamic>)
          .map((p) => Participant.fromJson(p as Map<String, dynamic>))
          .toList(),
      userId: json['user_id'] as String,
    );
  }

  /// Creates from a Firestore DocumentSnapshot.
  factory Transaction.fromFirestore(DocumentSnapshot doc) {
    return Transaction.fromJson(doc.data()! as Map<String, dynamic>);
  }

  @override
  List<Object?> get props => [
        transactionId,
        timestamp,
        totalAmount,
        description,
        participants,
        userId,
      ];

  @override
  String toString() =>
      'Transaction(id: $transactionId, amount: $totalAmount, '
      'desc: "$description", participants: ${participants.length})';
}
