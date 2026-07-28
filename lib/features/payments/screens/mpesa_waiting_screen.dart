import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/mpesa_service.dart';
import '../../../models/mpesa_transaction.dart';
import '../../../models/property_model.dart';
import '../../../features/payments/screens/payment_result_screen.dart';

class MpesaWaitingScreen extends StatefulWidget {
  final MpesaTransaction transaction;
  final BoostPackage package;
  final PropertyModel property;

  const MpesaWaitingScreen({
    super.key,
    required this.transaction,
    required this.package,
    required this.property,
  });

  @override
  State<MpesaWaitingScreen> createState() => _MpesaWaitingScreenState();
}

class _MpesaWaitingScreenState extends State<MpesaWaitingScreen>
    with SingleTickerProviderStateMixin {
  final _mpesaService = MpesaService();

  late AnimationController _pulseCtrl;
  late Animation<double>   _pulseAnim;

  StreamSubscription<MpesaTransaction>? _txSub;
  Timer? _timeoutTimer;
  int _secondsRemaining = 120; // 2-minute window
  bool _navigating = false;

  @override
  void initState() {
    super.initState();

    // Pulse animation for the waiting indicator
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );

    _startListening();
    _startCountdown();
  }

  void _startListening() {
    _txSub = _mpesaService
        .transactionStream(widget.transaction.id)
        .listen((tx) {
      if (_navigating) return;
      if (tx.status == TransactionStatus.completed ||
          tx.status == TransactionStatus.failed) {
        _navigateToResult(tx);
      }
    });
  }

  void _startCountdown() {
    _timeoutTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) { t.cancel(); return; }
      setState(() => _secondsRemaining--);
      if (_secondsRemaining <= 0) {
        t.cancel();
        if (!_navigating) {
          _navigateToResult(
            widget.transaction.copyWith(
              status:     TransactionStatus.timedOut,
              resultDesc: 'Payment timed out. No response received.',
            ),
          );
        }
      }
    });
  }

  void _navigateToResult(MpesaTransaction tx) {
    if (_navigating) return;
    _navigating = true;
    _txSub?.cancel();
    _timeoutTimer?.cancel();

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => PaymentResultScreen(
          transaction: tx,
          package:     widget.package,
          property:    widget.property,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _txSub?.cancel();
    _timeoutTimer?.cancel();
    super.dispose();
  }

  String get _timeDisplay {
    final m = _secondsRemaining ~/ 60;
    final s = _secondsRemaining % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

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

              // Pulsing M-Pesa logo
              ScaleTransition(
                scale: _pulseAnim,
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F5E9),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF4CAF50).withOpacity(0.2),
                        blurRadius: 24,
                        spreadRadius: 8,
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Text(
                      'M',
                      style: TextStyle(
                        fontSize: 48,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF4CAF50),
                        fontFamily: 'Inter',
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 32),

              const Text(
                'Check your phone',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  fontFamily: 'Inter',
                ),
              ),

              const SizedBox(height: 12),

              Text(
                'An M-Pesa prompt has been sent to\n${widget.transaction.phoneNumber}.\n\nEnter your M-Pesa PIN to complete payment.',
                style: const TextStyle(
                  fontSize: 15,
                  color: AppColors.textMuted,
                  fontFamily: 'Inter',
                  height: 1.6,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 32),

              // Payment summary
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: AppColors.border, width: 0.5),
                ),
                child: Column(
                  children: [
                    _summaryRow('Package',
                        '${widget.package.emoji} ${widget.package.name}'),
                    const Divider(height: 20, color: AppColors.border),
                    _summaryRow('Duration', '${widget.package.days} days'),
                    const Divider(height: 20, color: AppColors.border),
                    _summaryRow('Amount',
                        'KSh ${widget.package.amount.toInt()}',
                        bold: true),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // Countdown
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: _secondsRemaining <= 30
                      ? AppColors.dangerLight
                      : AppColors.brandLight,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.timer_outlined,
                      size: 16,
                      color: _secondsRemaining <= 30
                          ? AppColors.danger
                          : AppColors.brand,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Prompt expires in $_timeDisplay',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: _secondsRemaining <= 30
                            ? AppColors.danger
                            : AppColors.brand,
                        fontFamily: 'Inter',
                      ),
                    ),
                  ],
                ),
              ),

              const Spacer(),

              // Cancel
              TextButton(
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: const Text('Cancel payment?'),
                      content: const Text(
                          'If you already entered your M-Pesa PIN, the payment may still go through.'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Keep waiting'),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.pop(context); // close dialog
                            Navigator.pop(context); // close waiting screen
                          },
                          style: TextButton.styleFrom(
                              foregroundColor: AppColors.danger),
                          child: const Text('Cancel'),
                        ),
                      ],
                    ),
                  );
                },
                child: const Text(
                  'Cancel',
                  style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 14,
                      fontFamily: 'Inter'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String value, {bool bold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 13,
                color: AppColors.textMuted,
                fontFamily: 'Inter')),
        Text(value,
            style: TextStyle(
                fontSize: 13,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                color: bold ? AppColors.brand : AppColors.textPrimary,
                fontFamily: 'Inter')),
      ],
    );
  }
}
