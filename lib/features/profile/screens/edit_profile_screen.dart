import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/app_provider.dart';
import '../../../models/user_model.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _authService = AuthService();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _phoneCtrl;

  bool _saving = false;

  // Track which fields actually changed so we only write what's needed.
  late String _originalName;
  late String _originalEmail;
  late String _originalPhone;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final user = context.read<AppProvider>().currentUser;

    _originalName = user?.fullName ?? '';
    _originalEmail = user?.email ?? '';
    _originalPhone = _stripPrefix(user?.phone ?? '');

    _nameCtrl = TextEditingController(text: _originalName);
    _emailCtrl = TextEditingController(text: _originalEmail);
    _phoneCtrl = TextEditingController(text: _originalPhone);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  // Strip +254 / 254 prefix so the field always shows 07xx format
  String _stripPrefix(String phone) {
    if (phone.startsWith('+254')) return '0${phone.substring(4)}';
    if (phone.startsWith('254') && phone.length == 12) {
      return '0${phone.substring(3)}';
    }
    return phone;
  }

  // Normalise to +254 format for storage
  String _normalisePhone(String phone) {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('254')) return '+$digits';
    if (digits.startsWith('0') && digits.length == 10) {
      return '+254${digits.substring(1)}';
    }
    // bare 9-digit
    if (digits.length == 9) return '+254$digits';
    return '+254$digits';
  }

  bool get _hasChanges {
    return _nameCtrl.text.trim() != _originalName ||
        _emailCtrl.text.trim() != _originalEmail ||
        _phoneCtrl.text.trim() != _originalPhone;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_hasChanges) {
      Navigator.pop(context);
      return;
    }

    setState(() => _saving = true);

    try {
      final uid = context.read<AppProvider>().currentUser?.uid;
      if (uid == null) return;

      final updates = <String, dynamic>{};

      if (_nameCtrl.text.trim() != _originalName) {
        updates['fullName'] = _nameCtrl.text.trim();
      }
      if (_emailCtrl.text.trim() != _originalEmail) {
        updates['email'] = _emailCtrl.text.trim();
      }
      if (_phoneCtrl.text.trim() != _originalPhone) {
        updates['phone'] = _normalisePhone(_phoneCtrl.text.trim());
      }

      if (updates.isNotEmpty) {
        await _authService.updateUserProfile(uid, updates);
        await context.read<AppProvider>().loadUser(uid);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile updated successfully'),
          backgroundColor: AppColors.brand,
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Update failed: ${e.toString()}'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AppProvider>().currentUser;
    final isLandlord = user?.role == UserRole.landlord;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Edit profile', style: AppText.h4),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: AppColors.brand),
              )
                  : const Text(
                'Save',
                style: TextStyle(
                  color: AppColors.brand,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  fontFamily: 'Inter',
                ),
              ),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(0.5),
          child: Container(height: 0.5, color: AppColors.border),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // ── Role banner ──────────────────────────────────
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: isLandlord
                    ? AppColors.brandLight
                    : AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: isLandlord
                      ? AppColors.brand.withValues(alpha: 0.3)
                      : AppColors.border,
                  width: 0.5,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    isLandlord
                        ? Icons.house_outlined
                        : Icons.person_search_outlined,
                    size: 18,
                    color: isLandlord
                        ? AppColors.brand
                        : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    isLandlord
                        ? 'Landlord account'
                        : 'Tenant account',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isLandlord
                          ? AppColors.brand
                          : AppColors.textSecondary,
                      fontFamily: 'Inter',
                    ),
                  ),
                  if (user?.isVerified == true) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.successLight,
                        borderRadius:
                        BorderRadius.circular(AppRadius.pill),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.verified_rounded,
                              size: 11, color: AppColors.success),
                          SizedBox(width: 4),
                          Text('Verified',
                              style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.success,
                                  fontFamily: 'Inter')),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 24),

            // ── Section label ────────────────────────────────
            _sectionLabel('Personal information'),
            const SizedBox(height: 12),

            // ── Full name ────────────────────────────────────
            _fieldCard(
              children: [
                _fieldRow(
                  icon: Icons.person_outline_rounded,
                  label: 'Full name',
                  field: TextFormField(
                    controller: _nameCtrl,
                    textCapitalization: TextCapitalization.words,
                    style: _inputStyle,
                    decoration: _inputDecoration('e.g. Jane Wanjiru'),
                    onChanged: (_) => setState(() {}),
                    validator: (v) => v != null && v.trim().length >= 2
                        ? null
                        : 'Enter your full name',
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // ── Contact section ──────────────────────────────
            _sectionLabel('Contact details'),
            const SizedBox(height: 12),

            _fieldCard(
              children: [
                // Phone
                _fieldRow(
                  icon: Icons.phone_outlined,
                  iconColor: AppColors.brand,
                  label: 'Phone number',
                  field: TextFormField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                          RegExp(r'[0-9+]')),
                      LengthLimitingTextInputFormatter(13),
                    ],
                    style: _inputStyle,
                    decoration: _inputDecoration('e.g. 0712 345 678'),
                    onChanged: (_) => setState(() {}),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Enter your phone number';
                      }
                      final digits =
                      v.trim().replaceAll(RegExp(r'\D'), '');
                      if (digits.length < 9 || digits.length > 12) {
                        return 'Enter a valid Kenyan number';
                      }
                      return null;
                    },
                  ),
                ),

                // Divider
                Padding(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                      height: 0.5, color: AppColors.border),
                ),

                // Email
                _fieldRow(
                  icon: Icons.email_outlined,
                  iconColor: AppColors.textSecondary,
                  label: 'Email address',
                  field: TextFormField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    style: _inputStyle,
                    decoration:
                    _inputDecoration('e.g. jane@example.com'),
                    onChanged: (_) => setState(() {}),
                    validator: (v) =>
                    v != null && v.contains('@')
                        ? null
                        : 'Enter a valid email address',
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // ── Save button ──────────────────────────────────
            ElevatedButton(
              onPressed: _saving ? null : _save,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
              ),
              child: _saving
                  ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                    strokeWidth: 2.5, color: Colors.white),
              )
                  : const Text('Save changes',
                  style: TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w600)),
            ),

            const SizedBox(height: 12),

            // Hint about phone format
            const Text(
              'Phone numbers are stored in +254 format. '
                  'You can enter 07xx, 254xx, or +254xx — '
                  'we\'ll normalise it automatically.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                color: AppColors.textMuted,
                fontFamily: 'Inter',
                height: 1.5,
              ),
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // ── HELPERS ───────────────────────────────────────────────

  static const TextStyle _inputStyle = TextStyle(
    fontSize: 14,
    fontFamily: 'Inter',
    color: AppColors.textPrimary,
  );

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
          fontSize: 13,
          color: AppColors.textMuted,
          fontFamily: 'Inter'),
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      errorBorder: InputBorder.none,
      focusedErrorBorder: InputBorder.none,
      isDense: true,
      contentPadding: EdgeInsets.zero,
    );
  }

  Widget _sectionLabel(String text) {
    return Text(
      text.toUpperCase(),
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: AppColors.textMuted,
        letterSpacing: 0.7,
        fontFamily: 'Inter',
      ),
    );
  }

  Widget _fieldCard({required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Column(children: children),
    );
  }

  Widget _fieldRow({
    required IconData icon,
    Color? iconColor,
    required String label,
    required Widget field,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Icon container
          Container(
            width: 36,
            height: 36,
            margin: const EdgeInsets.only(right: 14),
            decoration: BoxDecoration(
              color: (iconColor ?? AppColors.brand)
                  .withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Icon(
              icon,
              size: 18,
              color: iconColor ?? AppColors.brand,
            ),
          ),
          // Label + input
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                    letterSpacing: 0.3,
                    fontFamily: 'Inter',
                  ),
                ),
                const SizedBox(height: 4),
                field,
              ],
            ),
          ),
        ],
      ),
    );
  }
}