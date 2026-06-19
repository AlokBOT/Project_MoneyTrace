/// MoneyTrace - Whitelist Contact Model
///
/// Represents a contact approved for Auto-Reconciliation.
/// The [displayName] must match exactly how the friend's name appears
/// in UPI payment notifications (PhonePe, Super Money) for accurate
/// background matching.
library;

import 'package:equatable/equatable.dart';

class WhitelistContact extends Equatable {
  /// Unique identifier (can be phone contact ID or auto-generated)
  final String contactId;

  /// Exact display name as it appears in UPI payment notifications.
  /// This is the critical field for Auto-Reconciliation matching.
  final String displayName;

  /// Phone number for reference/lookup
  final String phoneNumber;

  /// Optional UPI ID for more precise matching
  final String? upiId;

  const WhitelistContact({
    required this.contactId,
    required this.displayName,
    required this.phoneNumber,
    this.upiId,
  });

  /// Creates a copy with selective field overrides.
  WhitelistContact copyWith({
    String? contactId,
    String? displayName,
    String? phoneNumber,
    String? upiId,
  }) {
    return WhitelistContact(
      contactId: contactId ?? this.contactId,
      displayName: displayName ?? this.displayName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      upiId: upiId ?? this.upiId,
    );
  }

  /// Serializes to Firestore-compatible map.
  Map<String, dynamic> toJson() {
    return {
      'contact_id': contactId,
      'display_name': displayName,
      'phone_number': phoneNumber,
      'upi_id': upiId,
    };
  }

  /// Deserializes from Firestore document data.
  factory WhitelistContact.fromJson(Map<String, dynamic> json) {
    return WhitelistContact(
      contactId: json['contact_id'] as String,
      displayName: json['display_name'] as String,
      phoneNumber: json['phone_number'] as String,
      upiId: json['upi_id'] as String?,
    );
  }

  @override
  List<Object?> get props => [contactId, displayName, phoneNumber, upiId];

  @override
  String toString() =>
      'WhitelistContact(name: $displayName, phone: $phoneNumber)';
}
