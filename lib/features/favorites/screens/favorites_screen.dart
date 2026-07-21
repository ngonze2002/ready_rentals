import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/property_service.dart';
import '../../../core/services/app_provider.dart';
import '../../../models/property_model.dart';
import '../../../widgets/common_widgets.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final _propertyService = PropertyService();

  String? get _uid => context.read<AppProvider>().currentUser?.uid;

  Future<void> _removeFavorite(PropertyModel property) async {
    if (_uid == null) return;

    await _propertyService.removeFavorite(
      _uid!,
      property.id,
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Removed from saved'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () async {
            await _propertyService.addFavorite(
              _uid!,
              property.id,
            );
          },
        ),
      ),
    );
  }

  Future<void> _clearAllFavorites(
      List<PropertyModel> favorites,
      ) async {
    if (_uid == null || favorites.isEmpty) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Clear all saved?'),
        content: const Text(
          'This will remove all your saved listings.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Clear',
              style: TextStyle(
                color: AppColors.danger,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    for (final property in favorites) {
      await _propertyService.removeFavorite(
        _uid!,
        property.id,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_uid == null) {
      return Scaffold(
        backgroundColor: AppColors.bg,
        appBar: AppBar(
          title: const Text(
            'Saved listings',
            style: AppText.h4,
          ),
        ),
        body: const Center(
          child: Text('Please sign in'),
        ),
      );
    }

    return StreamBuilder<List<PropertyModel>>(
      stream: _propertyService.favoritesStream(_uid!),
      builder: (context, snapshot) {
        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return Scaffold(
            backgroundColor: AppColors.bg,
            appBar: AppBar(
              backgroundColor: AppColors.white,
              elevation: 0,
              title: const Text(
                'Saved listings',
                style: AppText.h4,
              ),
            ),
            body: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: 3,
              itemBuilder: (_, __) =>
              const PropertyCardShimmer(),
            ),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            backgroundColor: AppColors.bg,
            appBar: AppBar(
              backgroundColor: AppColors.white,
              elevation: 0,
              title: const Text(
                'Saved listings',
                style: AppText.h4,
              ),
            ),
            body: EmptyState(
              icon: Icons.error_outline,
              title: 'Unable to load favorites',
              message: snapshot.error.toString(),
              actionLabel: 'Retry',
              onAction: () => setState(() {}),
            ),
          );
        }

        final favorites = snapshot.data ?? [];

        return Scaffold(
          backgroundColor: AppColors.bg,
          appBar: AppBar(
            backgroundColor: AppColors.white,
            elevation: 0,
            title: const Text(
              'Saved listings',
              style: AppText.h4,
            ),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(0.5),
              child: Container(
                height: 0.5,
                color: AppColors.border,
              ),
            ),
            actions: [
              if (favorites.isNotEmpty)
                TextButton(
                  onPressed: () =>
                      _clearAllFavorites(favorites),
                  child: const Text(
                    'Clear all',
                    style: TextStyle(
                      color: AppColors.danger,
                      fontSize: 13,
                    ),
                  ),
                ),
            ],
          ),
          body: favorites.isEmpty
              ? EmptyState(
            icon: Icons.favorite_outline_rounded,
            title: 'No saved listings',
            message:
            'Tap the ❤️ on any listing to save it here for later.',
            actionLabel: 'Browse listings',
            onAction: () => Navigator.pushNamed(
              context,
              AppRoutes.home,
            ),
          )
              : RefreshIndicator(
            onRefresh: () async {},
            color: AppColors.brand,
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(
                16,
                12,
                16,
                100,
              ),
              itemCount: favorites.length,
              itemBuilder: (context, index) {
                final property = favorites[index];

                return Dismissible(
                  key: Key(property.id),
                  direction:
                  DismissDirection.endToStart,
                  onDismissed: (_) =>
                      _removeFavorite(property),
                  background: Container(
                    margin:
                    const EdgeInsets.only(
                      bottom: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.danger,
                      borderRadius:
                      BorderRadius.circular(
                        AppRadius.lg,
                      ),
                    ),
                    alignment:
                    Alignment.centerRight,
                    padding:
                    const EdgeInsets.only(
                      right: 20,
                    ),
                    child: const Icon(
                      Icons.delete_outline,
                      color: Colors.white,
                    ),
                  ),
                  child: PropertyCard(
                    property: property,
                    // NEW: Pass live favorite stream — always true here since
                    // this list only contains favorites, but keeps API consistent
                    isFavoriteStream: _uid != null
                        ? _propertyService.isFavorite(_uid!, property.id)
                        : Stream.value(false),
                    onTap: () {
                      Navigator.pushNamed(
                        context,
                        AppRoutes.propertyDetail,
                        arguments: property,
                      );
                    },
                    onChatTap: () => Navigator.pushNamed(
                      context,
                      AppRoutes.chat,
                      arguments: property,
                    ),
                    onFavoriteToggle: () =>
                        _removeFavorite(property),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}