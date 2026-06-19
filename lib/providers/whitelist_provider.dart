/// MoneyTrace - Whitelist Provider
///
/// Riverpod providers for the friends whitelist (Auto-Reconciliation).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/whitelist_contact_model.dart';
import 'auth_provider.dart';
import 'transaction_provider.dart';

/// Streams the whitelist contacts in real-time.
final whitelistProvider = StreamProvider<List<WhitelistContact>>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return Stream.value([]);

  final firestoreService = ref.watch(firestoreServiceProvider);
  return firestoreService.streamWhitelist(userId);
});
