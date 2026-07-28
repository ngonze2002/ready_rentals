import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/mpesa_service.dart';
import '../../../core/services/app_provider.dart';
import '../../../models/mpesa_transaction.dart';
import '../../../widgets/common_widgets.dart';

class PaymentHistoryScreen extends StatelessWidget {
  const PaymentHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = context.read<AppProvider>().currentUser?.uid ?? '';
    final mpesaService = MpesaService();

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Payment history', style: AppText.h4),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(0.5),
          child: Container(height: 0.5, color: AppColors.border),
        ),
      ),
      body: StreamBuilder<List<MpesaTransaction>>(
        stream: mpesaService.userTransactions(uid),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(
                child: CircularProgressIndicator(color: AppColors.brand));
          }

          final txs = snap.data ?? [];

          if (txs.isEmpty) {
            return const EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'No payments yet',
              message: 'Your M-Pesa boost payments will appear here.',
            );
          }

          // Summary banner
          final completed = txs.where((t) => t.isSuccess).toList();
          final totalSpent = completed.fold(
              0.0, (sum, t) => sum + t.amount);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Summary card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1B7A4D), Color(0xFF2EA06A)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Total spent on boosts',
                              style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.white70,
                                  fontFamily: 'Inter')),
                          const SizedBox(height: 4),
                          Text(
                            'KSh ${NumberFormat('#,##0').format(totalSpent)}',
                            style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                fontFamily: 'Inter'),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('${completed.length} payment${completed.length != 1 ? 's' : ''}',
                            style: const TextStyle(
                                fontSize: 12,
                                color: Colors.white70,
                                fontFamily: 'Inter')),
                        const SizedBox(height: 4),
                        Text('${txs.length} total',
                            style: const TextStyle(
                                fontSize: 12,
                                color: Colors.white54,
                                fontFamily: 'Inter')),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),
              const Text('Transactions', style: AppText.h4),
              const SizedBox(height: 10),

              ...txs.map((tx) => _TransactionCard(tx: tx)),
            ],
          );
        },
      ),
    );
  }
}

class _TransactionCard extends StatelessWidget {
  final MpesaTransaction tx;
  const _TransactionCard({required this.tx});

  Color get _statusColor {
    if (tx.isSuccess)  return AppColors.success;
    if (tx.isFailed)   return AppColors.danger;
    return AppColors.accent;
  }

  IconData get _statusIcon {
    if (tx.isSuccess)  return Icons.check_circle_rounded;
    if (tx.isFailed)   return Icons.cancel_rounded;
    return Icons.access_time_rounded;
  }

  String get _statusLabel {
    switch (tx.status) {
      case TransactionStatus.completed:  return 'Paid';
      case TransactionStatus.failed:     return 'Failed';
      case TransactionStatus.timedOut:   return 'Timed out';
      case TransactionStatus.pending:    return 'Pending';
      case TransactionStatus.processing: return 'Processing';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            // Icon
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: _statusColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Icon(_statusIcon, color: _statusColor, size: 22),
            ),
            const SizedBox(width: 12),
            // Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tx.typeLabel,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                          fontFamily: 'Inter')),
                  const SizedBox(height: 2),
                  if (tx.mpesaReceiptNumber != null)
                    Text('Receipt: ${tx.mpesaReceiptNumber}',
                        style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textMuted,
                            fontFamily: 'Inter')),
                  Text(
                    _formatDate(tx.createdAt),
                    style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                        fontFamily: 'Inter'),
                  ),
                ],
              ),
            ),
            // Amount + status
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'KSh ${tx.amount.toInt()}',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: tx.isSuccess ? AppColors.brand : AppColors.textPrimary,
                      fontFamily: 'Inter'),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: _statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    _statusLabel,
                    style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: _statusColor,
                        fontFamily: 'Inter'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime d) {
    return DateFormat('d MMM yyyy · h:mm a').format(d);
  }
}
