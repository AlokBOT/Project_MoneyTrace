/// MoneyTrace - Dashboard Screen
///
/// UI/UX Spec (Screen 2 — Home View):
/// - Header: Pinned top card with "Pending Paybacks" + massive bold total.
/// - Ledger List: Clean, unboxed vertical list (lazy-loaded via ListView.builder).
///   - Bold friend names, small grey descriptions.
///   - Right-aligned amounts: Pending = grey/red + clock icon. Paid = green + ✔.
/// - FAB: Solid bright (+) button to add transactions.
/// - Long-press: Manually mark item as "Paid".
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../config/theme/app_colors.dart';
import '../../config/theme/app_text_styles.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../screens/add_split_screen.dart';
import '../../services/firestore_service.dart';
import '../../screens/history_screen.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _headerAnimController;
  late Animation<double> _headerFade;
  late Animation<Offset> _headerSlide;

  @override
  void initState() {
    super.initState();
    _headerAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _headerFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _headerAnimController, curve: Curves.easeOut),
    );
    _headerSlide =
        Tween<Offset>(begin: const Offset(0, -0.15), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _headerAnimController,
            curve: Curves.easeOutCubic,
          ),
        );
    _headerAnimController.forward();
  }

  @override
  void dispose() {
    _headerAnimController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final totalPending = ref.watch(totalPendingProvider);
    final currencyFormat = NumberFormat.currency(locale: 'en_IN', symbol: '₹');

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Row(
          children: [
            // Mini logo
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: Text(
                  '₹',
                  style: AppTextStyles.heading3.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'MoneyTrace',
              style: AppTextStyles.heading1.copyWith(fontSize: 22),
            ),
          ],
        ),
      ),
      drawer: const _AppDrawer(),
      body: Column(
        children: [
          // ─── Pinned Pending Paybacks Header Card ──────────────
          SlideTransition(
            position: _headerSlide,
            child: FadeTransition(
              opacity: _headerFade,
              child: _PendingHeader(
                totalPending: totalPending,
                currencyFormat: currencyFormat,
              ),
            ),
          ),

          const SizedBox(height: 8),

          // ─── Section label ─────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: Row(
              children: [
                Text(
                  'RECENT ACTIVITY',
                  style: AppTextStyles.caption.copyWith(
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textHint,
                  ),
                ),
                const Spacer(),
                Text(
                  'Last 24h',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textHint,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 4),

          // ─── Recent Activity List ──────────────────────────────
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirestoreService().streamSplits(
                limit: 5,
                creatorId: ref.read(currentUserIdProvider),
              ),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.error_outline,
                            color: AppColors.error,
                            size: 48,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Failed to load recent activity',
                            style: AppTextStyles.heading3,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            snapshot.error.toString(),
                            style: AppTextStyles.caption,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const _EmptyLedger();
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    return HistoryTile(doc: doc);
                  },
                );
              },
            ),
          ),
        ],
      ),

      // ─── FAB: Add Split ───────────────────────────────────────
      floatingActionButton: FloatingActionButton(
        onPressed: () => _navigateToAddSplit(context),
        backgroundColor: Theme.of(context).colorScheme.primary,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: const Icon(Icons.add_rounded, size: 28, color: Colors.black),
      ),
    );
  }

  void _navigateToAddSplit(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const AddSplitScreen()));
  }
}

// ═══════════════════════════════════════════════════════════════════
//  DRAWER
// ═══════════════════════════════════════════════════════════════════

class _AppDrawer extends ConsumerWidget {
  const _AppDrawer();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Drawer(
      backgroundColor: AppColors.background,
      child: Column(
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(color: AppColors.surface),
            child: Center(
              child: Text(
                'MoneyTrace',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Text('Choose Theme', style: AppTextStyles.heading3),
                ),
                Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  alignment: WrapAlignment.center,
                  children: const [
                    _ColorSwatch(color: Color(0xFFB6FF04)), // Neon Green
                    _ColorSwatch(color: Color(0xFF00E5FF)), // Electric Blue
                    _ColorSwatch(color: Color(0xFFFF007F)), // Hot Pink
                    _ColorSwatch(color: Color(0xFFFFB300)), // Amber
                  ],
                ),
              ],
            ),
          ),
          ListTile(
            title: const Text(
              'Sign Out',
              style: TextStyle(color: AppColors.error),
            ),
            leading: const Icon(Icons.logout, color: AppColors.error),
            onTap: () {
              Navigator.pop(context); // close drawer
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  backgroundColor: AppColors.surface,
                  title: Text('Sign Out', style: AppTextStyles.heading2),
                  content: Text(
                    'Are you sure you want to sign out?',
                    style: AppTextStyles.bodyLarge,
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(
                        'Cancel',
                        style: AppTextStyles.button.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        ref.read(authServiceProvider).signOut();
                      },
                      child: Text(
                        'Sign Out',
                        style: AppTextStyles.button.copyWith(
                          color: AppColors.error,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class _ColorSwatch extends ConsumerWidget {
  final Color color;
  const _ColorSwatch({required this.color});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedColor = ref.watch(themeColorProvider);
    final isSelected = selectedColor == color;
    return GestureDetector(
      onTap: () => ref.read(themeColorProvider.notifier).state = color,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: isSelected ? Border.all(color: Colors.white, width: 3) : null,
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  PRIVATE WIDGETS
// ═══════════════════════════════════════════════════════════════════

/// Data class for a single ledger row (one participant from one transaction).
class _LedgerItem {
  final String transactionId;
  final String contactName;
  final String description;
  final double amountOwed;
  final bool hasPaidBack;
  final DateTime timestamp;

  const _LedgerItem({
    required this.transactionId,
    required this.contactName,
    required this.description,
    required this.amountOwed,
    required this.hasPaidBack,
    required this.timestamp,
  });
}

/// Pinned header card showing total pending paybacks.
class _PendingHeader extends StatelessWidget {
  final double totalPending;
  final NumberFormat currencyFormat;

  const _PendingHeader({
    required this.totalPending,
    required this.currencyFormat,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Animated dot indicator
              AnimatedContainer(
                duration: const Duration(milliseconds: 500),
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: totalPending > 0
                      ? AppColors.pending
                      : Theme.of(context).colorScheme.primary,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color:
                          (totalPending > 0
                                  ? AppColors.pending
                                  : Theme.of(context).colorScheme.primary)
                              .withValues(alpha: 0.4),
                      blurRadius: 8,
                      spreadRadius: 1,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Pending Paybacks',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                  letterSpacing: 0.5,
                ),
              ),
              const Spacer(),
              // Mini status badge
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color:
                      (totalPending > 0
                              ? AppColors.pending
                              : Theme.of(context).colorScheme.primary)
                          .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  totalPending > 0 ? 'Active' : 'Clear',
                  style: AppTextStyles.statusLabel.copyWith(
                    color: totalPending > 0
                        ? AppColors.pending
                        : Theme.of(context).colorScheme.primary,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            currencyFormat.format(totalPending),
            style: AppTextStyles.heroAmount.copyWith(
              color: totalPending > 0
                  ? AppColors.textPrimary
                  : Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(height: 6),
          Text('Updated just now', style: AppTextStyles.caption),
        ],
      ),
    );
  }
}

/// Empty state when no transactions exist in the 24h window.
class _EmptyLedger extends StatelessWidget {
  const _EmptyLedger();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Illustrated empty state
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Icon(
                Icons.receipt_long_rounded,
                color: AppColors.textHint,
                size: 40,
              ),
            ),
            const SizedBox(height: 24),
            Text('All clear!', style: AppTextStyles.heading2),
            const SizedBox(height: 8),
            Text(
              'No recent splits.\nTap + to add your first split.',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textHint,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
