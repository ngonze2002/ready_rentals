import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/app_provider.dart';
import '../../../models/user_model.dart';

// ──────────────────────────────────────────────────────────
// Entry point — a modal bottom sheet opened from ProfileScreen.
// Call: _showBecomeLandlordSheet(context)
// ──────────────────────────────────────────────────────────
void showBecomeLandlordSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _BecomeLandlordSheet(),
  );
}

class _BecomeLandlordSheet extends StatelessWidget {
  const _BecomeLandlordSheet();

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.of(context).size.height;
    return Container(
      height: screenH * 0.92,
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: const _BecomeLandlordFlow(),
    );
  }
}

// ──────────────────────────────────────────────────────────
// 3-step flow:  Benefits → Details form → Success
// ──────────────────────────────────────────────────────────
class _BecomeLandlordFlow extends StatefulWidget {
  const _BecomeLandlordFlow();

  @override
  State<_BecomeLandlordFlow> createState() => _BecomeLandlordFlowState();
}

class _BecomeLandlordFlowState extends State<_BecomeLandlordFlow> {
  int _step = 0; // 0 = benefits, 1 = form, 2 = success

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: anim,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.05, 0),
            end: Offset.zero,
          ).animate(anim),
          child: child,
        ),
      ),
      child: switch (_step) {
        0 => _BenefitsStep(
          key: const ValueKey(0),
          onContinue: () => setState(() => _step = 1),
        ),
        1 => _DetailsStep(
          key: const ValueKey(1),
          onBack:    () => setState(() => _step = 0),
          onSuccess: () => setState(() => _step = 2),
        ),
        _ => _SuccessStep(
          key: const ValueKey(2),
          onDone: () => Navigator.pushNamedAndRemoveUntil(
            context, AppRoutes.landlordDashboard, (_) => false,
          ),
        ),
      },
    );
  }
}

// ──────────────────────────────────────────────────────────
// STEP 1 — Benefits overview
// ──────────────────────────────────────────────────────────
class _BenefitsStep extends StatelessWidget {
  final VoidCallback onContinue;
  const _BenefitsStep({super.key, required this.onContinue});

  static const _benefits = [
    (Icons.home_outlined,          AppColors.brand,   'List your properties',
    'Publish vacant units and reach thousands of tenants instantly.'),
    (Icons.visibility_outlined,    AppColors.info,    'Track views and inquiries',
    'See how many tenants have viewed each listing and messaged you.'),
    (Icons.bolt_rounded,           AppColors.accent,  'Boost listings with M-Pesa',
    'Promote a listing to the top of search results with a single payment.'),
    (Icons.speed_rounded,          AppColors.brand,   'Fill vacancies faster',
    'Reduce the time units sit empty — most landlords get inquiries within 24 hours.'),
    (Icons.lock_open_outlined,     AppColors.success, 'Manage multiple units',
    'Toggle vacant/occupied instantly from one dashboard.'),
    (Icons.verified_outlined,      AppColors.brand,   'Get verified',
    'Earn a trusted badge after our team inspects your property.'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Handle
        _Handle(),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF1B7A4D), Color(0xFF2EA06A)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Icon(Icons.house_rounded,
                          size: 36, color: Colors.white),
                      SizedBox(height: 12),
                      Text(
                        'Become a landlord',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          fontFamily: 'Inter',
                          letterSpacing: -0.3,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'List your properties and connect directly '
                            'with thousands of tenants across Kenya.',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.white70,
                          fontFamily: 'Inter',
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                const Text('Why list on ReadyRentals?',
                    style: AppText.h4),
                const SizedBox(height: 14),

                // Benefits list
                ...List.generate(_benefits.length, (i) {
                  final b = _benefits[i];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: b.$2.withOpacity(0.1),
                            borderRadius:
                            BorderRadius.circular(AppRadius.sm),
                          ),
                          child: Icon(b.$1, size: 20, color: b.$2),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(b.$3,
                                  style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                      fontFamily: 'Inter')),
                              const SizedBox(height: 2),
                              Text(b.$4,
                                  style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textMuted,
                                      fontFamily: 'Inter',
                                      height: 1.45)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }),

                const SizedBox(height: 16),

                // Trust signals
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceAlt,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border:
                    Border.all(color: AppColors.border, width: 0.5),
                  ),
                  child: Row(
                    children: const [
                      Icon(Icons.people_outline_rounded,
                          size: 18, color: AppColors.brand),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Join 2,400+ landlords already listing on '
                              'ReadyRentals across Nairobi and beyond.',
                          style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                              fontFamily: 'Inter',
                              height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),
              ],
            ),
          ),
        ),
        // CTA
        _BottomBar(
          child: ElevatedButton(
            onPressed: onContinue,
            child: const Text('Get started — it\'s free'),
          ),
        ),
      ],
    );
  }
}

// ──────────────────────────────────────────────────────────
// STEP 2 — Details form
// ──────────────────────────────────────────────────────────
class _DetailsStep extends StatefulWidget {
  final VoidCallback onBack;
  final VoidCallback onSuccess;
  const _DetailsStep({
    super.key,
    required this.onBack,
    required this.onSuccess,
  });

  @override
  State<_DetailsStep> createState() => _DetailsStepState();
}

class _DetailsStepState extends State<_DetailsStep> {
  final _formKey       = GlobalKey<FormState>();
  final _nationalIdCtrl = TextEditingController();
  final _altPhoneCtrl  = TextEditingController();
  String _businessType = 'Individual landlord';
  bool _agreedToTerms  = false;
  bool _submitting     = false;
  String? _error;

  @override
  void dispose() {
    _nationalIdCtrl.dispose();
    _altPhoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_agreedToTerms) {
      setState(() => _error =
      'Please agree to the landlord terms before continuing.');
      return;
    }

    setState(() { _submitting = true; _error = null; });

    try {
      final provider = context.read<AppProvider>();
      final uid = provider.currentUser!.uid;
      final authService = AuthService();

      // 1. Update Firestore — change role and save landlord details
      await authService.updateUserProfile(uid, {
        'role':         'landlord',
        'nationalId':   _nationalIdCtrl.text.trim(),
        'businessType': _businessType,
        'landlordSince': DateTime.now().toIso8601String(),
        'updatedAt':    DateTime.now().toIso8601String(),
      });

      // 2. Reload the user so AppProvider reflects the new role
      await provider.loadUser(uid);

      if (!mounted) return;
      widget.onSuccess();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = 'Something went wrong. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.read<AppProvider>().currentUser;

    return Column(
      children: [
        _Handle(),
        // Step header
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded,
                    size: 18),
                onPressed: widget.onBack,
                padding: EdgeInsets.zero,
              ),
              const SizedBox(width: 4),
              const Text('Landlord details', style: AppText.h4),
            ],
          ),
        ),
        const Divider(height: 16, color: AppColors.border),

        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Pre-filled info banner
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.brandLight,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.person_outline,
                            size: 18, color: AppColors.brand),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(user?.fullName ?? '',
                                  style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.brand,
                                      fontFamily: 'Inter')),
                              Text(user?.phone ?? '',
                                  style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.brand,
                                      fontFamily: 'Inter')),
                            ],
                          ),
                        ),
                        const Icon(Icons.check_circle_rounded,
                            size: 16, color: AppColors.brand),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // National ID
                  _label('National ID number *'),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _nationalIdCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(8),
                    ],
                    decoration: const InputDecoration(
                      hintText: 'e.g. 12345678',
                      prefixIcon: Icon(Icons.badge_outlined,
                          size: 20, color: AppColors.textMuted),
                      helperText:
                      'Used for identity verification only. Not shown to tenants.',
                    ),
                    validator: (v) =>
                    v != null && v.trim().length >= 7
                        ? null
                        : 'Enter a valid National ID (7–8 digits)',
                  ),
                  const SizedBox(height: 16),

                  // Business type
                  _label('Type of landlord'),
                  const SizedBox(height: 10),
                  ...['Individual landlord',
                    'Property agent / broker',
                    'Real estate company',
                    'Estate manager',
                  ].map((type) {
                    final selected = _businessType == type;
                    return GestureDetector(
                      onTap: () => setState(() => _businessType = type),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 13),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.brandLight
                              : AppColors.white,
                          borderRadius:
                          BorderRadius.circular(AppRadius.md),
                          border: Border.all(
                            color: selected
                                ? AppColors.brand
                                : AppColors.border,
                            width: selected ? 1.5 : 0.5,
                          ),
                        ),
                        child: Row(
                          children: [
                            AnimatedContainer(
                              duration:
                              const Duration(milliseconds: 150),
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                color: selected
                                    ? AppColors.brand
                                    : Colors.transparent,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: selected
                                      ? AppColors.brand
                                      : AppColors.border,
                                  width: 1.5,
                                ),
                              ),
                              child: selected
                                  ? const Icon(Icons.check_rounded,
                                  size: 12, color: Colors.white)
                                  : null,
                            ),
                            const SizedBox(width: 12),
                            Text(type,
                                style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: selected
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                    color: selected
                                        ? AppColors.brand
                                        : AppColors.textPrimary,
                                    fontFamily: 'Inter')),
                          ],
                        ),
                      ),
                    );
                  }),

                  const SizedBox(height: 16),

                  // Terms agreement
                  GestureDetector(
                    onTap: () => setState(
                            () => _agreedToTerms = !_agreedToTerms),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: _agreedToTerms
                            ? AppColors.brandLight
                            : AppColors.surfaceAlt,
                        borderRadius:
                        BorderRadius.circular(AppRadius.md),
                        border: Border.all(
                          color: _agreedToTerms
                              ? AppColors.brand
                              : AppColors.border,
                          width: _agreedToTerms ? 1.5 : 0.5,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: _agreedToTerms
                                  ? AppColors.brand
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(5),
                              border: Border.all(
                                color: _agreedToTerms
                                    ? AppColors.brand
                                    : AppColors.border,
                                width: 1.5,
                              ),
                            ),
                            child: _agreedToTerms
                                ? const Icon(Icons.check_rounded,
                                size: 14, color: Colors.white)
                                : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text.rich(
                              TextSpan(
                                text: 'I agree to the ',
                                style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                    fontFamily: 'Inter',
                                    height: 1.5),
                                children: [
                                  TextSpan(
                                    text: 'Landlord Terms of Service',
                                    style: const TextStyle(
                                      color: AppColors.brand,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const TextSpan(
                                    text:
                                    '. I confirm that all information '
                                        'I provide is accurate and that I '
                                        'have the right to rent the listed properties.',
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    _ErrorBanner(message: _error!),
                  ],

                  const SizedBox(height: 28),
                ],
              ),
            ),
          ),
        ),

        _BottomBar(
          child: ElevatedButton(
            onPressed: _submitting ? null : _submit,
            child: _submitting
                ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white))
                : const Text('Upgrade to landlord account'),
          ),
        ),
      ],
    );
  }

  Widget _label(String text) => Text(text,
      style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: AppColors.textSecondary,
          fontFamily: 'Inter'));
}

// ──────────────────────────────────────────────────────────
// STEP 3 — Success
// ──────────────────────────────────────────────────────────
class _SuccessStep extends StatelessWidget {
  final VoidCallback onDone;
  const _SuccessStep({super.key, required this.onDone});

  @override
  Widget build(BuildContext context) {
    final name = context.read<AppProvider>().currentUser?.fullName
        .split(' ')
        .first ??
        'there';

    return Column(
      children: [
        _Handle(),
        Expanded(
          child: Padding(
            padding:
            const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Animated checkmark circle
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.6, end: 1.0),
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.elasticOut,
                  builder: (_, scale, child) =>
                      Transform.scale(scale: scale, child: child),
                  child: Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      color: AppColors.brandLight,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.brand.withOpacity(0.2),
                          blurRadius: 24,
                          spreadRadius: 4,
                        ),
                      ],
                    ),
                    child: const Icon(Icons.check_rounded,
                        size: 48, color: AppColors.brand),
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  'Welcome, $name! 🎉',
                  style: AppText.h2,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                const Text(
                  'Your account is now a landlord account. '
                      'You can start listing properties right away — '
                      'you get 3 free listings to begin with.',
                  style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textMuted,
                      fontFamily: 'Inter',
                      height: 1.6),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),

                // Next steps
                _NextStepTile(
                  step: '1',
                  title: 'Add your first listing',
                  subtitle:
                  'Tap "Add listing" on the dashboard to get started.',
                  icon: Icons.add_home_outlined,
                ),
                const SizedBox(height: 10),
                _NextStepTile(
                  step: '2',
                  title: 'Upload photos',
                  subtitle:
                  'Listings with 4+ photos get 3× more views.',
                  icon: Icons.photo_camera_outlined,
                ),
                const SizedBox(height: 10),
                _NextStepTile(
                  step: '3',
                  title: 'Request verification',
                  subtitle:
                  'Our team will visit and add a Verified badge.',
                  icon: Icons.verified_outlined,
                ),
              ],
            ),
          ),
        ),
        _BottomBar(
          child: ElevatedButton.icon(
            onPressed: onDone,
            icon: const Icon(Icons.dashboard_outlined, size: 18),
            label: const Text('Go to landlord dashboard'),
          ),
        ),
      ],
    );
  }
}

// ──────────────────────────────────────────────────────────
// SHARED SMALL WIDGETS
// ──────────────────────────────────────────────────────────

class _Handle extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 36,
        height: 4,
        margin: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.border,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  final Widget child;
  const _BottomBar({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          20, 12, 20, MediaQuery.of(context).padding.bottom + 16),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(
            top: BorderSide(color: AppColors.border, width: 0.5)),
      ),
      child: SizedBox(width: double.infinity, child: child),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.dangerLight,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: const Color(0xFFF5C6C6), width: 0.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline,
              size: 16, color: AppColors.danger),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message,
                style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.danger,
                    fontFamily: 'Inter',
                    height: 1.4)),
          ),
        ],
      ),
    );
  }
}

class _NextStepTile extends StatelessWidget {
  final String step;
  final String title;
  final String subtitle;
  final IconData icon;

  const _NextStepTile({
    required this.step,
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.brandLight,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Center(
              child: Text(step,
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.brand,
                      fontFamily: 'Inter')),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                        fontFamily: 'Inter')),
                Text(subtitle,
                    style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                        fontFamily: 'Inter')),
              ],
            ),
          ),
          Icon(icon, size: 20, color: AppColors.brand),
        ],
      ),
    );
  }
}