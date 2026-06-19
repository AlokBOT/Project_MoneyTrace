/// MoneyTrace - Firestore Service
///
/// CRUD operations for the `transactions` and `whitelist` Firestore collections.
/// All queries are scoped to the authenticated user's UID for security.
library;

import 'package:cloud_firestore/cloud_firestore.dart' hide Transaction;
import '../config/constants/app_constants.dart';
import '../models/transaction_model.dart';
import '../models/whitelist_contact_model.dart';
import '../models/split_user.dart';

class FirestoreService {
  final FirebaseFirestore _db;

  FirestoreService({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  // ═══════════════════════════════════════════════════════════════
  //  TRANSACTIONS
  // ═══════════════════════════════════════════════════════════════

  /// Reference to the user's transactions collection.
  CollectionReference _transactionsRef(String userId) => _db
      .collection(AppConstants.usersCollection)
      .doc(userId)
      .collection(AppConstants.transactionsCollection);

  /// Adds a new transaction to Firestore.
  Future<void> addTransaction(String userId, Transaction transaction) async {
    await _transactionsRef(
      userId,
    ).doc(transaction.transactionId).set(transaction.toJson());
  }

  /// Retrieves all transactions from the last 24 hours (the Ledger).
  Future<List<Transaction>> getTransactions24h(String userId) async {
    final cutoff = DateTime.now().subtract(AppConstants.ledgerWindow);
    final snapshot = await _transactionsRef(userId)
        .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(cutoff))
        .orderBy('timestamp', descending: true)
        .get();

    return snapshot.docs
        .map((doc) => Transaction.fromJson(doc.data()! as Map<String, dynamic>))
        .toList();
  }

  /// Retrieves all transactions within a custom date range (for export).
  Future<List<Transaction>> getTransactionsByDateRange(
    String userId,
    DateTime start,
    DateTime end,
  ) async {
    final snapshot = await _transactionsRef(userId)
        .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('timestamp', isLessThanOrEqualTo: Timestamp.fromDate(end))
        .orderBy('timestamp', descending: true)
        .get();

    return snapshot.docs
        .map((doc) => Transaction.fromJson(doc.data()! as Map<String, dynamic>))
        .toList();
  }

  /// Streams all transactions in real-time (for live dashboard updates).
  Stream<List<Transaction>> streamTransactions24h(String userId) {
    final cutoff = DateTime.now().subtract(AppConstants.ledgerWindow);
    return _transactionsRef(userId)
        .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(cutoff))
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) =>
                    Transaction.fromJson(doc.data()! as Map<String, dynamic>),
              )
              .toList(),
        );
  }

  /// Updates a specific participant's `has_paid_back` status.
  ///
  /// Used by both manual "mark as paid" and Auto-Reconciliation.
  Future<void> updateParticipantPaidStatus(
    String userId,
    String transactionId,
    String contactName,
    bool hasPaid,
  ) async {
    final docRef = _transactionsRef(userId).doc(transactionId);
    final doc = await docRef.get();

    if (!doc.exists) return;

    final transaction = Transaction.fromJson(
      doc.data()! as Map<String, dynamic>,
    );
    final updatedParticipants = transaction.participants.map((p) {
      if (p.contactName == contactName) {
        return p.copyWith(hasPaidBack: hasPaid);
      }
      return p;
    }).toList();

    await docRef.update({
      'participants': updatedParticipants.map((p) => p.toJson()).toList(),
    });
  }

  /// Deletes a transaction.
  Future<void> deleteTransaction(String userId, String transactionId) async {
    await _transactionsRef(userId).doc(transactionId).delete();
  }

  // ═══════════════════════════════════════════════════════════════
  //  WHITELIST
  // ═══════════════════════════════════════════════════════════════

  /// Reference to the user's whitelist collection.
  CollectionReference _whitelistRef(String userId) => _db
      .collection(AppConstants.usersCollection)
      .doc(userId)
      .collection(AppConstants.whitelistCollection);

  /// Adds a contact to the whitelist for Auto-Reconciliation.
  Future<void> addWhitelistContact(
    String userId,
    WhitelistContact contact,
  ) async {
    await _whitelistRef(userId).doc(contact.contactId).set(contact.toJson());
  }

  /// Retrieves all whitelisted contacts.
  Future<List<WhitelistContact>> getWhitelist(String userId) async {
    final snapshot = await _whitelistRef(userId).get();
    return snapshot.docs
        .map(
          (doc) =>
              WhitelistContact.fromJson(doc.data()! as Map<String, dynamic>),
        )
        .toList();
  }

  /// Streams the whitelist in real-time.
  Stream<List<WhitelistContact>> streamWhitelist(String userId) {
    return _whitelistRef(userId).snapshots().map(
      (snapshot) => snapshot.docs
          .map(
            (doc) =>
                WhitelistContact.fromJson(doc.data()! as Map<String, dynamic>),
          )
          .toList(),
    );
  }

  /// Removes a contact from the whitelist.
  Future<void> removeWhitelistContact(String userId, String contactId) async {
    await _whitelistRef(userId).doc(contactId).delete();
  }

  // ═══════════════════════════════════════════════════════════════
  //  SPLITS
  // ═══════════════════════════════════════════════════════════════

  /// Saves a completed bill split to the `splits` collection.
  ///
  /// Document fields:
  /// - `totalBill` — the full bill amount.
  /// - `timestamp` — server-generated timestamp.
  /// - `category` — the category of the split.
  /// - `participants` — list of maps with each user's `id`, `name`, and `amount`.
  Future<void> saveSplit(double totalBill, List<SplitUser> users, String category, String creatorId) async {
    await _db.collection('splits').add({
      'creatorId': creatorId,
      'totalBill': totalBill,
      'timestamp': FieldValue.serverTimestamp(),
      'category': category,
      'participants': users
          .map((u) => {'id': u.id, 'name': u.name, 'amount': u.amount, 'isPaid': false})
          .toList(),
    });
  }

  /// Streams all global splits, optionally filtered by creator.
  Stream<QuerySnapshot> streamSplits({int? limit, String? creatorId}) {
    Query query = _db.collection('splits').orderBy('timestamp', descending: true);
    if (creatorId != null) {
      query = query.where('creatorId', isEqualTo: creatorId);
    }
    if (limit != null) {
      query = query.limit(limit);
    }
    return query.snapshots();
  }

  /// Calculates and streams the total pending paybacks for a specific user.
  Stream<double> streamPendingTotal(String userId) {
    return _db
        .collection('splits')
        .where('creatorId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
      double total = 0.0;
      for (var doc in snapshot.docs) {
        final data = doc.data();
        final participants = List<Map<String, dynamic>>.from(data['participants'] ?? []);
        for (var p in participants) {
          final isPaid = p['isPaid'] as bool? ?? false;
          if (!isPaid) {
            total += (p['amount'] as num?)?.toDouble() ?? 0.0;
          }
        }
      }
      return total;
    });
  }

  /// Toggles the isPaid status of a specific participant in a split.
  Future<void> toggleParticipantPaidStatus(String splitId, String participantName, bool newStatus) async {
    final docRef = _db.collection('splits').doc(splitId);
    return _db.runTransaction((transaction) async {
      final docSnapshot = await transaction.get(docRef);
      if (!docSnapshot.exists) return;

      final data = docSnapshot.data() as Map<String, dynamic>;
      final participants = List<Map<String, dynamic>>.from(data['participants'] ?? []);

      for (var i = 0; i < participants.length; i++) {
        if (participants[i]['name'] == participantName) {
          participants[i]['isPaid'] = newStatus;
          break;
        }
      }

      transaction.update(docRef, {'participants': participants});
    });
  }

  /// Retrieves recent unique groups of participants (for templates).
  Future<List<List<SplitUser>>> getRecentGroups() async {
    try {
      final snapshot = await _db
          .collection('splits')
          .orderBy('timestamp', descending: true)
          .limit(20)
          .get();

      final groups = <List<SplitUser>>[];
      final seenGroupSignatures = <String>{};

      for (var doc in snapshot.docs) {
        final data = doc.data();
        final participantsData = data['participants'] as List<dynamic>? ?? [];
        
        final users = participantsData.map((p) {
          return SplitUser(
            id: p['id'] as String? ?? '',
            name: p['name'] as String? ?? '',
            amount: 0.0, // amount is reset for templates
          );
        }).toList();

        // Skip empty groups or groups with only 1 person if that's the current user
        if (users.isEmpty) continue;

        // Generate a simple signature to filter duplicates (ignoring order)
        final ids = users.map((u) => u.id).toList()..sort();
        final signature = ids.join('_');

        if (!seenGroupSignatures.contains(signature)) {
          seenGroupSignatures.add(signature);
          groups.add(users);
          if (groups.length >= 5) break; // return up to 5 recent groups
        }
      }
      return groups;
    } catch (e) {
      // debugPrint("Error fetching recent groups: $e");
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> searchUsers(String query) async {
    if (query.isEmpty) return [];

    try {
      final querySnapshot = await _db
          .collection(AppConstants.usersCollection)
          .where('name', isGreaterThanOrEqualTo: query)
          .where('name', isLessThanOrEqualTo: '$query\uf8ff')
          .limit(10)
          .get();

      return querySnapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      // debugPrint("Error searching users: $e");
      return [];
    }
  }
}
