import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../services/firestore_service.dart';
import '../config/theme/app_colors.dart';

class SplitDetailsScreen extends StatelessWidget {
  final String splitId;

  const SplitDetailsScreen({super.key, required this.splitId});

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(locale: 'en_IN', symbol: '₹');

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Split Details',
          style: GoogleFonts.outfit(
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        backgroundColor: AppColors.background,
        elevation: 0,
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance.collection('splits').doc(splitId).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError || !snapshot.hasData || !snapshot.data!.exists) {
            return Center(
              child: Text(
                'Split not found or error loading details',
                style: GoogleFonts.outfit(color: AppColors.error),
              ),
            );
          }

          final data = snapshot.data!.data() as Map<String, dynamic>;
          final totalBill = (data['totalBill'] as num?)?.toDouble() ?? 0.0;
          final category = data['category'] as String? ?? 'Misc 📦';
          final timestamp = data['timestamp'] as Timestamp?;
          final date = timestamp?.toDate() ?? DateTime.now();
          final dateStr = DateFormat('MMM dd, yyyy - h:mm a').format(date);
          final participants = List<Map<String, dynamic>>.from(data['participants'] ?? []);

          // Extract emoji from category string (assumes 'Name Emoji' format)
          final parts = category.split(' ');
          final emoji = parts.length > 1 ? parts.last : '📦';
          final categoryName = category.replaceAll(emoji, '').trim();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ─── Header Card ──────────────────────────────
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: const Color(0xFF242424),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Center(
                        child: Text(emoji, style: const TextStyle(fontSize: 32)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      categoryName,
                      style: GoogleFonts.outfit(
                        color: Colors.white70,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      currencyFormat.format(totalBill),
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 36,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      dateStr,
                      style: GoogleFonts.outfit(
                        color: Colors.white54,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),

              // ─── Participants List ──────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Text(
                  'PARTICIPANTS',
                  style: GoogleFonts.outfit(
                    color: Colors.white54,
                    fontSize: 12,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: participants.length,
                  itemBuilder: (context, index) {
                    final p = participants[index];
                    final pName = p['name'] as String? ?? 'Unknown';
                    final pAmount = (p['amount'] as num?)?.toDouble() ?? 0.0;
                    final isPaid = p['isPaid'] as bool? ?? false;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1A1A1A),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: CheckboxListTile(
                        value: isPaid,
                        onChanged: (val) async {
                          if (val == null) return;
                          await FirestoreService().toggleParticipantPaidStatus(
                            splitId,
                            pName,
                            val,
                          );
                        },
                        title: Text(
                          pName,
                          style: GoogleFonts.outfit(
                            color: isPaid ? Colors.white54 : Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            decoration: isPaid ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        subtitle: Text(
                          currencyFormat.format(pAmount),
                          style: GoogleFonts.outfit(
                            color: isPaid ? Colors.white38 : Theme.of(context).colorScheme.primary,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        activeColor: Theme.of(context).colorScheme.primary,
                        checkColor: Colors.black,
                        checkboxShape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
