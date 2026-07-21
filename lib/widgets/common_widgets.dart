import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import '../core/theme/app_theme.dart';
import '../models/property_model.dart';

Future<void> _shareProperty(PropertyModel property) async {
  final rent = NumberFormat('#,##0', 'en_KE').format(property.rent);
  final text = 'Check out this listing on ReadyRentals 🏠\n\n'
      '${property.title}\n'
      'KSh $rent/mo · ${property.fullLocation}\n\n'
      'Find your home. Skip the walk.';
  await SharePlus.instance.share(ShareParams(text: text));
}

Future<void> _launchWhatsapp(BuildContext context, PropertyModel property) async {
  final phone = property.landlordPhone?.replaceAll('+', '');
  if (phone == null || phone.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Landlord phone number unavailable.')),
    );
    return;
  }
  final msg = Uri.encodeComponent(
      'Hello! I saw your listing for "${property.title}" on ReadyRentals. Is it still available?');
  final uri = Uri.parse('https://wa.me/$phone?text=$msg');
  if (await canLaunchUrl(uri)) {
    await launchUrl(uri);
  } else if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('WhatsApp is not installed.')),
    );
  }
}

Future<void> _callLandlord(BuildContext context, PropertyModel property) async {
  final phone = property.landlordPhone;
  if (phone == null || phone.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Landlord phone number unavailable.')),
    );
    return;
  }
  final uri = Uri.parse('tel:$phone');
  if (await canLaunchUrl(uri)) {
    await launchUrl(uri);
  } else if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Unable to make phone call.')),
    );
  }
}

// ── Verified badge ─────────────────────────────────────────
class VerifiedBadge extends StatelessWidget {
  final bool compact;
  const VerifiedBadge({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 2 : 4,
      ),
      decoration: BoxDecoration(
        color: AppColors.successLight,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: const Color(0xFF9FE1CB), width: 0.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.verified_rounded,
              size: 12, color: AppColors.success),
          const SizedBox(width: 3),
          Text(
            'Verified',
            style: TextStyle(
              fontSize: compact ? 10 : 11,
              fontWeight: FontWeight.w600,
              color: AppColors.success,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Type badge ─────────────────────────────────────────────
class TypeBadge extends StatelessWidget {
  final String label;
  const TypeBadge({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.infoLight,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: AppColors.info,
        ),
      ),
    );
  }
}

// ── Boosted badge ──────────────────────────────────────────
class BoostedBadge extends StatelessWidget {
  const BoostedBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.accentLight,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.bolt_rounded, size: 12, color: AppColors.accent),
          SizedBox(width: 3),
          Text(
            'Featured',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.accent,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Amenity chip ───────────────────────────────────────────
class AmenityChip extends StatelessWidget {
  final String label;
  final IconData icon;
  const AmenityChip({super.key, required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.brand),
          const SizedBox(width: 4),
          Text(label,
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

// ── Property card ──────────────────────────────────────────
class PropertyCard extends StatelessWidget {
  final PropertyModel property;
  final VoidCallback onTap;
  final VoidCallback? onChatTap;
  final Stream<bool>? isFavoriteStream;      // NEW: live favorite stream
  final VoidCallback? onFavoriteToggle;      // NEW: renamed from onFavoriteTap
  final double? distanceKm;

  const PropertyCard({
    super.key,
    required this.property,
    required this.onTap,
    this.onChatTap,
    this.isFavoriteStream,                   // NEW
    this.onFavoriteToggle,                   // NEW (replaces onFavoriteTap)
    this.distanceKm,
  });

  String _formatRent(double rent) {
    final f = NumberFormat('#,##0', 'en_KE');
    return 'KSh ${f.format(rent)}';
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.border, width: 0.5),
          boxShadow: [
            BoxShadow(
              color: AppColors.brand.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Image ──────────────────────────────────────
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppRadius.lg)),
              child: Stack(
                children: [
                  SizedBox(
                    height: 180,
                    width: double.infinity,
                    child: property.imageUrls.isNotEmpty
                        ? Stack(
                      fit: StackFit.expand,
                      children: [
                        CachedNetworkImage(
                          imageUrl: property.imageUrls.first,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => _imagePlaceholder(),
                          errorWidget: (_, __, ___) => _imagePlaceholder(),
                        ),

                        // Dark gradient improves badge visibility
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.center,
                                colors: [
                                  Colors.black.withOpacity(.30),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),

                        // Video badge
                        if (property.videoUrl != null &&
                            property.videoUrl!.isNotEmpty)
                          Positioned(
                            left: 12,
                            bottom: 12,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.red,
                                borderRadius:
                                BorderRadius.circular(AppRadius.pill),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.play_arrow,
                                    color: Colors.white,
                                    size: 14,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'VIDEO',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    )
                        : _imagePlaceholder(),
                  ),
                  // Badges row
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Row(
                      children: [
                        if (property.isVerified) const VerifiedBadge(),
                        if (property.isBoosted) ...[
                          const SizedBox(width: 6),
                          const BoostedBadge(),
                        ],
                      ],
                    ),
                  ),
                  // Favourite + share — NOW WITH LIVE STREAM
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Row(
                      children: [
                        // NEW: StreamBuilder for live favorite status
                        if (isFavoriteStream != null)
                          StreamBuilder<bool>(
                            stream: isFavoriteStream,
                            initialData: false,
                            builder: (context, snap) {
                              final isFav = snap.data ?? false;
                              return _iconBtn(
                                icon: isFav
                                    ? Icons.favorite_rounded
                                    : Icons.favorite_outline_rounded,
                                color: isFav
                                    ? AppColors.danger
                                    : AppColors.textSecondary,
                                onTap: onFavoriteToggle,
                              );
                            },
                          )
                        else
                          _iconBtn(
                            icon: Icons.favorite_outline_rounded,
                            color: AppColors.textSecondary,
                            onTap: onFavoriteToggle,
                          ),
                        const SizedBox(width: 6),
                        _iconBtn(
                          icon: Icons.share_outlined,
                          color: AppColors.textSecondary,
                          onTap: () => _shareProperty(property),
                        ),
                      ],
                    ),
                  ),
                  // Photo count
                  if (property.imageUrls.isNotEmpty)
                    Positioned(
                      bottom: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius:
                          BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.photo_library_outlined,
                              color: Colors.white,
                              size: 12,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${property.imageUrls.length}'
                                  '${property.videoUrl != null && property.videoUrl!.isNotEmpty ? " + 1 video" : ""}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // ── Body ───────────────────────────────────────
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          '${_formatRent(property.rent)}/mo',
                          style: AppText.price,
                        ),
                      ),
                      TypeBadge(label: property.propertyTypeLabel),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    property.title,
                    style: AppText.bodyMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined,
                          size: 13, color: AppColors.brand),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          distanceKm != null
                              ? '${property.locationLabel} · '
                              '${distanceKm!.toStringAsFixed(1)} km'
                              : property.locationLabel,
                          style: AppText.caption,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundImage: property.landlordPhotoUrl != null &&
                            property.landlordPhotoUrl!.isNotEmpty
                            ? CachedNetworkImageProvider(
                          property.landlordPhotoUrl!,
                        )
                            : null,
                        child: property.landlordPhotoUrl == null ||
                            property.landlordPhotoUrl!.isEmpty
                            ? const Icon(Icons.person, size: 16)
                            : null,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          property.landlordName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (property.amenities.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: property.amenities
                          .take(4)
                          .map((a) => _amenityPill(a))
                          .toList(),
                    ),
                  ],
                  const SizedBox(height: 10),
                  // CTA row
                  Row(
                    children: [
                      Expanded(
                        child: _actionBtn(
                          label: 'WhatsApp',
                          icon: Icons.chat_bubble_outline_rounded,
                          bg: const Color(0x2025D366),
                          fg: const Color(0xFF128C7E),
                          onTap: () => _launchWhatsapp(context, property),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _actionBtn(
                          label: 'Chat',
                          icon: Icons.message_outlined,
                          bg: AppColors.brandLight,
                          fg: AppColors.brand,
                          onTap: onChatTap ?? onTap,
                        ),
                      ),
                      const SizedBox(width: 6),
                      _iconBtn(
                        icon: Icons.phone_outlined,
                        color: AppColors.textSecondary,
                        onTap: () => _callLandlord(context, property),
                        size: 40,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      height: 180,
      color: AppColors.brandLight,
      child: const Center(
        child: Icon(Icons.home_outlined, size: 60, color: AppColors.brand),
      ),
    );
  }

  Widget _iconBtn({
    required IconData icon,
    required Color color,
    required VoidCallback? onTap,
    double size = 32,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.9),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: size * 0.45, color: color),
      ),
    );
  }

  Widget _actionBtn({
    required String label,
    required IconData icon,
    required Color bg,
    required Color fg,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 4),
            Text(label,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: fg)),
          ],
        ),
      ),
    );
  }

  Widget _amenityPill(String label) {
    const icons = <String, IconData>{
      'Running water': Icons.water_drop_outlined,
      'Electricity (tokens)': Icons.bolt_outlined,
      'WiFi': Icons.wifi_outlined,
      'Parking': Icons.local_parking_outlined,
      '24hr security': Icons.security_outlined,
      'CCTV': Icons.videocam_outlined,
      'Balcony': Icons.balcony_outlined,
      'Furnished': Icons.chair_outlined,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icons[label] ?? Icons.check_circle_outline,
              size: 11, color: AppColors.brand),
          const SizedBox(width: 3),
          Text(label,
              style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

// ── Shimmer loading card ───────────────────────────────────
class PropertyCardShimmer extends StatelessWidget {
  const PropertyCardShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Column(
        children: [
          Container(
            height: 180,
            decoration: const BoxDecoration(
              color: AppColors.surfaceAlt,
              borderRadius: BorderRadius.vertical(
                  top: Radius.circular(AppRadius.lg)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _shimmerBox(120, 20),
                const SizedBox(height: 8),
                _shimmerBox(200, 14),
                const SizedBox(height: 8),
                _shimmerBox(150, 12),
                const SizedBox(height: 12),
                _shimmerBox(double.infinity, 38),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _shimmerBox(double w, double h) {
    return Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }
}

// ── Section header ─────────────────────────────────────────
class SectionHeader extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;

  const SectionHeader(
      {super.key, required this.title, this.action, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
      child: Row(
        children: [
          Expanded(
            child: Text(title,
                style: AppText.h4.copyWith(color: AppColors.textPrimary)),
          ),
          if (action != null)
            GestureDetector(
              onTap: onAction,
              child: Text(action!,
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.brand)),
            ),
        ],
      ),
    );
  }
}

// ── Custom app bar ─────────────────────────────────────────
class RRAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget>? actions;
  final bool showBack;
  final Color? backgroundColor;

  const RRAppBar({
    super.key,
    required this.title,
    this.actions,
    this.showBack = true,
    this.backgroundColor,
  });

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: backgroundColor ?? AppColors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: showBack
          ? IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
        onPressed: () => Navigator.pop(context),
      )
          : null,
      automaticallyImplyLeading: showBack,
      title: Text(title, style: AppText.h4),
      actions: actions,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(0.5),
        child: Container(height: 0.5, color: AppColors.border),
      ),
    );
  }
}

// ── Empty state ────────────────────────────────────────────
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.brandLight,
                borderRadius: BorderRadius.circular(AppRadius.xl),
              ),
              child: Icon(icon, size: 36, color: AppColors.brand),
            ),
            const SizedBox(height: 20),
            Text(title, style: AppText.h3, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(message,
                style: AppText.body.copyWith(color: AppColors.textMuted),
                textAlign: TextAlign.center),
            if (actionLabel != null) ...[
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}