import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/services/property_service.dart';
import '../../../core/services/chat_service.dart';
import '../../../core/services/app_provider.dart';
import '../../../core/services/theme_controller.dart';
import '../../../models/user_model.dart';
import '../../../features/profile/screens/become_a_landlord_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _authService = AuthService();
  final _storageService = StorageService();
  final _picker = ImagePicker();
  bool _uploadingAvatar = false;

  Future<void> _pickAvatar() async {
    final uid = context.read<AppProvider>().currentUser?.uid;
    if (uid == null || _uploadingAvatar) return;

    final picked = await _picker.pickImage(
        source: ImageSource.gallery, imageQuality: 75, maxWidth: 800);
    if (picked == null) return;

    setState(() => _uploadingAvatar = true);

    try {
      final url = await _storageService.uploadProfileImage(
        uid: uid,
        image: File(picked.path),
      );

      await _authService.updateUserProfile(uid, {'photoUrl': url});

      if (!mounted) return;
      await context.read<AppProvider>().loadUser(uid);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Profile photo updated'),
            backgroundColor: AppColors.brand),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Upload failed: ${e.toString()}')),
      );
    } finally {
      if (mounted) setState(() => _uploadingAvatar = false);
    }
  }

  Future<void> _signOut() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg)),
        title: const Text('Sign out?', style: AppText.h3),
        content: const Text(
            'You will be signed out of your account.',
            style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
                fontFamily: 'Inter')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel',
                  style: TextStyle(color: AppColors.textMuted))),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Sign out',
                  style: TextStyle(color: AppColors.danger))),
        ],
      ),
    );
    if (confirm == true && mounted) {
      await context.read<AppProvider>().signOut();
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(
          context, AppRoutes.login, (_) => false);
    }
  }

  String _initials(String name) {
    final parts = name.trim().split(' ');

    if (parts.length >= 2) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }

    if (name.trim().isEmpty) return '?';

    if (name.length == 1) return name.toUpperCase();

    return name.substring(0, 2).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final user = provider.currentUser;
    final isLandlord = user?.role == UserRole.landlord;
    final uid = user?.uid;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: CustomScrollView(
        slivers: [
          // ── Header ────────────────────────────────────────
          SliverToBoxAdapter(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF1B7A4D), Color(0xFF0F5235)],
                ),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(28),
                  bottomRight: Radius.circular(28),
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  child: Column(
                    children: [
                      // ── Nav row ─────────────────────────
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(
                                Icons.arrow_back_ios_new_rounded,
                                size: 18,
                                color: Colors.white),
                            onPressed: () => Navigator.pop(context),
                          ),
                          const Expanded(
                            child: Text('Profile',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                    fontFamily: 'Inter')),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pushNamed(
                                context, AppRoutes.editProfile),
                            child: const Text('Edit',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      // ── Avatar ──────────────────────────
                      GestureDetector(
                        onTap: _pickAvatar,
                        child: Stack(
                          children: [
                            Container(
                              width: 76,
                              height: 76,
                              decoration: BoxDecoration(
                                color:
                                Colors.white.withValues(alpha: 0.2),
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: Colors.white
                                        .withValues(alpha: 0.5),
                                    width: 2.5),
                              ),
                              child: user?.photoUrl != null
                                  ? ClipOval(
                                child: Image.network(
                                  user!.photoUrl!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) =>
                                  const Icon(Icons.person,
                                      size: 36,
                                      color: Colors.white),
                                ),
                              )
                                  : Center(
                                child: Text(
                                  user != null
                                      ? _initials(user.fullName)
                                      : '??',
                                  style: const TextStyle(
                                      fontSize: 26,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                      fontFamily: 'Inter'),
                                ),
                              ),
                            ),
                            if (_uploadingAvatar)
                              Positioned.fill(
                                child: Container(
                                  decoration: const BoxDecoration(
                                    color: Colors.black38,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Center(
                                    child: SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white),
                                    ),
                                  ),
                                ),
                              ),
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: AppColors.accent,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: Colors.white, width: 2),
                                ),
                                child: const Icon(
                                    Icons.camera_alt_outlined,
                                    size: 12,
                                    color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      // ── Name ────────────────────────────
                      Text(
                        user?.fullName ?? 'Loading...',
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            fontFamily: 'Inter'),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        user?.phone ?? '',
                        style: TextStyle(
                            fontSize: 12,
                            color: Colors.white.withValues(alpha: 0.75),
                            fontFamily: 'Inter'),
                      ),
                      const SizedBox(height: 10),
                      // ── Role / verified badges ───────────
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _headerBadge(
                            isLandlord
                                ? Icons.house_outlined
                                : Icons.person_search_outlined,
                            isLandlord ? 'Landlord' : 'Tenant',
                          ),
                          if (user?.isVerified == true) ...[
                            const SizedBox(width: 8),
                            _headerBadge(
                                Icons.verified_rounded, 'Verified'),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // ── Stats card ────────────────────────────────────
          // Only show stats if user is signed in (uid is not null/empty)
          if (uid != null && uid.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding:
                const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    border:
                    Border.all(color: AppColors.border, width: 0.5),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: isLandlord
                      ? _LandlordStatsRow(uid: uid)
                      : _TenantStatsRow(uid: uid),
                ),
              ),
            ),

          const SliverToBoxAdapter(child: SizedBox(height: 20)),

          // ── Account section ───────────────────────────────
          SliverToBoxAdapter(
            child: _sectionBlock(
              label: 'Account',
              items: [
                _MenuItem(
                  icon: Icons.person_outline_rounded,
                  iconColor: AppColors.brand,
                  label: 'Edit profile',
                  onTap: () =>
                      Navigator.pushNamed(context, AppRoutes.editProfile),
                ),
                _MenuItem(
                  icon: Icons.phone_outlined,
                  iconColor: AppColors.brand,
                  label: user?.phone ?? 'Phone number',
                  subtitle: 'Tap to update',
                  onTap: () =>
                      Navigator.pushNamed(context, AppRoutes.editProfile),
                ),
                _MenuItem(
                  icon: Icons.email_outlined,
                  iconColor: AppColors.brand,
                  label: user?.email ?? 'Email address',
                  subtitle: 'Tap to update',
                  onTap: () =>
                      Navigator.pushNamed(context, AppRoutes.editProfile),
                ),
              ],
            ),
          ),

          // ── Landlord switch ───────────────────────────────
          if (!isLandlord)
            SliverToBoxAdapter(
              child: _sectionBlock(
                label: 'Become a landlord',
                items: [
                  _MenuItem(
                    icon: Icons.house_outlined,
                    iconColor: AppColors.accent,
                    label: 'List your property',
                    subtitle: 'Switch to a landlord account to add listings',
                    onTap: () => showBecomeLandlordSheet(context), // <-- CHANGED
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.accentLight,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: const Text('Upgrade',
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.accent,
                              fontFamily: 'Inter')),
                    ),
                  ),
                ],
              ),
            ),

          // ── Preferences ───────────────────────────────────
          SliverToBoxAdapter(
            child: _sectionBlock(
              label: 'Preferences',
              items: [
                _MenuItem(
                  icon: Icons.notifications_outlined,
                  iconColor: AppColors.textSecondary,
                  label: 'Notifications',
                  onTap: () =>
                      Navigator.pushNamed(context, AppRoutes.notifications),
                ),
                _MenuItem(
                  icon: Icons.location_on_outlined,
                  iconColor: AppColors.textSecondary,
                  label: 'Location settings',
                  subtitle: context.watch<AppProvider>().currentCounty,
                  onTap: () => Navigator.pushNamed(
                      context, AppRoutes.locationSettings),
                ),
                _MenuItem(
                  icon: Icons.dark_mode_outlined,
                  iconColor: AppColors.textSecondary,
                  label: 'Appearance',
                  subtitle: context.watch<ThemeController>().label,
                  onTap: () =>
                      Navigator.pushNamed(context, AppRoutes.appearance),
                ),
              ],
            ),
          ),

          // ── Support ───────────────────────────────────────
          SliverToBoxAdapter(
            child: _sectionBlock(
              label: 'Support',
              items: [
                _MenuItem(
                  icon: Icons.help_outline_rounded,
                  iconColor: AppColors.textSecondary,
                  label: 'Help centre',
                  onTap: () => Navigator.pushNamed(context, AppRoutes.helpCentre),
                ),
                _MenuItem(
                  icon: Icons.chat_bubble_outline_rounded,
                  iconColor: AppColors.textSecondary,
                  label: 'Contact us',
                  onTap: () => Navigator.pushNamed(context, AppRoutes.contactUs),
                ),
                _MenuItem(
                  icon: Icons.flag_outlined,
                  iconColor: AppColors.textSecondary,
                  label: 'Report a fake listing',
                  subtitle: 'Open a property, then tap the flag icon',
                  onTap: () {}, // no-op; the real action lives on PropertyDetailScreen
                  showChevron: false,
                ),
                _MenuItem(
                  icon: Icons.star_outline_rounded,
                  iconColor: AppColors.accent,
                  label: 'Rate ReadyRentals',
                  onTap: () => Navigator.pushNamed(context, AppRoutes.rateReadyRentals),
                ),
              ],
            ),
          ),

          // ── Legal ─────────────────────────────────────────
          SliverToBoxAdapter(
            child: _sectionBlock(
              label: 'Legal',
              items: [
                _MenuItem(
                  icon: Icons.description_outlined,
                  iconColor: AppColors.textSecondary,
                  label: 'Terms of service',
                  onTap: () {},
                ),
                _MenuItem(
                  icon: Icons.privacy_tip_outlined,
                  iconColor: AppColors.textSecondary,
                  label: 'Privacy policy',
                  onTap: () {},
                ),
              ],
            ),
          ),

          // ── Danger zone ───────────────────────────────────
          SliverToBoxAdapter(
            child: _sectionBlock(
              label: 'Account actions',
              items: [
                _MenuItem(
                  icon: Icons.logout_rounded,
                  iconColor: AppColors.danger,
                  label: 'Sign out',
                  labelColor: AppColors.danger,
                  onTap: _signOut,
                  showChevron: false,
                ),
                _MenuItem(
                  icon: Icons.delete_outline_rounded,
                  iconColor: AppColors.danger,
                  label: 'Delete account',
                  labelColor: AppColors.danger,
                  subtitle: 'This action cannot be undone',
                  onTap: () => _confirmDelete(context),
                  showChevron: false,
                ),
              ],
            ),
          ),

          // ── Version footer ────────────────────────────────
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 40),
              child: Center(
                child: Text(
                  'ReadyRentals v1.0.0 · Made for Kenya 🇰🇪',
                  style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textMuted,
                      fontFamily: 'Inter'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ──────────────────────────────────────────────────────────
  // HEADER BADGE
  // ──────────────────────────────────────────────────────────

  Widget _headerBadge(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: Colors.white),
          const SizedBox(width: 5),
          Text(label,
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                  fontFamily: 'Inter')),
        ],
      ),
    );
  }

  // ──────────────────────────────────────────────────────────
  // SECTION BLOCK
  // ──────────────────────────────────────────────────────────

  Widget _sectionBlock({
    required String label,
    required List<_MenuItem> items,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              label.toUpperCase(),
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                  letterSpacing: 0.6,
                  fontFamily: 'Inter'),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.border, width: 0.5),
            ),
            child: Column(
              children: items.asMap().entries.map((entry) {
                final i = entry.key;
                final item = entry.value;
                return Column(
                  children: [
                    _menuRow(item),
                    if (i < items.length - 1)
                      const Divider(
                          height: 0, indent: 54, color: AppColors.border),
                  ],
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  // ──────────────────────────────────────────────────────────
  // MENU ROW
  // ──────────────────────────────────────────────────────────

  Widget _menuRow(_MenuItem item) {
    return GestureDetector(
      onTap: item.onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: item.iconColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Icon(item.icon, size: 18, color: item.iconColor),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.label,
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: item.labelColor ?? AppColors.textPrimary,
                          fontFamily: 'Inter')),
                  if (item.subtitle != null)
                    Text(item.subtitle!,
                        style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                            fontFamily: 'Inter')),
                ],
              ),
            ),
            if (item.trailing != null) item.trailing!,
            if (item.trailing == null && item.showChevron)
              const Icon(Icons.arrow_forward_ios_rounded,
                  size: 14, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }

  // ──────────────────────────────────────────────────────────
  // CONFIRM DELETE
  // ──────────────────────────────────────────────────────────

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg)),
        title: const Text('Delete account?',
            style: TextStyle(color: AppColors.danger)),
        content: const Text(
            'All your data will be permanently deleted. This cannot be undone.',
            style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
                fontFamily: 'Inter')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel',
                  style: TextStyle(color: AppColors.textMuted))),
          ElevatedButton(
            style:
            ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () async {
              Navigator.pop(context);

              try {
                await _authService.deleteAccount();

                if (!mounted) return;

                context.read<AppProvider>().clearUser();

                Navigator.pushNamedAndRemoveUntil(
                  context,
                  AppRoutes.login,
                      (_) => false,
                );
              } catch (e) {
                if (!mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(e.toString())),
                );
              }
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════
// SHARED STAT HELPERS
// ══════════════════════════════════════════════════════════

Widget _statItem(String label, String value, IconData icon) {
  return Expanded(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 20, color: AppColors.brand),
          const SizedBox(height: 5),
          Text(
            value,
            style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
                fontFamily: 'Inter'),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
                fontSize: 11,
                color: AppColors.textMuted,
                fontFamily: 'Inter'),
          ),
        ],
      ),
    ),
  );
}

Widget _statDivider() =>
    Container(width: 0.5, height: 40, color: AppColors.border);

// ══════════════════════════════════════════════════════════
// LANDLORD STATS ROW  — live Firestore streams
// ══════════════════════════════════════════════════════════

class _LandlordStatsRow extends StatelessWidget {
  final String uid;
  const _LandlordStatsRow({required this.uid});

  @override
  Widget build(BuildContext context) {
    final propertyService = PropertyService();

    return StreamBuilder<List>(
      stream: propertyService.landlordProperties(uid),
      builder: (context, propSnap) {
        return StreamBuilder<int>(
          stream: propertyService.landlordInquiriesStream(uid),
          builder: (context, inqSnap) {
            final props = propSnap.data ?? [];
            final listings = props.length;
            final totalViews =
            props.fold<int>(0, (s, p) => s + (p.viewCount as int));
            final inquiries = inqSnap.data ?? 0;
            final loading = propSnap.connectionState ==
                ConnectionState.waiting &&
                props.isEmpty;

            return Row(
              children: [
                _statItem(
                  'Listings',
                  loading ? '–' : listings.toString(),
                  Icons.home_outlined,
                ),
                _statDivider(),
                _statItem(
                  'Views',
                  loading ? '–' : totalViews.toString(),
                  Icons.visibility_outlined,
                ),
                _statDivider(),
                _statItem(
                  'Inquiries',
                  inqSnap.connectionState == ConnectionState.waiting
                      ? '–'
                      : inquiries.toString(),
                  Icons.message_outlined,
                ),
              ],
            );
          },
        );
      },
    );
  }
}

// ══════════════════════════════════════════════════════════
// TENANT STATS ROW  — live Firestore streams
// ══════════════════════════════════════════════════════════

class _TenantStatsRow extends StatelessWidget {
  final String uid;
  const _TenantStatsRow({required this.uid});

  @override
  Widget build(BuildContext context) {
    final propertyService = PropertyService();
    final chatService = ChatService();

    return StreamBuilder<List>(
      stream: propertyService.favoritesStream(uid),
      builder: (context, favSnap) {
        return StreamBuilder<List>(
          stream: chatService.userChats(uid),
          builder: (context, chatSnap) {
            final savedCount = favSnap.data?.length ?? 0;
            final chats = chatSnap.data ?? [];
            final chatCount = chats.length;
            final viewingCount = chats
                .where((c) => c.isViewingScheduled == true)
                .length;

            final loading = favSnap.connectionState ==
                ConnectionState.waiting &&
                favSnap.data == null;

            return Row(
              children: [
                _statItem(
                  'Saved',
                  loading ? '–' : savedCount.toString(),
                  Icons.favorite_outline_rounded,
                ),
                _statDivider(),
                _statItem(
                  'Viewings',
                  chatSnap.connectionState == ConnectionState.waiting
                      ? '–'
                      : viewingCount.toString(),
                  Icons.calendar_today_outlined,
                ),
                _statDivider(),
                _statItem(
                  'Chats',
                  chatSnap.connectionState == ConnectionState.waiting
                      ? '–'
                      : chatCount.toString(),
                  Icons.chat_bubble_outline_rounded,
                ),
              ],
            );
          },
        );
      },
    );
  }
}

// ══════════════════════════════════════════════════════════
// MENU ITEM MODEL
// ══════════════════════════════════════════════════════════

class _MenuItem {
  final IconData icon;
  final Color iconColor;
  final String label;
  final Color? labelColor;
  final String? subtitle;
  final VoidCallback onTap;
  final Widget? trailing;
  final bool showChevron;

  const _MenuItem({
    required this.icon,
    required this.iconColor,
    required this.label,
    this.labelColor,
    this.subtitle,
    required this.onTap,
    this.trailing,
    this.showChevron = true,
  });
}