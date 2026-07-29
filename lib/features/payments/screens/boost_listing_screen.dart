import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/mpesa_service.dart';
import '../../../core/services/app_provider.dart';
import '../../../models/mpesa_transaction.dart';
import '../../../models/property_model.dart';
import '../../../widgets/common_widgets.dart';
import '../../../features/payments/screens/mpesa_waiting_screen.dart';
import '../../../core/services/boost_package_service.dart';

class BoostListingScreen extends StatefulWidget {
  const BoostListingScreen({super.key});

  @override
  State<BoostListingScreen> createState() => _BoostListingScreenState();
}

class _BoostListingScreenState extends State<BoostListingScreen> {
  final _mpesaService = MpesaService();
  final _phoneCtrl    = TextEditingController();

  BoostPackage? _selected;
  bool _loading = false;
  String? _error;

  late PropertyModel _property;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    _property = ModalRoute.of(context)!.settings.arguments as PropertyModel;

    // Pre-fill phone from user profile
    final phone = context.read<AppProvider>().currentUser?.phone ?? '';
    _phoneCtrl.text = phone.replaceAll('+254', '0');
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _pay() async {
    if (_selected == null) return;
    final phone = _phoneCtrl.text.trim();
    if (phone.isEmpty || phone.length < 9) {
      setState(() => _error = 'Enter a valid M-Pesa phone number');
      return;
    }

    setState(() { _loading = true; _error = null; });

    try {
      final uid = context.read<AppProvider>().currentUser!.uid;
      final tx  = await _mpesaService.initiateBoost(
        userId:      uid,
        propertyId:  _property.id,
        package:     _selected!,
        phoneNumber: phone,
      );

      if (!mounted) return;

      // Navigate to the waiting screen — it streams the result
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => MpesaWaitingScreen(
            transaction: tx,
            package:     _selected!,
            property:    _property,
          ),
        ),
      );
    } on MpesaException catch (e) {
      setState(() { _loading = false; _error = e.message; });
    } catch (e) {
      setState(() {
        _loading = false;
        _error   = 'Could not connect to payment server. Check your internet and try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Boost listing', style: AppText.h4),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(0.5),
          child: Container(height: 0.5, color: AppColors.border),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Property card
                  _PropertySummaryCard(property: _property),
                  const SizedBox(height: 8),

                  // Info banner
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.accentLight,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Row(
                      children: const [
                        Icon(Icons.bolt_rounded, size: 18, color: AppColors.accent),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Boosted listings get up to 10× more views from active tenants.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.warning,
                              fontFamily: 'Inter',
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  const Text('Choose a package', style: AppText.h4),
                  const SizedBox(height: 12),

                  // Package cards
                  StreamBuilder<List<BoostPackage>>(
                    stream: BoostPackageService.instance.streamPackages(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(
                          child: CircularProgressIndicator(),
                        );
                      }

                      if (snapshot.hasError) {
                        debugPrint(snapshot.error.toString());
                        debugPrintStack(stackTrace: snapshot.stackTrace);

                        return Center(
                          child: Text(snapshot.error.toString()),
                        );
                      }

                      final packages = snapshot.data ?? [];

                      return Column(
                        children: packages.map((pkg) {
                          return _PackageCard(
                            package: pkg,
                            selected: _selected?.id == pkg.id,
                            onTap: () {
                              setState(() {
                                _selected = pkg;
                              });
                            },
                          );
                        }).toList(),
                      );
                    },
                  ),

                  const SizedBox(height: 24),

                  // Phone input
                  if (_selected != null) ...[
                    const Text('M-Pesa phone number', style: AppText.h4),
                    const SizedBox(height: 6),
                    Text(
                      'Enter the number where you will receive the payment prompt.',
                      style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                          fontFamily: 'Inter'),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 14),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: const Text('🇰🇪 +254',
                              style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                  fontFamily: 'Inter')),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: _phoneCtrl,
                            keyboardType: TextInputType.phone,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(10),
                            ],
                            decoration: const InputDecoration(
                              hintText: '07XX XXX XXX',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF25D36610),
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        border: Border.all(
                            color: const Color(0xFF25D36630), width: 0.5),
                      ),
                      child: Row(
                        children: const [
                          Icon(Icons.lock_outline,
                              size: 14, color: Color(0xFF128C7E)),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'You will receive an M-Pesa STK push on this number. '
                                  'Enter your M-Pesa PIN to complete payment.',
                              style: TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF128C7E),
                                  fontFamily: 'Inter',
                                  height: 1.4),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  if (_error != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.dangerLight,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline,
                              size: 16, color: AppColors.danger),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(_error!,
                                style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.danger,
                                    fontFamily: 'Inter')),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Bottom CTA
          Container(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
            decoration: BoxDecoration(
              color: AppColors.white,
              border: const Border(
                  top: BorderSide(color: AppColors.border, width: 0.5)),
            ),
            child: Column(
              children: [
                if (_selected != null)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total:',
                          style: TextStyle(
                              fontSize: 14,
                              color: AppColors.textSecondary,
                              fontFamily: 'Inter')),
                      Text(
                        'KSh ${_selected!.amount.toInt()}',
                        style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                            fontFamily: 'Inter'),
                      ),
                    ],
                  ),
                if (_selected != null) const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: (_selected != null && !_loading) ? _pay : null,
                  child: _loading
                      ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                      : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const _MpesaLogo(),
                      const SizedBox(width: 10),
                      Text(
                        _selected != null
                            ? 'Pay KSh ${_selected!.amount.toInt()} via M-Pesa'
                            : 'Select a package to continue',
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Secured by Safaricom M-Pesa · STK Push',
                  style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textMuted,
                      fontFamily: 'Inter'),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Package card widget ─────────────────────────────────────
class _PackageCard extends StatelessWidget {
  final BoostPackage package;
  final bool selected;
  final VoidCallback onTap;

  const _PackageCard({
    required this.package,
    required this.selected,
    required this.onTap,
  });

  Color get _color {
    switch (package.type) {
      case TransactionType.boostBronze: return const Color(0xFFCD7F32);
      case TransactionType.boostSilver: return const Color(0xFF9E9E9E);
      case TransactionType.boostGold:   return const Color(0xFFFFB300);
      default:                          return AppColors.brand;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected ? _color.withOpacity(0.06) : AppColors.white,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: selected ? _color : AppColors.border,
            width: selected ? 2 : 0.5,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: _color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Center(
                    child: Text(package.emoji,
                        style: const TextStyle(fontSize: 20)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(package.name,
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: _color,
                              fontFamily: 'Inter')),
                      Text('${package.days} days',
                          style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textMuted,
                              fontFamily: 'Inter')),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'KSh ${package.amount.toInt()}',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: _color,
                          fontFamily: 'Inter'),
                    ),
                    Text(
                      'KSh ${(package.amount / package.days).toStringAsFixed(0)}/day',
                      style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                          fontFamily: 'Inter'),
                    ),
                  ],
                ),
                const SizedBox(width: 8),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: selected ? _color : Colors.transparent,
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: selected ? _color : AppColors.border,
                        width: 1.5),
                  ),
                  child: selected
                      ? const Icon(Icons.check_rounded,
                      size: 13, color: Colors.white)
                      : null,
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(color: AppColors.border, height: 1),
            const SizedBox(height: 10),
            ...package.features.map((f) => Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Row(
                children: [
                  Icon(Icons.check_circle_rounded,
                      size: 13, color: _color),
                  const SizedBox(width: 8),
                  Text(f,
                      style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          fontFamily: 'Inter')),
                ],
              ),
            )),
          ],
        ),
      ),
    );
  }
}

// ── Property summary card ───────────────────────────────────
class _PropertySummaryCard extends StatelessWidget {
  final PropertyModel property;
  const _PropertySummaryCard({required this.property});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.brandLight,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: const Icon(Icons.home_outlined,
                color: AppColors.brand, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(property.title,
                    style: AppText.bodyMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                Text(property.locationLabel,
                    style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                        fontFamily: 'Inter')),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── M-Pesa logo widget ──────────────────────────────────────
class _MpesaLogo extends StatelessWidget {
  const _MpesaLogo();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Center(
        child: Text(
          'M',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            color: const Color(0xFF4CAF50),
            fontFamily: 'Inter',
          ),
        ),
      ),
    );
  }
}
