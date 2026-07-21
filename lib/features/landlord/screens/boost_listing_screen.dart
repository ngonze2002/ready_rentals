import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/property_model.dart';

class BoostListingScreen extends StatefulWidget {
  const BoostListingScreen({super.key});

  @override
  State<BoostListingScreen> createState() => _BoostListingScreenState();
}

class _BoostListingScreenState extends State<BoostListingScreen> {
  int _selectedPackage = 1;

  final _packages = [
    _Package('Bronze', 7, 500, AppColors.warning,
        ['Top search results for 7 days', 'Featured badge on card', '3× more visibility']),
    _Package('Silver', 14, 800, AppColors.textSecondary,
        ['Top search results for 14 days', 'Featured badge on card', '5× more visibility', 'Priority support']),
    _Package('Gold', 30, 1200, AppColors.accent,
        ['Top search results for 30 days', 'Featured + Boosted badge', '10× more visibility', 'Priority support', 'Social media promotion']),
  ];

  @override
  Widget build(BuildContext context) {
    final property =
        ModalRoute.of(context)!.settings.arguments as PropertyModel;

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
                  // Property card summary
                  Container(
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
                                  style: AppText.caption),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.accentLight,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Row(
                      children: const [
                        Icon(Icons.bolt_rounded,
                            size: 18, color: AppColors.accent),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Boosted listings get up to 10× more views from tenants actively searching your area.',
                            style: TextStyle(
                                fontSize: 12,
                                color: AppColors.warning,
                                fontFamily: 'Inter',
                                height: 1.4),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text('Choose a package', style: AppText.h4),
                  const SizedBox(height: 14),
                  ...List.generate(_packages.length, (i) {
                    final pkg = _packages[i];
                    final selected = _selectedPackage == i;
                    return GestureDetector(
                      onTap: () => setState(() => _selectedPackage = i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: selected
                              ? pkg.color.withValues(alpha: 0.06)
                              : AppColors.white,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(
                            color: selected ? pkg.color : AppColors.border,
                            width: selected ? 2 : 0.5,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: pkg.color.withValues(alpha: 0.15),
                                    borderRadius:
                                        BorderRadius.circular(AppRadius.sm),
                                  ),
                                  child: Icon(Icons.bolt_rounded,
                                      color: pkg.color, size: 22),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(pkg.name,
                                          style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w700,
                                              color: pkg.color,
                                              fontFamily: 'Inter')),
                                      Text('${pkg.days} days',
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
                                    Text('KSh ${pkg.price}',
                                        style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w700,
                                            color: pkg.color,
                                            fontFamily: 'Inter')),
                                    Text(
                                        'KSh ${(pkg.price / pkg.days).toStringAsFixed(0)}/day',
                                        style: const TextStyle(
                                            fontSize: 11,
                                            color: AppColors.textMuted,
                                            fontFamily: 'Inter')),
                                  ],
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  width: 22,
                                  height: 22,
                                  decoration: BoxDecoration(
                                    color: selected ? pkg.color : Colors.transparent,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: selected ? pkg.color : AppColors.border,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: selected
                                      ? const Icon(Icons.check_rounded,
                                          size: 13, color: Colors.white)
                                      : null,
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            const Divider(color: AppColors.border),
                            const SizedBox(height: 8),
                            ...pkg.features.map((f) => Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Row(
                                    children: [
                                      Icon(Icons.check_circle_rounded,
                                          size: 14, color: pkg.color),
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
                  }),
                ],
              ),
            ),
          ),
          // CTA
          Container(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
            decoration: const BoxDecoration(
              color: AppColors.white,
              border: Border(
                  top: BorderSide(color: AppColors.border, width: 0.5)),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total to pay:',
                        style: TextStyle(
                            fontSize: 14,
                            color: AppColors.textSecondary,
                            fontFamily: 'Inter')),
                    Text(
                      'KSh ${_packages[_selectedPackage].price}',
                      style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          fontFamily: 'Inter'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed: () => _confirmPayment(context),
                  icon: const Icon(Icons.phone_android_outlined, size: 18),
                  label: Text(
                      'Pay via M-Pesa · KSh ${_packages[_selectedPackage].price}'),
                ),
                const SizedBox(height: 8),
                const Text('Secure payment via Safaricom M-Pesa STK Push',
                    style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                        fontFamily: 'Inter'),
                    textAlign: TextAlign.center),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _confirmPayment(BuildContext context) {
    final pkg = _packages[_selectedPackage];
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: const Color(0xff4caf5020),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Center(
                  child: Text('M', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Color(0xFF4CAF50)))),
            ),
            const SizedBox(height: 16),
            Text('Pay KSh ${pkg.price} via M-Pesa', style: AppText.h3,
                textAlign: TextAlign.center),
            const SizedBox(height: 8),
            const Text(
                'An STK push will be sent to your registered M-Pesa number. Enter your PIN to complete.',
                style: TextStyle(fontSize: 13, color: AppColors.textMuted, fontFamily: 'Inter', height: 1.5),
                textAlign: TextAlign.center),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('M-Pesa prompt sent to your phone'),
                      backgroundColor: AppColors.brand),
                );
              },
              child: const Text('Send M-Pesa prompt'),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Package {
  final String name;
  final int days;
  final int price;
  final Color color;
  final List<String> features;

  const _Package(this.name, this.days, this.price, this.color, this.features);
}
