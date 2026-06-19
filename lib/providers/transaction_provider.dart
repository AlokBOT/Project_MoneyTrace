/// MoneyTrace - Transaction Provider
///
/// Riverpod providers for transaction state and 24-hour ledger.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/firestore_service.dart';
import 'auth_provider.dart';

/// Provides the singleton FirestoreService instance.
final firestoreServiceProvider = Provider<FirestoreService>((ref) {
  return FirestoreService();
});

/// Streams all splits created by the current user.
final activeSplitsProvider = StreamProvider<QuerySnapshot>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return Stream.empty();

  final firestoreService = ref.watch(firestoreServiceProvider);
  return firestoreService.streamSplits(creatorId: userId);
});

/// Total pending payback amount streamed from Firestore.
final totalPendingStreamProvider = StreamProvider<double>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return Stream.value(0.0);

  final firestoreService = ref.watch(firestoreServiceProvider);
  return firestoreService.streamPendingTotal(userId);
});

/// Extracted double value for the dashboard.
final totalPendingProvider = Provider<double>((ref) {
  return ref.watch(totalPendingStreamProvider).valueOrNull ?? 0.0;
});

