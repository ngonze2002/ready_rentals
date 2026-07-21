import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/property_service.dart';
import '../../../core/services/app_provider.dart';
import '../../../models/property_model.dart';
import '../../../widgets/common_widgets.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _propertyService = PropertyService();
  int _currentTab = 0;
  PropertyType? _selectedType;

  final List<_TypeFilter> _typeFilters = [
    _TypeFilter(null, 'All', Icons.grid_view_rounded),
    _TypeFilter(PropertyType.bedsitter, 'Bedsitter', Icons.door_front_door_outlined),
    _TypeFilter(PropertyType.oneBedroom, '1 Bed', Icons.bed_outlined),
    _TypeFilter(PropertyType.twoBedroom, '2 Bed', Icons.weekend_outlined),
    _TypeFilter(PropertyType.studio, 'Studio', Icons.apartment_outlined),
    _TypeFilter(PropertyType.singleRoom, 'Single Room', Icons.single_bed_outlined),
    _TypeFilter(PropertyType.shop, 'Shop', Icons.store_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final user = provider.currentUser;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: NestedScrollView(
        headerSliverBuilder: (_, __) => [
          SliverToBoxAdapter(
            child: _buildHeader(context, user?.fullName ?? 'there'),
          ),
        ],
        body: Column(
          children: [
            _buildTypeChips(),
            Expanded(child: _buildFeed(provider)),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNav(context),
    );
  }

  Widget _buildHeader(BuildContext context, String name) {
    final provider = context.watch<AppProvider>();
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1B7A4D), Color(0xFF2EA06A)],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _greeting(),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.white.withValues(alpha: 0.75),
                            fontFamily: 'Inter',
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${name.split(' ').first} 👋',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            fontFamily: 'Inter',
                          ),
                        ),
                      ],
                    ),
                  ),

                  GestureDetector(
                    onTap: () => Navigator.pushNamed(context, AppRoutes.profile),
                    child: CircleAvatar(
                      radius: 22,
                      backgroundColor: Colors.white,
                      backgroundImage: provider.currentUser?.photoUrl != null &&
                          provider.currentUser!.photoUrl!.isNotEmpty
                          ? CachedNetworkImageProvider(
                        provider.currentUser!.photoUrl!,
                      )
                          : null,
                      child: provider.currentUser?.photoUrl == null ||
                          provider.currentUser!.photoUrl!.isEmpty
                          ? const Icon(
                        Icons.person,
                        color: AppColors.brand,
                      )
                          : null,
                    ),
                  ),

                  const SizedBox(width: 12),

                  Stack(
                    children: [
                      GestureDetector(
                        onTap: () =>
                            Navigator.pushNamed(context, AppRoutes.notifications),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.notifications_outlined,
                            size: 20,
                            color: Colors.white,
                          ),
                        ),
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
                              color: AppColors.brand,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // Location row
              GestureDetector(
                onTap: () => _showCountyPicker(context, provider),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.location_on_outlined,
                          size: 16, color: Colors.white),
                      const SizedBox(width: 6),
                      Text(
                        provider.currentCounty,
                        style: TextStyle(
                            fontSize: 13,
                            color: Colors.white.withValues(alpha: 0.9),
                            fontWeight: FontWeight.w500,
                            fontFamily: 'Inter'),
                      ),
                      const Spacer(),
                      Icon(Icons.keyboard_arrow_down_rounded,
                          size: 18, color: Colors.white.withValues(alpha: 0.7)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              // Search bar
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.pushNamed(context, AppRoutes.search),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 13),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.search_rounded,
                                size: 18, color: AppColors.brand),
                            const SizedBox(width: 10),
                            Text('Search estate, town, landmark...',
                                style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textHint,
                                    fontFamily: 'Inter')),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: () => Navigator.pushNamed(context, AppRoutes.search),
                    child: Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: const Icon(Icons.tune_rounded,
                          size: 20, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTypeChips() {
    return Container(
      color: AppColors.white,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: _typeFilters.map((f) {
            final active = _selectedType == f.type;
            return GestureDetector(
              onTap: () => setState(() => _selectedType = f.type),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: active ? AppColors.brand : AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(
                    color: active ? AppColors.brand : AppColors.border,
                    width: 0.5,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(f.icon,
                        size: 14,
                        color: active ? Colors.white : AppColors.textSecondary),
                    const SizedBox(width: 6),
                    Text(
                      f.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: active ? Colors.white : AppColors.textSecondary,
                        fontFamily: 'Inter',
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildFeed(AppProvider provider) {
    final uid = provider.currentUser?.uid;

    return StreamBuilder<List<PropertyModel>>(
      stream: _propertyService.feedProperties(county: provider.currentCounty),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: 3,
            itemBuilder: (_, __) => const PropertyCardShimmer(),
          );
        }

        if (snapshot.hasError) {
          return EmptyState(
            icon: Icons.wifi_off_outlined,
            title: 'Connection error',
            message: snapshot.error.toString(),
            actionLabel: 'Retry',
            onAction: () => setState(() {}),
          );
        }

        var props = snapshot.data ?? [];
        if (_selectedType != null) {
          props = props.where((p) => p.propertyType == _selectedType).toList();
        }

        if (props.isEmpty) {
          return EmptyState(
            icon: Icons.home_outlined,
            title: 'No listings yet',
            message:
            'No vacant properties found in ${provider.currentCounty} right now. Check back soon.',
            actionLabel: 'Browse all counties',
            onAction: () => provider.setCounty(AppStrings.counties.first),
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            setState(() {});
          },
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
            itemCount: props.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    children: [
                      Text(
                        '${props.length} listing${props.length != 1 ? 's' : ''} near you',
                        style: AppText.bodyMedium,
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: () =>
                            Navigator.pushNamed(context, AppRoutes.mapView),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.brandLight,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Row(
                            children: const [
                              Icon(Icons.explore_outlined,
                                  size: 14, color: AppColors.brand),
                              SizedBox(width: 4),
                              Text('Browse',
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.brand,
                                      fontFamily: 'Inter')),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }
              final p = props[index - 1];
              return PropertyCard(
                property: p,
                onTap: () => Navigator.pushNamed(
                  context,
                  AppRoutes.propertyDetail,
                  arguments: p,
                ),
                onChatTap: () => Navigator.pushNamed(
                  context,
                  AppRoutes.chat,
                  arguments: p,
                ),
                // NEW: Live favorite stream so the icon updates in real time
                // when favorited/unfavorited from any screen.
                isFavoriteStream: uid != null
                    ? _propertyService.isFavorite(uid, p.id)
                    : Stream.value(false),
                onFavoriteToggle: () async {
                  if (uid == null) return;

                  final isFav =
                  await _propertyService.isFavorite(uid, p.id).first;

                  if (isFav) {
                    await _propertyService.removeFavorite(uid, p.id);
                  } else {
                    await _propertyService.addFavorite(uid, p.id);
                  }
                },
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildBottomNav(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: AppColors.border, width: 0.5)),
      ),
      child: SafeArea(
        top: false,
        child: BottomNavigationBar(
          currentIndex: _currentTab,
          onTap: (i) async {
            setState(() => _currentTab = i);
            switch (i) {
              case 1:
                await Navigator.pushNamed(context, AppRoutes.mapView);
                break;
              case 2:
                await Navigator.pushNamed(context, AppRoutes.favorites);
                break;
              case 3:
                await Navigator.pushNamed(context, AppRoutes.profile);
                break;
            }
            if (i != 0 && mounted) setState(() => _currentTab = 0);
          },
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.home_outlined), activeIcon: Icon(Icons.home_rounded), label: 'Home'),
            BottomNavigationBarItem(icon: Icon(Icons.explore_outlined), activeIcon: Icon(Icons.explore_rounded), label: 'Browse'),
            BottomNavigationBarItem(icon: Icon(Icons.favorite_outline_rounded), activeIcon: Icon(Icons.favorite_rounded), label: 'Saved'),
            BottomNavigationBarItem(icon: Icon(Icons.person_outline_rounded), activeIcon: Icon(Icons.person_rounded), label: 'Profile'),
          ],
        ),
      ),
    );
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  // ──────────────────────────────────────────────────────────
  // COUNTY PICKER — Scrollable DraggableScrollableSheet
  // ──────────────────────────────────────────────────────────

  void _showCountyPicker(BuildContext context, AppProvider provider) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.85,
        expand: false,
        builder: (_, scrollController) => Container(
          decoration: const BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle bar
              Center(
                child: Padding(
                  padding: const EdgeInsets.only(top: 12, bottom: 8),
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Row(
                  children: [
                    const Text('Select county', style: AppText.h3),
                    const Spacer(),
                    Text(
                      '${AppStrings.counties.length} counties',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                        fontFamily: 'Inter',
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 0),
              // Scrollable county list
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: AppStrings.counties.length,
                  itemBuilder: (_, index) {
                    final c = AppStrings.counties[index];
                    final active = provider.currentCounty == c;
                    return ListTile(
                      dense: true,
                      visualDensity: VisualDensity.compact,
                      leading: active
                          ? const Icon(Icons.check_circle_rounded,
                          color: AppColors.brand, size: 20)
                          : const Icon(Icons.circle_outlined,
                          color: AppColors.border, size: 20),
                      title: Text(
                        c,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                          color: active ? AppColors.brand : AppColors.textPrimary,
                          fontFamily: 'Inter',
                        ),
                      ),
                      onTap: () {
                        provider.setCounty(c);
                        Navigator.pop(context);
                      },
                    );
                  },
                ),
              ),
              // Bottom safe area padding
              SizedBox(height: MediaQuery.of(context).padding.bottom),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypeFilter {
  final PropertyType? type;
  final String label;
  final IconData icon;
  const _TypeFilter(this.type, this.label, this.icon);
}