/// MoneyTrace - Adjustment Screen (Lock & Recalculate)
///
/// UI/UX Spec (Screen 4):
/// - List of selected friends with thick solid progress bars or pill-shaped
///   inputs indicating their owed cut.
/// - Tapping a value allows manual adjustment. A solid "Padlock" icon appears
///   upon locking a value, instantly animating the recalculation.
/// - If locked values exceed the total bill, remaining balance text shifts
///   to red. The "Save" button becomes disabled.
///
/// Connected directly to split_engine_service via split_engine_provider.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../config/theme/app_colors.dart';
import '../../config/theme/app_text_styles.dart';
import '../../models/participant_model.dart';
import '../../models/transaction_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/split_engine_provider.dart';
import '../../providers/transaction_provider.dart';

class AdjustmentScreen extends ConsumerStatefulWidget {
  const AdjustmentScreen({super.key});

  @override
  ConsumerState<AdjustmentScreen> createState() => _AdjustmentScreenState();
}

class _AdjustmentScreenState extends ConsumerState<AdjustmentScreen> {
  final _billController = TextEditingController();
  final _descController = TextEditingController();
  final _currencyFormat = NumberFormat.currency(locale: 'en_IN', symbol: '₹');

  // Step tracking: 0 = input, 1 = contact selection, 2 = adjustment
  int _currentStep = 0;

  // Selected contacts for splitting
  final List<String> _selectedContacts = [];
  final _contactSearchController = TextEditingController();

  // Demo contacts (until Screen 3 is built with real contact integration)
  final List<String> _availableContacts = [
    'Rahul', 'Priya', 'Amit', 'Sneha', 'Vikram',
    'Anjali', 'Karan', 'Neha', 'Rohit', 'Divya',
  ];

  List<String> get _filteredContacts {
    final query = _contactSearchController.text.toLowerCase();
    if (query.isEmpty) return _availableContacts;
    return _availableContacts
        .where((c) => c.toLowerCase().contains(query))
        .toList();
  }

  @override
  void dispose() {
    _billController.dispose();
    _descController.dispose();
    _contactSearchController.dispose();
    super.dispose();
  }

  void _proceedToContacts() {
    final amount = double.tryParse(_billController.text);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a valid bill amount'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    if (_descController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a description'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    setState(() => _currentStep = 1);
  }

  void _proceedToAdjustment() {
    if (_selectedContacts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Select at least one friend'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    final amount = double.parse(_billController.text);
    ref.read(splitNotifierProvider.notifier).initializeSplit(
          amount,
          _descController.text.trim(),
          _selectedContacts,
        );
    setState(() => _currentStep = 2);
  }

  Future<void> _saveTransaction() async {
    final splitState = ref.read(splitNotifierProvider);
    if (!splitState.isValid) return;

    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;

    final transaction = Transaction(
      transactionId: const Uuid().v4(),
      timestamp: DateTime.now(),
      totalAmount: splitState.totalBill,
      description: splitState.description,
      participants: splitState.participants,
      userId: userId,
    );

    final firestoreService = ref.read(firestoreServiceProvider);
    await firestoreService.addTransaction(userId, transaction);

    ref.read(splitNotifierProvider.notifier).reset();

    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Transaction saved ✓'),
          backgroundColor: AppColors.accentGreen,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
          onPressed: () {
            if (_currentStep > 0) {
              setState(() => _currentStep--);
            } else {
              Navigator.pop(context);
            }
          },
        ),
        title: Text(
          _currentStep == 0
              ? 'New Transaction'
              : _currentStep == 1
                  ? 'Select Friends'
                  : 'Adjust Split',
          style: AppTextStyles.heading2,
        ),
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: _currentStep == 0
            ? _buildInputStep(key: const ValueKey(0))
            : _currentStep == 1
                ? _buildContactStep(key: const ValueKey(1))
                : _buildAdjustmentStep(key: const ValueKey(2)),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  //  STEP 0: BILL INPUT
  // ═══════════════════════════════════════════════════════════════

  Widget _buildInputStep({required Key key}) {
    return Padding(
      key: key,
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 32),
          // Total Amount — massive display
          Text('Total Amount', style: AppTextStyles.bodySmall.copyWith(
            color: AppColors.textSecondary,
            letterSpacing: 0.5,
          )),
          const SizedBox(height: 12),
          TextField(
            controller: _billController,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: AppTextStyles.heroAmount.copyWith(fontSize: 40),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
            ],
            decoration: InputDecoration(
              hintText: '0.00',
              hintStyle: AppTextStyles.heroAmount.copyWith(
                fontSize: 40,
                color: AppColors.textHint,
              ),
              prefixText: '₹ ',
              prefixStyle: AppTextStyles.heroAmount.copyWith(
                fontSize: 40,
                color: AppColors.textHint,
              ),
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.zero,
            ),
          ),
          const SizedBox(height: 32),

          // Description — pill-shaped input
          Text('Description', style: AppTextStyles.bodySmall.copyWith(
            color: AppColors.textSecondary,
            letterSpacing: 0.5,
          )),
          const SizedBox(height: 12),
          TextField(
            controller: _descController,
            style: AppTextStyles.bodyLarge,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: 'e.g., Dinner at Mall',
              hintStyle: AppTextStyles.bodyLarge.copyWith(color: AppColors.textHint),
              filled: true,
              fillColor: AppColors.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          ),

          const Spacer(),

          // Next button
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _proceedToContacts,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryAction,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
              child: Text('Next', style: AppTextStyles.button),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  //  STEP 1: CONTACT SELECTION
  // ═══════════════════════════════════════════════════════════════

  Widget _buildContactStep({required Key key}) {
    return Column(
      key: key,
      children: [
        // Search bar
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            controller: _contactSearchController,
            style: AppTextStyles.bodyLarge,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search contacts...',
              hintStyle: AppTextStyles.bodyLarge.copyWith(color: AppColors.textHint),
              prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textHint),
              filled: true,
              fillColor: AppColors.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),

        // Selected count
        if (_selectedContacts.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${_selectedContacts.length} selected',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.primaryAction,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),

        // Contact list
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _filteredContacts.length,
            itemBuilder: (context, index) {
              final name = _filteredContacts[index];
              final isSelected = _selectedContacts.contains(name);

              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    if (isSelected) {
                      _selectedContacts.remove(name);
                    } else {
                      _selectedContacts.add(name);
                    }
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                  margin: const EdgeInsets.only(bottom: 4),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primaryAction.withValues(alpha: 0.1)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      // Circular checkbox
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isSelected
                              ? AppColors.primaryAction
                              : Colors.transparent,
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primaryAction
                                : AppColors.textHint,
                            width: 2,
                          ),
                        ),
                        child: isSelected
                            ? const Icon(Icons.check_rounded,
                                size: 16, color: Colors.white)
                            : null,
                      ),
                      const SizedBox(width: 14),
                      // Contact initial avatar
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: Text(
                            name[0].toUpperCase(),
                            style: AppTextStyles.heading3.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Text(name, style: AppTextStyles.bodyLarge),
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        // Next button
        Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _selectedContacts.isNotEmpty ? _proceedToAdjustment : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryAction,
                disabledBackgroundColor: AppColors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
              child: Text('Next', style: AppTextStyles.button),
            ),
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════
  //  STEP 2: ADJUSTMENT UI (LOCK & RECALCULATE)
  // ═══════════════════════════════════════════════════════════════

  Widget _buildAdjustmentStep({required Key key}) {
    final splitState = ref.watch(splitNotifierProvider);
    final lockedTotal = splitState.participants
        .where((p) => p.isLocked)
        .fold(0.0, (s, p) => s + p.amountOwed);
    final remainingBalance = splitState.totalBill - lockedTotal;

    return Column(
      key: key,
      children: [
        // ─── Bill Summary Header ──────────────────────────────
        Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    splitState.description,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _currencyFormat.format(splitState.totalBill),
                    style: AppTextStyles.sectionAmount,
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Remaining',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textHint,
                    ),
                  ),
                  const SizedBox(height: 4),
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 200),
                    style: AppTextStyles.amountInline.copyWith(
                      color: splitState.isValid
                          ? AppColors.accentGreen
                          : AppColors.error,
                      fontWeight: FontWeight.w700,
                    ),
                    child: Text(
                      _currencyFormat.format(remainingBalance),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // ─── Error Message ────────────────────────────────────
        if (!splitState.isValid && splitState.errorMessage != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                const Icon(Icons.warning_amber_rounded,
                    color: AppColors.error, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    splitState.errorMessage!,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.error,
                    ),
                  ),
                ),
              ],
            ),
          ),

        const SizedBox(height: 8),

        // ─── Participant List with Progress Bars ──────────────
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: splitState.participants.length,
            itemBuilder: (context, index) {
              final participant = splitState.participants[index];
              return _ParticipantAdjustTile(
                participant: participant,
                totalBill: splitState.totalBill,
                currencyFormat: _currencyFormat,
                onLock: (amount) {
                  HapticFeedback.mediumImpact();
                  ref.read(splitNotifierProvider.notifier)
                      .lockAmount(participant.contactName, amount);
                },
                onUnlock: () {
                  HapticFeedback.lightImpact();
                  ref.read(splitNotifierProvider.notifier)
                      .unlockAmount(participant.contactName);
                },
              );
            },
          ),
        ),

        // ─── Save Button ──────────────────────────────────────
        Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: splitState.isValid ? _saveTransaction : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accentGreen,
                disabledBackgroundColor: AppColors.surface,
                foregroundColor: AppColors.background,
                disabledForegroundColor: AppColors.textHint,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
              child: Text(
                'Save Transaction',
                style: AppTextStyles.button.copyWith(
                  color: splitState.isValid
                      ? AppColors.background
                      : AppColors.textHint,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  PARTICIPANT ADJUSTMENT TILE
// ═══════════════════════════════════════════════════════════════════

class _ParticipantAdjustTile extends StatefulWidget {
  final Participant participant;
  final double totalBill;
  final NumberFormat currencyFormat;
  final Function(double) onLock;
  final VoidCallback onUnlock;

  const _ParticipantAdjustTile({
    required this.participant,
    required this.totalBill,
    required this.currencyFormat,
    required this.onLock,
    required this.onUnlock,
  });

  @override
  State<_ParticipantAdjustTile> createState() => _ParticipantAdjustTileState();
}

class _ParticipantAdjustTileState extends State<_ParticipantAdjustTile>
    with SingleTickerProviderStateMixin {
  bool _isEditing = false;
  late TextEditingController _editController;
  late AnimationController _lockAnimController;
  late Animation<double> _lockScale;

  @override
  void initState() {
    super.initState();
    _editController = TextEditingController();
    _lockAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _lockScale = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _lockAnimController, curve: Curves.elasticOut),
    );
    if (widget.participant.isLocked) {
      _lockAnimController.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(covariant _ParticipantAdjustTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.participant.isLocked && !oldWidget.participant.isLocked) {
      _lockAnimController.forward();
    } else if (!widget.participant.isLocked && oldWidget.participant.isLocked) {
      _lockAnimController.reverse();
    }
  }

  @override
  void dispose() {
    _editController.dispose();
    _lockAnimController.dispose();
    super.dispose();
  }

  void _startEditing() {
    setState(() {
      _isEditing = true;
      _editController.text =
          widget.participant.amountOwed.toStringAsFixed(2);
    });
  }

  void _confirmEdit() {
    final newAmount = double.tryParse(_editController.text);
    if (newAmount != null && newAmount >= 0) {
      widget.onLock(newAmount);
    }
    setState(() => _isEditing = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.participant;
    final fraction = widget.totalBill > 0
        ? (p.amountOwed / widget.totalBill).clamp(0.0, 1.0)
        : 0.0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.isLocked
            ? AppColors.locked.withValues(alpha: 0.06)
            : AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: p.isLocked
            ? Border.all(color: AppColors.locked.withValues(alpha: 0.3), width: 1)
            : null,
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Avatar
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    p.contactName[0].toUpperCase(),
                    style: AppTextStyles.heading3.copyWith(
                      color: p.isLocked
                          ? AppColors.locked
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Name
              Expanded(
                child: Text(p.contactName, style: AppTextStyles.heading3),
              ),

              // Lock/Unlock icon
              if (p.isLocked)
                ScaleTransition(
                  scale: _lockScale,
                  child: GestureDetector(
                    onTap: widget.onUnlock,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: AppColors.locked.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.lock_rounded,
                        size: 16,
                        color: AppColors.locked,
                      ),
                    ),
                  ),
                ),

              const SizedBox(width: 12),

              // Amount — tappable for editing
              _isEditing
                  ? SizedBox(
                      width: 100,
                      child: TextField(
                        controller: _editController,
                        autofocus: true,
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                        textAlign: TextAlign.right,
                        style: AppTextStyles.amountInline.copyWith(
                          color: AppColors.locked,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                              RegExp(r'^\d+\.?\d{0,2}')),
                        ],
                        decoration: const InputDecoration(
                          isDense: true,
                          contentPadding:
                              EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                          filled: true,
                          fillColor: AppColors.surfaceElevated,
                          border: InputBorder.none,
                        ),
                        onSubmitted: (_) => _confirmEdit(),
                        onTapOutside: (_) => _confirmEdit(),
                      ),
                    )
                  : GestureDetector(
                      onTap: _startEditing,
                      child: Text(
                        widget.currencyFormat.format(p.amountOwed),
                        style: AppTextStyles.amountInline.copyWith(
                          color: p.isLocked
                              ? AppColors.locked
                              : AppColors.textPrimary,
                        ),
                      ),
                    ),
            ],
          ),

          const SizedBox(height: 12),

          // ─── Progress Bar ───────────────────────────────────
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeInOut,
              height: 6,
              child: LinearProgressIndicator(
                value: fraction,
                backgroundColor: AppColors.surfaceElevated,
                color: p.isLocked ? AppColors.locked : AppColors.primaryAction,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
