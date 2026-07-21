import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/property_service.dart';
import '../../../core/services/app_provider.dart';
import '../../../models/property_model.dart';
import '../../../widgets/common_widgets.dart';

class LandlordDashboardScreen extends StatefulWidget {
  const LandlordDashboardScreen({super.key});

  @override
  State<LandlordDashboardScreen> createState() =>
      _LandlordDashboardScreenState();
}

class _LandlordDashboardScreenState extends State<LandlordDashboardScreen> {
  final _propertyService = PropertyService();

  // ── Streams live for the entire widget lifetime ───────────
  // Storing them here instead of inside build() prevents them
  // from being recreated (and re-subscribed) on every setState.
  late Stream<List<PropertyModel>> _propertiesStream;
  late Stream<int> _inquiriesStream;
  late Stream<Map<String, int>> _perPropertyInquiriesStream;

  // Last-known data cache so tab switches never blank the screen.
  List<PropertyModel> _props = [];
  int _inquiryCount = 0;
  Map<String, int> _inquiriesByProperty = {};

  int _tab = 0;
  static const _tabs = ['All', 'Vacant', 'Occupied'];

  @override
  void initState() {
    super.initState();
    // Streams are (re)assigned in build() where uid is available,
    // but we initialise them to empty streams to avoid late errors.
    _propertiesStream = const Stream.empty();
    _inquiriesStream = const Stream.empty();
    _perPropertyInquiriesStream = const Stream.empty();
  }

  // ── Derived getters ───────────────────────────────────────

  List<PropertyModel> get _displayed {
    switch (_tab) {
      case 1:
        return _props.where((p) => p.isVacant).toList();
      case 2:
        return _props.where((p) => !p.isVacant).toList();
      default:
        return _props;
    }
  }

  int get _totalViews => _props.fold<int>(0, (s, p) => s + p.viewCount);
  int get _vacantCount => _props.where((p) => p.isVacant).length;

  // ── BUILD ─────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final uid = provider.currentUser?.uid ?? '';
    final name =
        provider.currentUser?.fullName.split(' ').first ?? 'Landlord';

    // Reassign streams when uid changes (handles late login).
    // Because Stream objects are compared by identity, this only
    // triggers a new subscription when uid actually changes.
    _propertiesStream = _propertyService.landlordProperties(uid);
    _inquiriesStream = _propertyService.landlordInquiriesStream(uid);
    _perPropertyInquiriesStream =
        _propertyService.propertyInquiriesStream(uid);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: StreamBuilder<int>(
        stream: _inquiriesStream,
        builder: (context, inquirySnap) {
          // Keep inquiry count fresh without blanking anything.
          if (inquirySnap.hasData) _inquiryCount = inquirySnap.data!;

          return StreamBuilder<Map<String, int>>(
            stream: _perPropertyInquiriesStream,
            builder: (context, piSnap) {
              if (piSnap.hasData) _inquiriesByProperty = piSnap.data!;

              return StreamBuilder<List<PropertyModel>>(
                stream: _propertiesStream,
                builder: (context, snap) {
                  // Only show the spinner on the very first load.
                  final isFirstLoad =
                      snap.connectionState == ConnectionState.waiting &&
                          _props.isEmpty;

                  if (isFirstLoad) {
                    return const Center(
                      child: CircularProgressIndicator(
                          color: AppColors.brand),
                    );
                  }

                  if (snap.hasData) _props = snap.data!;

                  final displayed = _displayed;

                  return CustomScrollView(
                    key: ValueKey(_tab),
                    slivers: [
                      SliverToBoxAdapter(child: _buildHeader(name)),

                      SliverToBoxAdapter(
                        child: _buildStats(
                          _props.length,
                          _vacantCount,
                          _totalViews,
                          _inquiryCount,
                        ),
                      ),

                      SliverToBoxAdapter(child: _buildTabs()),

                      if (displayed.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: EmptyState(
                            icon: Icons.home_outlined,
                            title: _tab == 0
                                ? 'No listings yet'
                                : 'No ${_tabs[_tab].toLowerCase()} listings',
                            message: _tab == 0
                                ? 'Add your first property to start receiving tenant inquiries.'
                                : 'Switch the status of a listing from the dashboard.',
                            actionLabel:
                            _tab == 0 ? 'Add listing' : null,
                            onAction: _tab == 0
                                ? () => Navigator.pushNamed(
                                context, AppRoutes.addListing)
                                : null,
                          ),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(
                              16, 12, 16, 100),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate(
                                  (_, i) => _propertyRow(displayed[i]),
                              childCount: displayed.length,
                            ),
                          ),
                        ),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () =>
            Navigator.pushNamed(context, AppRoutes.addListing),
        backgroundColor: AppColors.brand,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Add listing',
          style: TextStyle(
              fontWeight: FontWeight.w600, fontFamily: 'Inter'),
        ),
      ),
      bottomNavigationBar: _buildBottomNav(context),
    );
  }

  // ── HEADER ────────────────────────────────────────────────

  Widget _buildHeader(String name) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1B7A4D), Color(0xFF0F5235)],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Landlord panel',
                      style: TextStyle(
                          fontSize: 12,
                          color: Colors.white.withValues(alpha: 0.7),
                          fontFamily: 'Inter'),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      name,
                      style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          fontFamily: 'Inter'),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.pushNamed(
                    context, AppRoutes.notifications),
                child: Stack(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.notifications_outlined,
                          size: 20, color: Colors.white),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: AppColors.accent,
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: AppColors.brandDark, width: 1.5),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () =>
                    Navigator.pushNamed(context, AppRoutes.profile),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.person_outline_rounded,
                      size: 20, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── STATS ─────────────────────────────────────────────────
  // All four numbers come from the live Firestore streams so
  // they update the moment a tenant views or messages a listing.

  Widget _buildStats(
      int total, int vacant, int views, int inquiries) {
    return Container(
      color: AppColors.white,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              _statCard('Total listings', total.toString(),
                  Icons.home_outlined, AppColors.brand),
              const SizedBox(width: 10),
              _statCard('Vacant now', vacant.toString(),
                  Icons.lock_open_outlined, AppColors.success),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              // viewCount is incremented by PropertyService.getProperty()
              // every time a tenant opens a listing — summed live here.
              _statCard('Total views', views.toString(),
                  Icons.visibility_outlined, AppColors.info),
              const SizedBox(width: 10),
              // inquiryCount = number of chat threads where this
              // landlord is the recipient — from landlordInquiriesStream.
              _statCard('Inquiries', inquiries.toString(),
                  Icons.message_outlined, AppColors.accent),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statCard(
      String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.border, width: 0.5),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Icon(icon, size: 18, color: color),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(value,
                      style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: color,
                          fontFamily: 'Inter')),
                  Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                          fontFamily: 'Inter')),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── TABS ──────────────────────────────────────────────────

  Widget _buildTabs() {
    return Container(
      color: AppColors.white,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Divider(height: 0),
          SizedBox(
            height: 48,
            child: Row(
              children: List.generate(_tabs.length, (i) {
                final active = _tab == i;
                return Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _tab = i),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: active
                                ? AppColors.brand
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                      ),
                      child: Text(
                        _tabs[i],
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: active
                              ? AppColors.brand
                              : AppColors.textMuted,
                          fontFamily: 'Inter',
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  // ── PROPERTY ROW ──────────────────────────────────────────

  Widget _propertyRow(PropertyModel p) {
    final inquiries = _inquiriesByProperty[p.id] ?? 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                // Thumbnail
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: SizedBox(
                    width: 56,
                    height: 56,
                    child: p.imageUrls.isNotEmpty
                        ? Image.network(
                      p.imageUrls.first,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          _thumbPlaceholder(),
                    )
                        : _thumbPlaceholder(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.title,
                          style: AppText.bodyMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 2),
                      // Live view + inquiry counts per listing
                      Text(
                        'KSh ${NumberFormat('#,##0').format(p.rent)}/mo'
                            '  ·  ${p.viewCount} views'
                            '  ·  $inquiries ${inquiries == 1 ? 'inquiry' : 'inquiries'}',
                        style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textMuted,
                            fontFamily: 'Inter'),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          if (p.isVerified) ...[
                            const VerifiedBadge(compact: true),
                            const SizedBox(width: 6),
                          ],
                          if (p.isBoosted) ...[
                            const BoostedBadge(),
                            const SizedBox(width: 6),
                          ],
                          _statusBadge(p.isVacant),
                        ],
                      ),
                    ],
                  ),
                ),
                // Action buttons
                Column(
                  children: [
                    _smallBtn(
                      icon: Icons.edit_outlined,
                      tooltip: 'Edit',
                      onTap: () => _editListing(p),
                    ),
                    const SizedBox(height: 6),
                    _smallBtn(
                      icon: Icons.bar_chart_rounded,
                      tooltip: 'Analytics',
                      onTap: () => _showAnalytics(p, inquiries),
                    ),
                    const SizedBox(height: 6),
                    _smallBtn(
                      icon: Icons.delete_outline,
                      tooltip: 'Delete',
                      onTap: () => _deleteProperty(p),
                      danger: true,
                    ),
                  ],
                ),
              ],
            ),
          ),

          // ── Vacancy toggle + Boost ───────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => _toggleStatus(p),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: BoxDecoration(
                        color: p.isVacant
                            ? AppColors.dangerLight
                            : AppColors.brandLight,
                        borderRadius:
                        BorderRadius.circular(AppRadius.sm),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            p.isVacant
                                ? Icons.lock_outline
                                : Icons.lock_open_outlined,
                            size: 14,
                            color: p.isVacant
                                ? AppColors.danger
                                : AppColors.brand,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            p.isVacant
                                ? 'Mark as Occupied'
                                : 'Mark as Vacant',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: p.isVacant
                                    ? AppColors.danger
                                    : AppColors.brand,
                                fontFamily: 'Inter'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => Navigator.pushNamed(
                      context, AppRoutes.boostListing,
                      arguments: p),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: AppColors.accentLight,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.bolt_rounded,
                            size: 14, color: AppColors.accent),
                        SizedBox(width: 4),
                        Text('Boost',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.accent,
                                fontFamily: 'Inter')),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _thumbPlaceholder() => Container(
    color: AppColors.brandLight,
    child: const Icon(Icons.home_outlined,
        color: AppColors.brand, size: 26),
  );

  // ── EDIT LISTING ──────────────────────────────────────────
  // Passes the existing PropertyModel as the route argument.
  // AddListingScreen must check for a non-null argument to
  // enter edit mode (pre-fill fields and call updateProperty).

  void _editListing(PropertyModel p) {
    Navigator.pushNamed(
      context,
      AppRoutes.editListing,
      arguments: p,
    );
  }

  // ── ANALYTICS BOTTOM SHEET ────────────────────────────────
  // Opens a modal that shows the live view count and inquiry
  // count for this specific listing. No separate route needed.

  void _showAnalytics(PropertyModel p, int inquiries) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _AnalyticsSheet(
        property: p,
        inquiries: inquiries,
      ),
    );
  }

  // ── TOGGLE STATUS ─────────────────────────────────────────

  Future<void> _toggleStatus(PropertyModel p) async {
    final newStatus =
    p.isVacant ? PropertyStatus.occupied : PropertyStatus.vacant;
    try {
      await _propertyService.toggleStatus(p.id, newStatus);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('${p.title} marked as ${newStatus.name}'),
        backgroundColor: AppColors.brand,
      ));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  // ── DELETE PROPERTY ───────────────────────────────────────

  Future<void> _deleteProperty(PropertyModel property) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg)),
        title: const Text('Delete listing?'),
        content: Text('Delete "${property.title}" permanently?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete',
                style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await _propertyService.deleteProperty(property.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Listing deleted successfully')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  // ── STATUS BADGE ──────────────────────────────────────────

  Widget _statusBadge(bool vacant) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: vacant ? AppColors.successLight : AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color:
              vacant ? AppColors.success : AppColors.textMuted,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            vacant ? 'Vacant' : 'Occupied',
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: vacant
                    ? AppColors.success
                    : AppColors.textMuted,
                fontFamily: 'Inter'),
          ),
        ],
      ),
    );
  }

  // ── SMALL BUTTON ──────────────────────────────────────────

  Widget _smallBtn({
    required IconData icon,
    required VoidCallback onTap,
    String? tooltip,
    bool danger = false,
  }) {
    final color =
    danger ? AppColors.danger : AppColors.textSecondary;
    return Tooltip(
      message: tooltip ?? '',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: danger
                ? AppColors.dangerLight
                : AppColors.surfaceAlt,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            border: Border.all(color: AppColors.border, width: 0.5),
          ),
          child: Icon(icon, size: 15, color: color),
        ),
      ),
    );
  }

  // ── BOTTOM NAV ────────────────────────────────────────────

  Widget _buildBottomNav(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        border:
        Border(top: BorderSide(color: AppColors.border, width: 0.5)),
      ),
      child: SafeArea(
        top: false,
        child: BottomNavigationBar(
          currentIndex: 0,
          backgroundColor: Colors.transparent,
          elevation: 0,
          selectedItemColor: AppColors.brand,
          unselectedItemColor: AppColors.textMuted,
          onTap: (i) {
            switch (i) {
              case 1:
                Navigator.pushNamed(context, AppRoutes.addListing);
                break;
              case 2:
                Navigator.pushNamed(context, AppRoutes.chatList);
                break;
              case 3:
                Navigator.pushNamed(context, AppRoutes.profile);
                break;
            }
          },
          items: const [
            BottomNavigationBarItem(
                icon: Icon(Icons.dashboard_outlined),
                activeIcon: Icon(Icons.dashboard_rounded),
                label: 'Dashboard'),
            BottomNavigationBarItem(
                icon: Icon(Icons.add_box_outlined),
                activeIcon: Icon(Icons.add_box_rounded),
                label: 'Add listing'),
            BottomNavigationBarItem(
                icon: Icon(Icons.message_outlined),
                activeIcon: Icon(Icons.message_rounded),
                label: 'Inbox'),
            BottomNavigationBarItem(
                icon: Icon(Icons.person_outline_rounded),
                activeIcon: Icon(Icons.person_rounded),
                label: 'Profile'),
          ],
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────
// ANALYTICS BOTTOM SHEET
// Shows live view count + inquiry count for a single listing.
// ──────────────────────────────────────────────────────────────

class _AnalyticsSheet extends StatelessWidget {
  final PropertyModel property;
  final int inquiries;

  const _AnalyticsSheet({
    required this.property,
    required this.inquiries,
  });

  @override
  Widget build(BuildContext context) {
    final p = property;
    final rent = NumberFormat('#,##0').format(p.rent);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius:
        const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Title + status
          Row(
            children: [
              Expanded(
                child: Text(p.title,
                    style: AppText.h4,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(width: 8),
              _badge(
                p.isVacant ? 'Vacant' : 'Occupied',
                p.isVacant ? AppColors.success : AppColors.textMuted,
                p.isVacant
                    ? AppColors.successLight
                    : AppColors.surfaceAlt,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text('KSh $rent / month · ${p.locationLabel}',
              style: AppText.caption),
          const SizedBox(height: 20),

          const Divider(),
          const SizedBox(height: 16),

          // Stat grid
          Row(
            children: [
              _analyticsCard(
                icon: Icons.visibility_outlined,
                color: AppColors.info,
                label: 'Total views',
                value: p.viewCount.toString(),
                note: 'Lifetime',
              ),
              const SizedBox(width: 12),
              _analyticsCard(
                icon: Icons.message_outlined,
                color: AppColors.accent,
                label: 'Inquiries',
                value: inquiries.toString(),
                note: 'Chat threads',
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _analyticsCard(
                icon: Icons.favorite_outline_rounded,
                color: AppColors.danger,
                label: 'Favourites',
                value: p.favouriteCount.toString(),
                note: 'Saved by tenants',
              ),
              const SizedBox(width: 12),
              _analyticsCard(
                icon: Icons.bolt_rounded,
                color: AppColors.accent,
                label: 'Boosted',
                value: p.isBoosted ? 'Yes' : 'No',
                note: p.isBoosted &&
                    p.boostedUntil != null
                    ? 'Until ${DateFormat('d MMM').format(p.boostedUntil!)}'
                    : 'Not boosted',
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Conversion rate hint
          if (p.viewCount > 0)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.brandLight,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Row(
                children: [
                  const Icon(Icons.insights_rounded,
                      size: 18, color: AppColors.brand),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Inquiry rate: ${inquiries > 0 ? (inquiries / p.viewCount * 100).toStringAsFixed(1) : '0'}%'
                          '  (${inquiries} of ${p.viewCount} views led to a chat)',
                      style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.brand,
                          fontFamily: 'Inter'),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _analyticsCard({
    required IconData icon,
    required Color color,
    required String label,
    required String value,
    required String note,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.border, width: 0.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(height: 8),
            Text(value,
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: color,
                    fontFamily: 'Inter')),
            const SizedBox(height: 2),
            Text(label,
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                    fontFamily: 'Inter')),
            Text(note,
                style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.textMuted,
                    fontFamily: 'Inter')),
          ],
        ),
      ),
    );
  }

  Widget _badge(String label, Color fg, Color bg) {
    return Container(
      padding:
      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(label,
          style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: fg,
              fontFamily: 'Inter')),
    );
  }
}