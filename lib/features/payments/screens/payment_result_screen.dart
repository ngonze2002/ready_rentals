import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../models/mpesa_transaction.dart';
import '../../../models/property_model.dart';

class PaymentResultScreen extends StatelessWidget {
  final MpesaTransaction transaction;
  final BoostPackage package;
  final PropertyModel property;

  const PaymentResultScreen({
    super.key,
    required this.transaction,
    required this.package,
    required this.property,
  });

  bool get _success => transaction.status == TransactionStatus.completed;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            children: [
              const Spacer(),

              // Icon
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: _success
                      ? AppColors.brandLight
                      : AppColors.dangerLight,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _success
                      ? Icons.check_circle_rounded
                      : Icons.cancel_rounded,
                  size: 52,
                  color: _success ? AppColors.brand : AppColors.danger,
                ),
              ),

              const SizedBox(height: 28),

              Text(
                _success ? 'Boost activated!' : _failureTitle,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  fontFamily: 'Inter',
                  letterSpacing: -0.3,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 12),

              Text(
                _success
                    ? 'Your listing is now boosted for ${package.days} days. '
                    'It will appear at the top of search results starting now.'
                    : (transaction.resultDesc ?? 'Payment was not completed.'),
                style: const TextStyle(
                  fontSize: 15,
                  color: AppColors.textMuted,
                  fontFamily: 'Inter',
                  height: 1.6,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 32),

              // Receipt / detail card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: AppColors.border, width: 0.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_success) ...[
                      _row('M-Pesa receipt',
                          transaction.mpesaReceiptNumber ?? '—'),
                      const Divider(height: 20, color: AppColors.border),
                    ],
                    _row('Package',
                        '${package.emoji} ${package.name} — ${package.days} days'),
                    const Divider(height: 20, color: AppColors.border),
                    _row('Listing', property.title),
                    const Divider(height: 20, color: AppColors.border),
                    _row('Amount paid', 'KSh ${transaction.amount.toInt()}',
                        bold: true),
                    if (!_success) ...[
                      const Divider(height: 20, color: AppColors.border),
                      _row('Reason',
                          transaction.resultDesc ?? 'Unknown error'),
                    ],
                  ],
                ),
              ),

              if (_success) ...[
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF25D36610),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(
                        color: const Color(0xFF25D36630), width: 0.5),
                  ),
                  child: Row(
                    children: const [
                      Icon(Icons.info_outline,
                          size: 16, color: Color(0xFF128C7E)),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'You will receive an M-Pesa confirmation SMS shortly.',
                          style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF128C7E),
                              fontFamily: 'Inter',
                              height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const Spacer(),

              // CTAs
              ElevatedButton(
                onPressed: () => Navigator.pushNamedAndRemoveUntil(
                  context,
                  _success
                      ? AppRoutes.landlordDashboard
                      : AppRoutes.boostListing,
                      (route) => false,
                  arguments: _success ? null : property,
                ),
                child: Text(_success ? 'Back to dashboard' : 'Try again'),
              ),

              if (_success) ...[
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => Navigator.pushNamedAndRemoveUntil(
                    context,
                    AppRoutes.propertyDetail,
                        (route) => false,
                    arguments: property,
                  ),
                  child: const Text('View my listing'),
                ),
              ],

              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Navigator.pushNamedAndRemoveUntil(
                  context,
                  AppRoutes.landlordDashboard,
                      (route) => false,
                ),
                child: const Text('Go to dashboard',
                    style: TextStyle(color: AppColors.textMuted)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String get _failureTitle {
    switch (transaction.status) {
      case TransactionStatus.timedOut:
        return 'Payment timed out';
      case TransactionStatus.failed:
        return 'Payment failed';
      default:
        return 'Payment incomplete';
    }
  }

  Widget _row(String label, String value, {bool bold = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(label,
              style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                  fontFamily: 'Inter')),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
                fontSize: 13,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                color: bold ? AppColors.brand : AppColors.textPrimary,
                fontFamily: 'Inter'),
          ),
        ),
      ],
    );
  }
}
