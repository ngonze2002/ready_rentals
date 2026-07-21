import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/property_service.dart';
import '../../../core/services/review_service.dart';
import '../../../core/services/user_service.dart';
import '../../../models/property_model.dart';
import '../../../models/review_model.dart';
import '../../../models/user_model.dart';
import '../../../widgets/common_widgets.dart';
import '../../../widgets/landlord_rating_badge.dart';
import '../../property/screens/property_detail_screen.dart'; // <-- FIXED PATH

class LandlordProfileScreen extends StatefulWidget {
  final UserModel landlord;

  const LandlordProfileScreen({
    super.key,
    required this.landlord,
  });

  @override
  State<LandlordProfileScreen> createState() => _LandlordProfileScreenState();
}

class _LandlordProfileScreenState extends State<LandlordProfileScreen>
    with SingleTickerProviderStateMixin {
  final _propertyService = PropertyService();
  final _reviewService = ReviewService();
  final _userService = UserService();

  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String _fmt(double v) => 'KSh ${NumberFormat('#,##0', 'en_KE').format(v)}';

  @override
  Widget build(BuildContext context) {
    final landlord = widget.landlord;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) {
          return [
            SliverAppBar(
              pinned: true,
              expandedHeight: 280,
              backgroundColor: AppColors.white,
              elevation: innerBoxIsScrolled ? 1 : 0,
              leading: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  margin: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 16,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  color: AppColors.white,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          color: AppColors.brandLight,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.brand.withOpacity(0.2),
                            width: 3,
                          ),
                          image: landlord.photoUrl != null
                              ? DecorationImage(
                            image: NetworkImage(landlord.photoUrl!),
                            fit: BoxFit.cover,
                          )
                              : null,
                        ),
                        child: landlord.photoUrl == null
                            ? const Icon(
                          Icons.person_rounded,
                          color: AppColors.brand,
                          size: 48,
                        )
                            : null,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        landlord.fullName,
                        style: AppText.h2,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Landlord · ReadyRentals member',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textMuted,
                          fontFamily: 'Inter',
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            color: Colors.amber,
                            size: 28,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            landlord.averageRating.toStringAsFixed(2),
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Inter',
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '(${landlord.reviewCount} reviews)',
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColors.textMuted,
                              fontFamily: 'Inter',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: [
                          if (landlord.isVerified)
                            _badge(
                              icon: Icons.verified,
                              label: 'Verified',
                              color: AppColors.brand,
                              bgColor: AppColors.brandLight,
                            ),
                          if (landlord.isTopRated)
                            _badge(
                              icon: Icons.emoji_events,
                              label: 'Top Rated',
                              color: Colors.amber,
                              bgColor: Colors.amber.withOpacity(0.1),
                            ),
                          if (landlord.isSuperHost)
                            _badge(
                              icon: Icons.verified_user,
                              label: 'Super Host',
                              color: AppColors.brand,
                              bgColor: AppColors.brandLight,
                            ),
                          _badge(
                            icon: Icons.calendar_today_outlined,
                            label: 'Since ${landlord.createdAt.year}',
                            color: AppColors.textSecondary,
                            bgColor: AppColors.surfaceAlt,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
              bottom: TabBar(
                controller: _tabController,
                labelColor: AppColors.brand,
                unselectedLabelColor: AppColors.textMuted,
                indicatorColor: AppColors.brand,
                indicatorWeight: 2,
                labelStyle: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontFamily: 'Inter',
                ),
                tabs: const [
                  Tab(text: 'Listings'),
                  Tab(text: 'Reviews'),
                ],
              ),
            ),
          ];
        },
        body: TabBarView(
          controller: _tabController,
          children: [
            _ListingsTab(
              landlordId: landlord.uid,
              propertyService: _propertyService,
              onPropertyTap: (property) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PropertyDetailScreen(), // <-- REMOVED const
                    settings: RouteSettings(arguments: property),
                  ),
                );
              },
            ),
            _ReviewsTab(
              landlordId: landlord.uid,
              reviewService: _reviewService,
            ),
          ],
        ),
      ),
    );
  }

  Widget _badge({
    required IconData icon,
    required String label,
    required Color color,
    required Color bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: color,
              fontFamily: 'Inter',
            ),
          ),
        ],
      ),
    );
  }
}

// ─── LISTINGS TAB ───
class _ListingsTab extends StatelessWidget {
  final String landlordId;
  final PropertyService propertyService;
  final void Function(PropertyModel) onPropertyTap;

  const _ListingsTab({
    required this.landlordId,
    required this.propertyService,
    required this.onPropertyTap,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<PropertyModel>>(
      stream: propertyService.getPropertiesByLandlord(landlordId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(
            child: Text(
              'No active listings',
              style: TextStyle(
                color: AppColors.textMuted,
                fontFamily: 'Inter',
              ),
            ),
          );
        }

        final properties = snapshot.data!;

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: properties.length,
          itemBuilder: (_, index) {
            final property = properties[index];

            return GestureDetector(
              onTap: () => onPropertyTap(property),
              child: Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(color: AppColors.border.withOpacity(0.5)),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.horizontal(
                        left: Radius.circular(AppRadius.lg),
                      ),
                      child: property.coverImage.isNotEmpty
                          ? Image.network(
                        property.coverImage,
                        width: 100,
                        height: 100,
                        fit: BoxFit.cover,
                      )
                          : Container(
                        width: 100,
                        height: 100,
                        color: AppColors.brandLight,
                        child: const Icon(
                          Icons.home_outlined,
                          color: AppColors.brand,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              property.title,
                              style: AppText.bodyMedium.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              property.locationLabel,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textMuted,
                                fontFamily: 'Inter',
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Text(
                                  'KSh ${NumberFormat('#,##0', 'en_KE').format(property.rent)}/mo',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.brand,
                                    fontFamily: 'Inter',
                                  ),
                                ),
                                const Spacer(),
                                if (property.isVacant)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.success.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      'Vacant',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: AppColors.success,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

// ─── REVIEWS TAB ───
// Replace the existing _ReviewsTab with this paginated version

class _ReviewsTab extends StatefulWidget {
  final String landlordId;
  final ReviewService reviewService;

  const _ReviewsTab({
    required this.landlordId,
    required this.reviewService,
  });

  @override
  State<_ReviewsTab> createState() => _ReviewsTabState();
}

class _ReviewsTabState extends State<_ReviewsTab> {
  final List<ReviewModel> _reviews = [];
  DocumentSnapshot? _lastDoc;
  bool _loading = false;
  bool _hasMore = true;

  static const int _propertyLimit = 5;
  static const int _reviewsPerProperty = 10;

  @override
  void initState() {
    super.initState();
    _loadMore();
  }

  Future<void> _loadMore() async {
    if (_loading || !_hasMore) return;

    setState(() => _loading = true);

    try {
      final page = await widget.reviewService.getLandlordReviewsPaginated(
        landlordId: widget.landlordId,
        propertyLimit: _propertyLimit,
        reviewsPerProperty: _reviewsPerProperty,
        lastPropertyDoc: _lastDoc,
      );

      setState(() {
        _reviews.addAll(page.reviews);
        _lastDoc = page.lastPropertyDoc;
        _hasMore = page.hasMore;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_reviews.isEmpty && _loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_reviews.isEmpty) {
      return const Center(
        child: Text(
          'No reviews yet',
          style: TextStyle(
            color: AppColors.textMuted,
            fontFamily: 'Inter',
          ),
        ),
      );
    }

    return NotificationListener<ScrollNotification>(
      onNotification: (ScrollNotification scrollInfo) {
        if (scrollInfo.metrics.pixels == scrollInfo.metrics.maxScrollExtent) {
          _loadMore();
        }
        return true;
      },
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _reviews.length + (_hasMore ? 1 : 0),
        itemBuilder: (_, index) {
          if (index == _reviews.length) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            );
          }

          final review = _reviews[index];

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
              side: BorderSide(
                color: AppColors.border.withOpacity(0.5),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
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
                              DateFormat('d MMM yyyy')
                                  .format(review.createdAt ?? DateTime.now()),
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textMuted,
                                fontFamily: 'Inter',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: List.generate(
                      5,
                          (i) => Icon(
                        i < review.rating
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        color: Colors.amber,
                        size: 18,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    review.comment,
                    style: AppText.body.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}