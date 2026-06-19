/// MoneyTrace - Add Split Screen
///
/// Full-screen bill-splitting UI with:
/// - Large total-bill input at the top
/// - Live participant list with inline amount editing
/// - Neon-green padlock toggle for locking individual shares
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/split_user.dart';
import '../providers/split_provider.dart';
import '../providers/auth_provider.dart';
import '../services/firestore_service.dart';
import '../widgets/add_participant_sheet.dart';

class AddSplitScreen extends ConsumerWidget {
  const AddSplitScreen({super.key});

  static const _neonGreen = Color(0xFF39FF14);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(splitProvider);
    final notifier = ref.read(splitProvider.notifier);

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Split a Bill',
          style: GoogleFonts.outfit(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
      body: Column(
        children: [
          // ─── Total Bill Header ──────────────────────────────────
          _TotalBillHeader(
            initialValue: state.totalBill,
            onChanged: notifier.updateTotalBill,
          ),

          // ─── Category Selector ──────────────────────────────────
          const _CategorySelector(),

          const SizedBox(height: 8),

          // ─── Recent Groups ──────────────────────────────────────
          const _RecentGroups(),

          const SizedBox(height: 8),

          // ─── Section Label ──────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                Text(
                  'PARTICIPANTS',
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.5,
                    color: Colors.white38,
                  ),
                ),
                const Spacer(),
                Text(
                  '${state.users.length} people',
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    color: Colors.white38,
                  ),
                ),
              ],
            ),
          ),

          // ─── User List ──────────────────────────────────────────
          Expanded(
            child: state.users.isEmpty
                ? _EmptyState(onAdd: () => _showAddUserSheet(context, notifier))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: state.users.length,
                    itemBuilder: (context, index) {
                      final user = state.users[index];
                      return _UserTile(
                        user: user,
                        onAmountSubmitted: (amount) =>
                            notifier.updateUserAmount(user.id, amount),
                        onToggleLock: () => notifier.toggleLock(user.id),
                      );
                    },
                  ),
          ),
        ],
      ),

      // ─── FAB: Add Participant ─────────────────────────────────
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 80.0), // elevate above bottom bar
        child: FloatingActionButton(
          onPressed: () {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (_) {
                return Padding(
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.of(context).viewInsets.bottom,
                  ),
                  child: AddParticipantSheet(),
                );
              },
            );
          },
          backgroundColor: Theme.of(context).colorScheme.primary,
          elevation: 0,
          child: const Icon(Icons.person_add_rounded, color: Colors.black),
        ),
      ),

      // ─── Bottom Navigation: Save Split ────────────────────────
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: ElevatedButton(
            onPressed: () async {
              if (state.totalBill <= 0 || state.users.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Add some details before saving!')),
                );
                return;
              }

              try {
                final creatorId = ref.read(currentUserIdProvider);
                if (creatorId == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Error: Not signed in!')),
                  );
                  return;
                }

                await FirestoreService().saveSplit(
                  state.totalBill,
                  state.users,
                  state.category,
                  creatorId,
                );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Split saved to cloud!')),
                  );
                  Navigator.pop(context);
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Failed to save: $e')),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Colors.black,
              minimumSize: const Size(double.infinity, 56),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: Text(
              'Confirm & Save Split',
              style: GoogleFonts.outfit(
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Bottom sheet to add a new participant by name.
  void _showAddUserSheet(BuildContext context, SplitNotifier notifier) {
    final controller = TextEditingController();

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A1A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      isScrollControlled: true,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Add Participant',
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                autofocus: true,
                style: GoogleFonts.outfit(color: Colors.white, fontSize: 16),
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  hintText: 'Name',
                  hintStyle: GoogleFonts.outfit(color: Colors.white30),
                  filled: true,
                  fillColor: const Color(0xFF242424),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
                onSubmitted: (value) {
                  _addAndClose(ctx, controller, notifier);
                },
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () =>
                      _addAndClose(ctx, controller, notifier),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _neonGreen,
                    foregroundColor: Colors.black,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    'Add',
                    style: GoogleFonts.outfit(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _addAndClose(
    BuildContext ctx,
    TextEditingController controller,
    SplitNotifier notifier,
  ) {
    final name = controller.text.trim();
    if (name.isEmpty) return;
    notifier.addUser(SplitUser(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name,
    ));
    Navigator.pop(ctx);
  }
}

// ═══════════════════════════════════════════════════════════════════
//  CATEGORY SELECTOR
// ═══════════════════════════════════════════════════════════════════

class _CategorySelector extends ConsumerWidget {
  const _CategorySelector();

  static const _categories = ['Food 🍔', 'Travel 🚗', 'Snacks 🍿', 'Misc 📦'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(splitProvider);
    final notifier = ref.read(splitProvider.notifier);
    final primaryColor = Theme.of(context).colorScheme.primary;

    return SizedBox(
      height: 48,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: _categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final cat = _categories[index];
          final isSelected = state.category == cat;

          return ChoiceChip(
            label: Text(
              cat,
              style: GoogleFonts.outfit(
                color: isSelected ? Colors.black : Colors.white70,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
            selected: isSelected,
            selectedColor: primaryColor,
            backgroundColor: const Color(0xFF242424),
            showCheckmark: false,
            side: BorderSide.none,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            onSelected: (selected) {
              if (selected) {
                notifier.updateCategory(cat);
              }
            },
          );
        },
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  RECENT GROUPS (TEMPLATES)
// ═══════════════════════════════════════════════════════════════════

class _RecentGroups extends ConsumerWidget {
  const _RecentGroups();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<List<List<SplitUser>>>(
      future: FirestoreService().getRecentGroups(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const SizedBox.shrink();
        }

        final groups = snapshot.data!;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              child: Text(
                'RECENT GROUPS',
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.5,
                  color: Colors.white38,
                ),
              ),
            ),
            SizedBox(
              height: 48,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: groups.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final group = groups[index];
                  final names = group.map((u) => u.name).join(', ');
                  // Ensure we show at most ~2 names, then +X
                  String displayName = names;
                  if (group.length > 2) {
                    displayName = '${group[0].name}, ${group[1].name} +${group.length - 2}';
                  }

                  return ActionChip(
                    label: Text(
                      displayName,
                      style: GoogleFonts.outfit(
                        color: Colors.white70,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    backgroundColor: const Color(0xFF1A1A1A),
                    side: BorderSide.none,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    onPressed: () {
                      ref.read(splitProvider.notifier).setUsers(group);
                    },
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  TOTAL BILL HEADER
// ═══════════════════════════════════════════════════════════════════

class _TotalBillHeader extends StatefulWidget {
  final double initialValue;
  final ValueChanged<double> onChanged;

  const _TotalBillHeader({
    required this.initialValue,
    required this.onChanged,
  });

  @override
  State<_TotalBillHeader> createState() => _TotalBillHeaderState();
}

class _TotalBillHeaderState extends State<_TotalBillHeader> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.initialValue > 0
          ? widget.initialValue.toStringAsFixed(2)
          : '',
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    final parsed = double.tryParse(value);
    if (parsed != null) widget.onChanged(parsed);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 24),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Text(
            'Total Bill',
            style: GoogleFonts.outfit(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Colors.white54,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '₹',
                  style: GoogleFonts.outfit(
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                    color: Colors.white38,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              IntrinsicWidth(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 80),
                  child: TextField(
                    controller: _controller,
                    textAlign: TextAlign.center,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                          RegExp(r'^\d+\.?\d{0,2}')),
                    ],
                    style: GoogleFonts.outfit(
                      fontSize: 42,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: -1.5,
                    ),
                    decoration: InputDecoration(
                      hintText: '0',
                      hintStyle: GoogleFonts.outfit(
                        fontSize: 42,
                        fontWeight: FontWeight.w800,
                        color: Colors.white24,
                        letterSpacing: -1.5,
                      ),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                      isDense: true,
                    ),
                    onChanged: _onChanged,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  USER TILE
// ═══════════════════════════════════════════════════════════════════

class _UserTile extends StatefulWidget {
  final SplitUser user;
  final ValueChanged<double> onAmountSubmitted;
  final VoidCallback onToggleLock;

  const _UserTile({
    required this.user,
    required this.onAmountSubmitted,
    required this.onToggleLock,
  });

  @override
  State<_UserTile> createState() => _UserTileState();
}

class _UserTileState extends State<_UserTile> {
  late final TextEditingController _amountController;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(
      text: widget.user.amount.toStringAsFixed(2),
    );
  }

  @override
  void didUpdateWidget(covariant _UserTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Sync the text field when the amount changes externally
    // (e.g. after a recalculation), but only if the user isn't editing.
    if (oldWidget.user.amount != widget.user.amount) {
      _amountController.text = widget.user.amount.toStringAsFixed(2);
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _onAmountSubmitted(String value) {
    final parsed = double.tryParse(value);
    if (parsed != null && parsed >= 0) {
      widget.onAmountSubmitted(parsed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLocked = widget.user.isLocked;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: isLocked
            ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.06)
            : const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(16),
        border: isLocked
            ? Border.all(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.25), width: 1)
            : null,
      ),
      child: Row(
        children: [
          // ─── Avatar ─────────────────────────────────────────
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isLocked
                  ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.12)
                  : const Color(0xFF242424),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                widget.user.name[0].toUpperCase(),
                style: GoogleFonts.outfit(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: isLocked ? Theme.of(context).colorScheme.primary : Colors.white54,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),

          // ─── Name ───────────────────────────────────────────
          Expanded(
            child: Text(
              widget.user.name,
              style: GoogleFonts.outfit(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),

          // ─── Amount Field ───────────────────────────────────
          SizedBox(
            width: 90,
            child: TextField(
              controller: _amountController,
              textAlign: TextAlign.right,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(
                    RegExp(r'^\d+\.?\d{0,2}')),
              ],
              style: GoogleFonts.outfit(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: isLocked ? Theme.of(context).colorScheme.primary : Colors.white,
              ),
              decoration: InputDecoration(
                prefixText: '₹',
                prefixStyle: GoogleFonts.outfit(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: isLocked
                      ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.6)
                      : Colors.white38,
                ),
                isDense: true,
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                filled: true,
                fillColor: const Color(0xFF242424),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
              ),
              onSubmitted: _onAmountSubmitted,
              onTapOutside: (_) {
                _onAmountSubmitted(_amountController.text);
                FocusScope.of(context).unfocus();
              },
            ),
          ),

          const SizedBox(width: 8),

          // ─── Lock Toggle ────────────────────────────────────
          IconButton(
            onPressed: () {
              HapticFeedback.lightImpact();
              widget.onToggleLock();
            },
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Icon(
                isLocked ? Icons.lock_rounded : Icons.lock_open_rounded,
                key: ValueKey(isLocked),
                color: isLocked ? Theme.of(context).colorScheme.primary : Colors.white30,
                size: 22,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  EMPTY STATE
// ═══════════════════════════════════════════════════════════════════

class _EmptyState extends StatelessWidget {
  final VoidCallback onAdd;

  const _EmptyState({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: const Color(0xFF1A1A1A),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.group_add_rounded,
                color: Colors.white24,
                size: 32,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'No participants yet',
              style: GoogleFonts.outfit(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tap + to add friends to the split',
              style: GoogleFonts.outfit(
                fontSize: 14,
                color: Colors.white30,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
