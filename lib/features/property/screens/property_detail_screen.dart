import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/property_service.dart';
import '../../../core/services/review_service.dart';
import '../../../core/services/user_service.dart';
import '../../../core/services/app_provider.dart';
import '../../../models/property_model.dart';
import '../../../models/review_model.dart';
import '../../../models/user_model.dart';
import '../../../widgets/common_widgets.dart';
import '../../../widgets/property_media_gallery.dart';
import '../../../widgets/write_review_dialog.dart';
import '../../../widgets/landlord_rating_badge.dart';
import '../../../features/landlord/screens/landlord_profile_screen.dart';

class PropertyDetailScreen extends StatefulWidget {
  const PropertyDetailScreen({super.key});

  @override
  State<PropertyDetailScreen> createState() => _PropertyDetailScreenState();
}

class _PropertyDetailScreenState extends State<PropertyDetailScreen> {
  final _propertyService = PropertyService();
  final _reviewService = ReviewService();
  final _userService = UserService();

  bool _isFav = false;
  late PropertyModel _property;
  bool _viewCounted = false;
  bool _showAllReviews = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _property = ModalRoute.of(context)!.settings.arguments as PropertyModel;
    final uid = context.read<AppProvider>().currentUser?.uid;

    if (!_viewCounted) {
      _viewCounted = true;
      _propertyService.getProperty(_property.id, viewerUid: uid);

      _propertyService.propertyStream(_property.id).listen((updated) {
        if (mounted && updated != null) {
          setState(() => _property = updated);
        }
      });
    }

    if (uid != null) {
      _propertyService.isFavorite(uid, _property.id).listen((v) {
        if (mounted) setState(() => _isFav = v);
      });
    }
  }

  String _fmt(double v) => 'KSh ${NumberFormat('#,##0', 'en_KE').format(v)}';

  Future<void> _callLandlord() async {
    final phone = _property.landlordPhone;
    if (phone == null) return;
    final uri = Uri.parse('tel:$phone');
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  Future<void> _whatsapp() async {
    final phone = _property.landlordPhone?.replaceAll('+', '');
    if (phone == null) return;
    final msg = Uri.encodeComponent(
        'Hello! I saw your listing for "${_property.title}" on ReadyRentals. Is it still available?');
    final uri = Uri.parse('https://wa.me/$phone?text=$msg');
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  IconData _amenityIcon(String a) {
    const map = {
      'Running water': Icons.water_drop_outlined,
      'Electricity (tokens)': Icons.bolt_outlined,
      'WiFi': Icons.wifi_outlined,
      'Parking': Icons.local_parking_outlined,
      '24hr security': Icons.security_outlined,
      'CCTV': Icons.videocam_outlined,
      'Balcony': Icons.balcony_outlined,
      'Furnished': Icons.chair_outlined,
      'Generator': Icons.electrical_services_outlined,
      'Borehole water': Icons.water_outlined,
    };
    return map[a] ?? Icons.check_circle_outline;
  }

  void _openReviewDialog({
    required String propertyId,
    required String landlordId,
    required String reviewerName,
    ReviewModel? existingReview,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => WriteReviewDialog(
        propertyId: propertyId,
        landlordId: landlordId,
        reviewerName: reviewerName,
        existingReview: existingReview,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = context.read<AppProvider>().currentUser?.uid;
    final currentUser = context.read<AppProvider>().currentUser;
    final isLandlord = uid != null && uid == _property.landlordId;

    return Scaffold(
      backgroundColor: AppColors.bg,
      extendBodyBehindAppBar: true,
      appBar: _buildAppBar(uid),
      body: CustomScrollView(
        slivers: [
          // ─── MEDIA GALLERY ───
          SliverToBoxAdapter(
            child: _buildMediaGallery(),
          ),

          // ─── PRICE & TITLE ───
          SliverToBoxAdapter(
            child: _buildHeader(),
          ),

          // ─── QUICK STATS ───
          SliverToBoxAdapter(
            child: _buildQuickStats(),
          ),

          // ─── ABOUT ───
          SliverToBoxAdapter(
            child: _buildSection(
              title: 'About this property',
              child: Text(
                _property.description,
                style: AppText.body.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.6,
                ),
              ),
            ),
          ),

          // ─── REVIEWS SECTION ───
          SliverToBoxAdapter(
            child: _buildReviewsSection(uid, isLandlord, currentUser),
          ),

          // ─── AMENITIES ───
          if (_property.amenities.isNotEmpty)
            SliverToBoxAdapter(
              child: _buildAmenities(),
            ),

          // ─── MAP ───
          SliverToBoxAdapter(
            child: _buildMapCard(),
          ),

          // ─── LANDLORD ───
          SliverToBoxAdapter(
            child: _buildLandlordCard(),
          ),

          // Bottom spacing for action bar
          const SliverToBoxAdapter(
            child: SizedBox(height: 100),
          ),
        ],
      ),

      // ─── BOTTOM ACTION BAR ───
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // APP BAR
  // ═══════════════════════════════════════════════════════════

  PreferredSizeWidget _buildAppBar(String? uid) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      leading: _circleButton(
        icon: Icons.arrow_back_ios_new_rounded,
        onTap: () => Navigator.pop(context),
      ),
      actions: [
        _circleButton(
          icon: _isFav ? Icons.favorite_rounded : Icons.favorite_outline_rounded,
          color: _isFav ? AppColors.danger : AppColors.textSecondary,
          onTap: () => _toggleFavorite(uid),
        ),
        _circleButton(
          icon: Icons.share_outlined,
          onTap: () {}, // TODO: Share
        ),
        _circleButton(
          icon: Icons.flag_outlined,
          color: AppColors.danger,
          onTap: () => Navigator.pushNamed(
            context,
            AppRoutes.reportAFakeListing,
            arguments: _property,
          ),
        ),
      ],
    );
  }

  Widget _circleButton({
    required IconData icon,
    required VoidCallback onTap,
    Color? color,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.all(8),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 12,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, size: 18, color: color ?? AppColors.textPrimary),
      ),
    );
  }

  Future<void> _toggleFavorite(String? uid) async {
    if (uid == null) return;
    final wasFav = _isFav;
    setState(() => _isFav = !wasFav);
    try {
      if (wasFav) {
        await _propertyService.removeFavorite(uid, _property.id);
      } else {
        await _propertyService.addFavorite(uid, _property.id);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isFav = wasFav);
        _showSnackBar('Failed: ${e.toString()}', isError: true);
      }
    }
  }

  // ═══════════════════════════════════════════════════════════
  // MEDIA GALLERY
  // ═══════════════════════════════════════════════════════════

  Widget _buildMediaGallery() {
    return Stack(
      children: [
        PropertyMediaGallery(property: _property),
        Positioned(
          right: 16,
          bottom: 16,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.6),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.photo_library_outlined,
                    color: Colors.white, size: 14),
                const SizedBox(width: 6),
                Text(
                  '${_property.imageUrls.length + (_property.videoUrl != null ? 1 : 0)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════
  // HEADER (Price, Title, Rating, Location)
  // ═══════════════════════════════════════════════════════════

  Widget _buildHeader() {
    return Container(
      color: AppColors.white,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Price row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_fmt(_property.rent)}/mo',
                      style: AppText.price.copyWith(fontSize: 22),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Deposit: ${_fmt(_property.deposit)}',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textMuted,
                        fontFamily: 'Inter',
                      ),
                    ),
                  ],
                ),
              ),
              if (_property.isVerified) const VerifiedBadge(),
              // Under Review badge
              if (_property.listingStatus == 'under_review')
                Container(
                  margin: const EdgeInsets.only(left: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(Icons.warning_amber_rounded,
                          color: Colors.amber, size: 12),
                      SizedBox(width: 4),
                      Text(
                        'Under Review',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.amber,
                          fontFamily: 'Inter',
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),

          const SizedBox(height: 14),

          // Title
          Text(
            _property.title,
            style: AppText.h3.copyWith(fontSize: 20, height: 1.3),
          ),

          const SizedBox(height: 10),

          // Rating & Location row
          Row(
            children: [
              // Rating pill
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.amber.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.star_rounded,
                        color: Colors.amber, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      _property.averageRating.toStringAsFixed(1),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '(${_property.reviewCount})',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                        fontFamily: 'Inter',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Location
              Expanded(
                child: Row(
                  children: [
                    Icon(Icons.location_on_outlined,
                        size: 16, color: AppColors.brand),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        _property.fullLocation,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textMuted,
                          fontFamily: 'Inter',
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // ── Under Review warning banner ──
          if (_property.listingStatus == 'under_review') ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.amber.withOpacity(0.10),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.amber.withOpacity(0.30)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Icon(Icons.warning_amber_rounded,
                      color: Colors.amber, size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'This listing is under review by our team. '
                          'Please verify details independently before making any payments.',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFB45309),
                        fontFamily: 'Inter',
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Available from
          if (_property.availableFrom != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.brandLight,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.calendar_today_outlined,
                      size: 14, color: AppColors.brand),
                  const SizedBox(width: 6),
                  Text(
                    'Available from ${DateFormat('d MMM yyyy').format(_property.availableFrom!)}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.brand,
                      fontFamily: 'Inter',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // QUICK STATS
  // ═══════════════════════════════════════════════════════════

  Widget _buildQuickStats() {
    return Container(
      color: AppColors.white,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Row(
        children: [
          _statCard(
            icon: Icons.bed_outlined,
            label: _property.propertyTypeLabel,
            color: AppColors.brand,
          ),
          _statCard(
            icon: Icons.visibility_outlined,
            label: '${_property.viewCount} views',
            color: AppColors.info,
          ),
          _statCard(
            icon: Icons.circle,
            label: _property.isVacant ? 'Vacant' : 'Occupied',
            color: _property.isVacant ? AppColors.success : AppColors.danger,
          ),
        ],
      ),
    );
  }

  Widget _statCard({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.12)),
        ),
        child: Column(
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
                fontFamily: 'Inter',
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // SECTION WRAPPER
  // ═══════════════════════════════════════════════════════════

  Widget _buildSection({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8),
      color: AppColors.white,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppText.h4),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // REVIEWS SECTION — OPTIMIZED
  // ═══════════════════════════════════════════════════════════

  Widget _buildReviewsSection(String? uid, bool isLandlord, UserModel? currentUser) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8),
      color: AppColors.white,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with rating summary
          Row(
            children: [
              Text('Reviews', style: AppText.h4),
              const Spacer(),
              // Rating breakdown
              if (_property.reviewCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.star_rounded,
                          color: Colors.amber, size: 14),
                      const SizedBox(width: 4),
                      Text(
                        '${_property.averageRating.toStringAsFixed(1)} · ${_property.reviewCount} reviews',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.amber,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),

          const SizedBox(height: 16),

          // Write/Edit Review Button
          if (uid != null && !isLandlord)
            StreamBuilder<ReviewModel?>(
              stream: _reviewService.myReview(_property.id),
              builder: (context, snapshot) {
                final myReview = snapshot.data;
                final hasReviewed = myReview != null;

                return Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 16),
                  child: OutlinedButton.icon(
                    icon: Icon(
                      hasReviewed ? Icons.edit_outlined : Icons.rate_review_outlined,
                      size: 18,
                    ),
                    label: Text(hasReviewed ? 'Edit Your Review' : 'Write a Review'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.brand,
                      side: BorderSide(color: AppColors.brand.withOpacity(0.3)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => _openReviewDialog(
                      propertyId: _property.id,
                      landlordId: _property.landlordId,
                      reviewerName: currentUser?.fullName ?? 'Anonymous',
                      existingReview: myReview,
                    ),
                  ),
                );
              },
            ),

          // Reviews List
          StreamBuilder<List<ReviewModel>>(
            stream: _reviewService.propertyReviews(_property.id, limit: _showAllReviews ? null : 3),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return _buildReviewsShimmer();
              }

              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return _buildEmptyReviews();
              }

              final reviews = snapshot.data!;

              return Column(
                children: [
                  ...reviews.map((review) => _buildReviewCard(review)),

                  // Show more/less button
                  if (_property.reviewCount > 3)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: TextButton(
                        onPressed: () => setState(() => _showAllReviews = !_showAllReviews),
                        child: Text(
                          _showAllReviews
                              ? 'Show less'
                              : 'See all ${_property.reviewCount} reviews',
                          style: TextStyle(
                            color: AppColors.brand,
                            fontWeight: FontWeight.w600,
                            fontFamily: 'Inter',
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildReviewCard(ReviewModel review) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Reviewer header
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.brandLight,
                child: Text(
                  review.reviewerName.substring(0, 1).toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.brand,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      review.reviewerName,
                      style: AppText.bodyMedium.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      DateFormat('d MMM yyyy').format(
                        review.createdAt ?? DateTime.now(),
                      ),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                        fontFamily: 'Inter',
                      ),
                    ),
                  ],
                ),
              ),
              // Rating pill
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.amber.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.star_rounded,
                        color: Colors.amber, size: 12),
                    const SizedBox(width: 2),
                    Text(
                      review.rating.toStringAsFixed(0),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.amber,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Star display
          Row(
            children: List.generate(
              5,
                  (i) => Icon(
                i < review.rating ? Icons.star_rounded : Icons.star_border_rounded,
                color: Colors.amber,
                size: 16,
              ),
            ),
          ),

          const SizedBox(height: 10),

          // Comment
          Text(
            review.comment,
            style: AppText.body.copyWith(
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewsShimmer() {
    return Column(
      children: List.generate(2, (_) => _shimmerCard()),
    );
  }

  Widget _shimmerCard() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(16),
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
                  color: Colors.grey.shade300,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 120,
                      height: 14,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: 80,
                      height: 12,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            height: 60,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyReviews() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          Icon(
            Icons.rate_review_outlined,
            size: 48,
            color: AppColors.textMuted.withOpacity(0.4),
          ),
          const SizedBox(height: 12),
          Text(
            'No reviews yet',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textMuted,
              fontFamily: 'Inter',
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Be the first to share your experience',
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textMuted.withOpacity(0.7),
              fontFamily: 'Inter',
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // AMENITIES
  // ═══════════════════════════════════════════════════════════

  Widget _buildAmenities() {
    return _buildSection(
      title: "What's included",
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: _property.amenities.map((a) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.brandLight,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppColors.brand.withOpacity(0.12),
                width: 0.5,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(_amenityIcon(a), size: 16, color: AppColors.brand),
                const SizedBox(width: 8),
                Text(
                  a,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                    fontFamily: 'Inter',
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // MAP CARD
  // ═══════════════════════════════════════════════════════════

  Widget _buildMapCard() {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: GestureDetector(
        onTap: () => Navigator.pushNamed(
          context,
          AppRoutes.mapView,
          arguments: _property,
        ),
        child: Container(
          height: 140,
          decoration: BoxDecoration(
            color: AppColors.brandLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border.withOpacity(0.3)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.brand.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.map_outlined,
                    size: 32, color: AppColors.brand),
              ),
              const SizedBox(height: 10),
              const Text(
                'Open in Map View',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.brand,
                  fontFamily: 'Inter',
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'See exact location & nearby listings',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted.withOpacity(0.8),
                  fontFamily: 'Inter',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // LANDLORD CARD — CLICKABLE
  // ═══════════════════════════════════════════════════════════

  Widget _buildLandlordCard() {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      color: AppColors.white,
      padding: const EdgeInsets.all(20),
      child: StreamBuilder<UserModel?>(
        stream: _userService.userStream(_property.landlordId),
        builder: (context, snapshot) {
          final landlord = snapshot.data;

          return GestureDetector(
            onTap: () {
              if (landlord != null) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => LandlordProfileScreen(landlord: landlord),
                  ),
                );
              }
            },
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.bg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border.withOpacity(0.3)),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Listed by', style: AppText.h4),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'View Profile',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.brand,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'Inter',
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(Icons.arrow_forward_ios,
                              size: 12, color: AppColors.brand),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: AppColors.brandLight,
                          shape: BoxShape.circle,
                          image: landlord?.photoUrl != null
                              ? DecorationImage(
                            image: NetworkImage(landlord!.photoUrl!),
                            fit: BoxFit.cover,
                          )
                              : null,
                          border: Border.all(
                            color: AppColors.brand.withOpacity(0.2),
                            width: 2,
                          ),
                        ),
                        child: landlord?.photoUrl == null
                            ? const Icon(Icons.person_rounded,
                            color: AppColors.brand, size: 28)
                            : null,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _property.landlordName,
                              style: AppText.bodyMedium.copyWith(
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'Landlord · ReadyRentals member',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textMuted,
                                fontFamily: 'Inter',
                              ),
                            ),
                            const SizedBox(height: 6),
                            if (landlord != null)
                              LandlordRatingBadge(
                                landlord: landlord,
                                compact: true,
                              )
                            else
                              Container(
                                width: 60,
                                height: 14,
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade300,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (_property.isVerified)
                        const VerifiedBadge(compact: true),
                    ],
                  ),

                  // Badges
                  if (landlord != null && (landlord.isTopRated || landlord.isSuperHost)) ...[
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (landlord.isTopRated)
                          _landlordBadge(
                            icon: Icons.emoji_events,
                            label: 'Top Rated Landlord',
                            color: Colors.amber,
                          ),
                        if (landlord.isSuperHost)
                          _landlordBadge(
                            icon: Icons.verified,
                            label: 'Super Host',
                            color: AppColors.brand,
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _landlordBadge({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
              fontFamily: 'Inter',
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // BOTTOM ACTION BAR
  // ═══════════════════════════════════════════════════════════

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: const Border(
          top: BorderSide(color: AppColors.border, width: 0.5),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 20,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: _actionButton(
                icon: Icons.chat_bubble_outline_rounded,
                label: 'WhatsApp',
                color: const Color(0xFF25D366),
                onTap: _whatsapp,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _actionButton(
                icon: Icons.message_outlined,
                label: 'Chat',
                color: AppColors.brand,
                onTap: () => Navigator.pushNamed(
                  context,
                  AppRoutes.chat,
                  arguments: _property,
                ),
              ),
            ),
            const SizedBox(width: 12),
            _iconButton(
              icon: Icons.phone_outlined,
              onTap: _callLandlord,
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 16),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        textStyle: const TextStyle(
          fontWeight: FontWeight.w600,
          fontFamily: 'Inter',
        ),
      ),
    );
  }

  Widget _iconButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: IconButton(
        icon: Icon(icon, color: AppColors.textSecondary, size: 22),
        onPressed: onTap,
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // UTILITIES
  // ═══════════════════════════════════════════════════════════

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }
}
