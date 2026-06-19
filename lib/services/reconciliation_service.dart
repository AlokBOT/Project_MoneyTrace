/// MoneyTrace - Reconciliation Service
///
/// Auto-Reconciliation Engine (TDD Section 4.2):
/// 1. Intercept notification data (sender name, amount)
/// 2. Match against whitelist + pending debts
/// 3. Auto-update Firestore has_paid_back status
library;

import '../models/whitelist_contact_model.dart';
import '../services/firestore_service.dart';

class ReconciliationService {
  final FirestoreService _firestoreService;

  ReconciliationService({required FirestoreService firestoreService})
      : _firestoreService = firestoreService;

  /// Matches incoming payment to a pending debt.
  /// Returns true if matched and updated.
  Future<bool> matchPayment(
    String userId,
    String senderName,
    double amount,
    List<WhitelistContact> whitelist,
  ) async {
    final matchedContact = _findWhitelistMatch(senderName, whitelist);
    if (matchedContact == null) return false;

    final transactions = await _firestoreService.getTransactions24h(userId);

    for (final txn in transactions) {
      for (final p in txn.participants) {
        if (_namesMatch(p.contactName, matchedContact.displayName) &&
            (p.amountOwed - amount).abs() < 0.01 &&
            !p.hasPaidBack) {
          await _firestoreService.updateParticipantPaidStatus(
            userId, txn.transactionId, p.contactName, true,
          );
          return true;
        }
      }
    }
    return false;
  }

  WhitelistContact? _findWhitelistMatch(
    String senderName, List<WhitelistContact> whitelist,
  ) {
    final normalized = senderName.trim().toLowerCase();
    for (final c in whitelist) {
      if (c.displayName.trim().toLowerCase() == normalized) return c;
    }
    return null;
  }

  bool _namesMatch(String a, String b) =>
      a.trim().toLowerCase() == b.trim().toLowerCase();
}
