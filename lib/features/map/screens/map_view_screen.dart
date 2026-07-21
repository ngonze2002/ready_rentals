import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:math';

import '../../../core/constants/app_constants.dart';
import '../../../core/services/property_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/property_model.dart';
import '../../../widgets/common_widgets.dart';

class MapViewScreen extends StatefulWidget {
  const MapViewScreen({super.key});

  @override
  State<MapViewScreen> createState() => _MapViewScreenState();
}

class _MapViewScreenState extends State<MapViewScreen> {
  final PropertyService _propertyService = PropertyService();
  final TextEditingController _searchCtrl = TextEditingController();

  bool _loading = true;

  List<PropertyModel> _allProperties = [];
  List<PropertyModel> _filteredProperties = [];

  String? _selectedCounty;
  String? _selectedTown;
  String? _selectedEstate;

  String _sort = 'Newest';

  final List<String> _sortOptions = [
    'Newest',
    'Lowest Price',
    'Highest Price',
  ];

  // ── Rent Range ─────────────────────────────────────────
  RangeValues _rentRange = const RangeValues(0, 150000);
  double _maxRent = 150000;

  // ── Amenities ────────────────────────────────────────────
  final Set<String> _selectedAmenities = {};

  // ── Nearby ───────────────────────────────────────────────
  bool _nearbyOnly = false;
  double _radiusKm = 5;

  // ── Property Type ──────────────────────────────────────
  final Set<PropertyType> _selectedPropertyTypes = {};

  // ── Bedrooms / Bathrooms ─────────────────────────────────
  int? _minBedrooms;
  int? _minBathrooms;

  @override
  void initState() {
    super.initState();
    _loadProperties();
    _searchCtrl.addListener(_applyFilters);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  // ──────────────────────────────────────────────────────────
  // DATA LOADING
  // ──────────────────────────────────────────────────────────

  Future<void> _loadProperties() async {
    setState(() => _loading = true);

    try {
      final properties = await _propertyService.searchProperties(
        filter: const PropertyFilter(),
      );

      setState(() {
        _allProperties = properties;
        _loading = false;
      });

      // Compute max rent for slider
      if (properties.isNotEmpty) {
        _maxRent = properties
            .map((e) => e.rent.toDouble())
            .reduce(max)
            .ceilToDouble();
        _rentRange = RangeValues(0, _maxRent);
      }

      _applyFilters();
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  // ──────────────────────────────────────────────────────────
  // FILTERING & SORTING
  // ──────────────────────────────────────────────────────────

  void _applyFilters() {
    List<PropertyModel> results = List.from(_allProperties);

    final query = _searchCtrl.text.trim().toLowerCase();

    if (query.isNotEmpty) {
      results = results.where((p) {
        return p.title.toLowerCase().contains(query) ||
            p.county.toLowerCase().contains(query) ||
            p.town.toLowerCase().contains(query) ||
            p.estate.toLowerCase().contains(query);
      }).toList();
    }

    if (_selectedCounty != null) {
      results = results.where((p) => p.county == _selectedCounty).toList();
    }

    if (_selectedTown != null) {
      results = results.where((p) => p.town == _selectedTown).toList();
    }

    if (_selectedEstate != null) {
      results = results.where((p) => p.estate == _selectedEstate).toList();
    }

    // Rent range filter
    results = results.where((p) {
      return p.rent >= _rentRange.start && p.rent <= _rentRange.end;
    }).toList();

    // Amenities filter
    if (_selectedAmenities.isNotEmpty) {
      results = results.where((property) {
        return _selectedAmenities.every(
          property.amenities.contains,
        );
      }).toList();
    }

    // Property type filter
    if (_selectedPropertyTypes.isNotEmpty) {
      results = results.where((p) =>
          _selectedPropertyTypes.contains(p.propertyType)).toList();
    }

    // Bedrooms / Bathrooms filter
    if (_minBedrooms != null) {
      results = results.where((p) =>
      p.bedrooms >= _minBedrooms!).toList();
    }
    if (_minBathrooms != null) {
      results = results.where((p) =>
      p.bathrooms >= _minBathrooms!).toList();
    }

    switch (_sort) {
      case 'Lowest Price':
        results.sort((a, b) => a.rent.compareTo(b.rent));
        break;
      case 'Highest Price':
        results.sort((a, b) => b.rent.compareTo(a.rent));
        break;
      default:
        results.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }

    // Boosted always float to top after sort
    results.sort((a, b) {
      if (a.isBoosted == b.isBoosted) return 0;
      return a.isBoosted ? -1 : 1;
    });

    setState(() {
      _filteredProperties = results;
    });
  }

  // ──────────────────────────────────────────────────────────
  // COMPUTED FILTER LISTS
  // ──────────────────────────────────────────────────────────

  List<String> get _counties {
    return _allProperties.map((e) => e.county).toSet().toList()..sort();
  }

  List<String> get _towns {
    return _allProperties
        .where((e) => _selectedCounty == null || e.county == _selectedCounty)
        .map((e) => e.town)
        .toSet()
        .toList()
      ..sort();
  }

  List<String> get _estates {
    return _allProperties
        .where((e) => _selectedTown == null || e.town == _selectedTown)
        .map((e) => e.estate)
        .toSet()
        .toList()
      ..sort();
  }

  List<String> get _amenities {
    return _allProperties
        .expand((e) => e.amenities)
        .toSet()
        .toList()
      ..sort();
  }

  bool get _hasActiveFilters {
    return _selectedCounty != null ||
        _selectedTown != null ||
        _selectedEstate != null ||
        _selectedAmenities.isNotEmpty ||
        _selectedPropertyTypes.isNotEmpty ||
        _minBedrooms != null ||
        _minBathrooms != null ||
        _rentRange.start > 0 ||
        _rentRange.end < _maxRent ||
        _nearbyOnly;
  }

  // ──────────────────────────────────────────────────────────
  // BUILD
  // ──────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: AppColors.white,
        title: const Text(
          'Browse Properties',
          style: AppText.h4,
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: RefreshIndicator(
        color: AppColors.brand,
        strokeWidth: 3,
        displacement: 40,
        onRefresh: _loadProperties,
        child: Column(
          children: [
            // ── Search ──────────────────────────────────────
            Container(
              color: AppColors.white,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                controller: _searchCtrl,
                decoration: InputDecoration(
                  hintText: 'Search property, estate or town...',
                  prefixIcon: const Icon(
                    Icons.search,
                    color: AppColors.brand,
                  ),
                  filled: true,
                  fillColor: AppColors.surfaceAlt,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),

            // ── Quick Filters Row ───────────────────────────
            Container(
              color: AppColors.white,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _filterCounty(),
                    const SizedBox(width: 10),
                    _filterTown(),
                    const SizedBox(width: 10),
                    _filterEstate(),
                    const SizedBox(width: 10),
                    _filterButton(),
                    const SizedBox(width: 10),
                    _sortMenu(),
                    if (_hasActiveFilters) ...[
                      const SizedBox(width: 10),
                      _clearButton(),
                    ],
                  ],
                ),
              ),
            ),

            // ── Results count ────────────────────────────────
            Container(
              width: double.infinity,
              color: AppColors.surfaceAlt,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              child: Text(
                "${_filteredProperties.length} properties found",
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ),

            // ── List ─────────────────────────────────────────
            Expanded(
              child: _loading
                  ? const Center(
                child: CircularProgressIndicator(color: AppColors.brand),
              )
                  : _filteredProperties.isEmpty
                  ? _emptyState()
                  : ListView.separated(
                separatorBuilder: (_, __) =>
                const SizedBox(height: 2),
                padding: const EdgeInsets.all(16),
                itemCount: _filteredProperties.length,
                itemBuilder: (_, index) =>
                    _propertyCard(_filteredProperties[index]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════
  // PICKER BOTTOM SHEETS (County / Town / Estate / Sort)
  // ══════════════════════════════════════════════════════════

  void _showPickerSheet({
    required String title,
    required int itemCount,
    required Widget? Function(int) itemBuilder,
  }) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Drag handle
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Material(
                      color: Colors.transparent,
                      child: ListView.builder(
                        itemCount: itemCount,
                        itemBuilder: (context, index) =>
                        itemBuilder(index) ?? const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ──────────────────────────────────────────────────────────
  // COUNTY FILTER
  // ──────────────────────────────────────────────────────────

  Widget _filterCounty() {
    return _filterChip(
      label: _selectedCounty ?? "County",
      isActive: _selectedCounty != null,
      onTap: () => _showCountyPicker(),
    );
  }

  void _showCountyPicker() {
    _showPickerSheet(
      title: 'Select County',
      itemCount: _counties.length + 1,
      itemBuilder: (index) {
        if (index == 0) {
          return ListTile(
            leading: const Icon(Icons.clear_all),
            title: const Text('All Counties'),
            selected: _selectedCounty == null,
            onTap: () {
              setState(() {
                _selectedCounty = null;
                _selectedTown = null;
                _selectedEstate = null;
              });
              _applyFilters();
              Navigator.pop(context);
            },
          );
        }
        final county = _counties[index - 1];
        return ListTile(
          title: Text(county),
          selected: _selectedCounty == county,
          trailing: _selectedCounty == county
              ? const Icon(Icons.check, color: AppColors.brand)
              : null,
          onTap: () {
            setState(() {
              _selectedCounty = county;
              _selectedTown = null;
              _selectedEstate = null;
            });
            _applyFilters();
            Navigator.pop(context);
          },
        );
      },
    );
  }

  // ──────────────────────────────────────────────────────────
  // TOWN FILTER
  // ──────────────────────────────────────────────────────────

  Widget _filterTown() {
    return _filterChip(
      label: _selectedTown ?? "Town",
      isActive: _selectedTown != null,
      enabled: _selectedCounty != null,
      onTap: () => _showTownPicker(),
    );
  }

  void _showTownPicker() {
    if (_selectedCounty == null) return;
    _showPickerSheet(
      title: 'Select Town',
      itemCount: _towns.length + 1,
      itemBuilder: (index) {
        if (index == 0) {
          return ListTile(
            leading: const Icon(Icons.clear_all),
            title: const Text('All Towns'),
            selected: _selectedTown == null,
            onTap: () {
              setState(() {
                _selectedTown = null;
                _selectedEstate = null;
              });
              _applyFilters();
              Navigator.pop(context);
            },
          );
        }
        final town = _towns[index - 1];
        return ListTile(
          title: Text(town),
          selected: _selectedTown == town,
          trailing: _selectedTown == town
              ? const Icon(Icons.check, color: AppColors.brand)
              : null,
          onTap: () {
            setState(() {
              _selectedTown = town;
              _selectedEstate = null;
            });
            _applyFilters();
            Navigator.pop(context);
          },
        );
      },
    );
  }

  // ──────────────────────────────────────────────────────────
  // ESTATE FILTER
  // ──────────────────────────────────────────────────────────

  Widget _filterEstate() {
    return _filterChip(
      label: _selectedEstate ?? "Estate",
      isActive: _selectedEstate != null,
      enabled: _selectedTown != null,
      onTap: () => _showEstatePicker(),
    );
  }

  void _showEstatePicker() {
    if (_selectedTown == null) return;
    _showPickerSheet(
      title: 'Select Estate',
      itemCount: _estates.length + 1,
      itemBuilder: (index) {
        if (index == 0) {
          return ListTile(
            leading: const Icon(Icons.clear_all),
            title: const Text('All Estates'),
            selected: _selectedEstate == null,
            onTap: () {
              setState(() {
                _selectedEstate = null;
              });
              _applyFilters();
              Navigator.pop(context);
            },
          );
        }
        final estate = _estates[index - 1];
        return ListTile(
          title: Text(estate),
          selected: _selectedEstate == estate,
          trailing: _selectedEstate == estate
              ? const Icon(Icons.check, color: AppColors.brand)
              : null,
          onTap: () {
            setState(() {
              _selectedEstate = estate;
            });
            _applyFilters();
            Navigator.pop(context);
          },
        );
      },
    );
  }

  // ──────────────────────────────────────────────────────────
  // SORT MENU
  // ──────────────────────────────────────────────────────────

  Widget _sortMenu() {
    return _filterChip(
      label: _sort,
      icon: Icons.sort,
      onTap: () {
        _showPickerSheet(
          title: 'Sort By',
          itemCount: _sortOptions.length,
          itemBuilder: (index) {
            final option = _sortOptions[index];
            return ListTile(
              title: Text(option),
              trailing: _sort == option
                  ? const Icon(Icons.check, color: AppColors.brand)
                  : null,
              onTap: () {
                setState(() => _sort = option);
                _applyFilters();
                Navigator.pop(context);
              },
            );
          },
        );
      },
    );
  }

  // ──────────────────────────────────────────────────────────
  // ADVANCED FILTER BUTTON
  // ──────────────────────────────────────────────────────────

  Widget _filterButton() {
    return _filterChip(
      label: "Filters",
      icon: Icons.tune,
      isActive: _hasActiveFilters,
      onTap: () => _showFilterSheet(),
    );
  }

  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.85,
          maxChildSize: 0.95,
          minChildSize: 0.5,
          builder: (context, scrollController) {
            return StatefulBuilder(
              builder: (context, setModalState) {
                // Helper to update both modal and parent state
                void updateFilter(VoidCallback callback) {
                  setState(callback);        // Update parent
                  setModalState(() {});      // Update modal
                  _applyFilters();           // Re-filter results
                }

                return Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                  ),
                  child: Column(
                    children: [
                      // Handle
                      Container(
                        margin: const EdgeInsets.only(top: 8),
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),

                      // Header
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.close),
                              onPressed: () => Navigator.pop(context),
                            ),
                            const Text(
                              'Filters',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                updateFilter(() {
                                  _selectedCounty = null;
                                  _selectedTown = null;
                                  _selectedEstate = null;
                                  _selectedAmenities.clear();
                                  _selectedPropertyTypes.clear();
                                  _minBedrooms = null;
                                  _minBathrooms = null;
                                  _rentRange = RangeValues(0, _maxRent);
                                  _nearbyOnly = false;
                                  _radiusKm = 5;
                                });
                              },
                              child: const Text('Reset'),
                            ),
                          ],
                        ),
                      ),

                      const Divider(height: 1),

                      // Scrollable content
                      Expanded(
                        child: ListView(
                          controller: scrollController,
                          padding: const EdgeInsets.all(20),
                          children: [
                            // ── Rent Range ─────────────────────
                            _sectionTitle("Rent Range"),
                            Text(
                              "KSh ${NumberFormat('#,##0').format(_rentRange.start.toInt())} - KSh ${NumberFormat('#,##0').format(_rentRange.end.toInt())}",
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: AppColors.brand,
                              ),
                            ),
                            const SizedBox(height: 8),
                            RangeSlider(
                              values: _rentRange,
                              min: 0,
                              max: _maxRent,
                              divisions: 20,
                              labels: RangeLabels(
                                NumberFormat.compact()
                                    .format(_rentRange.start),
                                NumberFormat.compact()
                                    .format(_rentRange.end),
                              ),
                              activeColor: AppColors.brand,
                              inactiveColor: AppColors.brandLight,
                              onChanged: (value) {
                                updateFilter(() {
                                  _rentRange = value;
                                });
                              },
                            ),

                            const SizedBox(height: 24),

                            // ── Property Type ──────────────────
                            _sectionTitle("Property Type"),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: PropertyType.values.map((type) {
                                final selected =
                                _selectedPropertyTypes.contains(type);
                                return ChoiceChip(
                                  label: Text(type.label),
                                  selected: selected,
                                  selectedColor: AppColors.brandLight,
                                  checkmarkColor: AppColors.brand,
                                  labelStyle: TextStyle(
                                    color: selected
                                        ? AppColors.brand
                                        : Colors.black87,
                                    fontWeight: selected
                                        ? FontWeight.w600
                                        : FontWeight.normal,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius:
                                    BorderRadius.circular(AppRadius.pill),
                                    side: BorderSide(
                                      color: selected
                                          ? AppColors.brand
                                          : Colors.grey[300]!,
                                    ),
                                  ),
                                  onSelected: (value) {
                                    updateFilter(() {
                                      if (value) {
                                        _selectedPropertyTypes.add(type);
                                      } else {
                                        _selectedPropertyTypes.remove(type);
                                      }
                                    });
                                  },
                                );
                              }).toList(),
                            ),

                            const SizedBox(height: 24),

                            // ── Bedrooms & Bathrooms ───────────
                            _sectionTitle("Bedrooms & Bathrooms"),
                            Row(
                              children: [
                                Expanded(
                                  child: _counterFilter(
                                    label: "Min Bedrooms",
                                    value: _minBedrooms,
                                    onChanged: (val) {
                                      updateFilter(() {
                                        _minBedrooms = val;
                                      });
                                    },
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: _counterFilter(
                                    label: "Min Bathrooms",
                                    value: _minBathrooms,
                                    onChanged: (val) {
                                      updateFilter(() {
                                        _minBathrooms = val;
                                      });
                                    },
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 24),

                            // ── Amenities ──────────────────────
                            if (_amenities.isNotEmpty) ...[
                              _sectionTitle("Amenities"),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: _amenities.map((amenity) {
                                  final selected =
                                  _selectedAmenities.contains(amenity);
                                  return FilterChip(
                                    label: Text(amenity),
                                    selected: selected,
                                    selectedColor: AppColors.brandLight,
                                    checkmarkColor: AppColors.brand,
                                    labelStyle: TextStyle(
                                      color: selected
                                          ? AppColors.brand
                                          : Colors.black87,
                                      fontWeight: selected
                                          ? FontWeight.w600
                                          : FontWeight.normal,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                          AppRadius.pill),
                                      side: BorderSide(
                                        color: selected
                                            ? AppColors.brand
                                            : Colors.grey[300]!,
                                      ),
                                    ),
                                    onSelected: (value) {
                                      updateFilter(() {
                                        if (value) {
                                          _selectedAmenities.add(amenity);
                                        } else {
                                          _selectedAmenities.remove(amenity);
                                        }
                                      });
                                    },
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 24),
                            ],

                            // ── Nearby Me ──────────────────────
                            _sectionTitle("Location"),
                            SwitchListTile(
                              title: const Text("Show only properties near me"),
                              subtitle: const Text(
                                  "Requires location permission"),
                              value: _nearbyOnly,
                              activeColor: AppColors.brand,
                              onChanged: (value) {
                                updateFilter(() {
                                  _nearbyOnly = value;
                                });
                              },
                            ),
                            if (_nearbyOnly) ...[
                              const SizedBox(height: 8),
                              Padding(
                                padding:
                                const EdgeInsets.symmetric(horizontal: 16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "Radius: ${_radiusKm.toInt()} km",
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Slider(
                                      value: _radiusKm,
                                      min: 1,
                                      max: 20,
                                      divisions: 19,
                                      label: "${_radiusKm.toInt()} km",
                                      activeColor: AppColors.brand,
                                      inactiveColor: AppColors.brandLight,
                                      onChanged: (value) {
                                        updateFilter(() {
                                          _radiusKm = value;
                                        });
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ],

                            const SizedBox(height: 32),
                          ],
                        ),
                      ),

                      // Apply button
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 10,
                              offset: const Offset(0, -4),
                            ),
                          ],
                        ),
                        child: SafeArea(
                          child: SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton(
                              onPressed: () {
                                _applyFilters();
                                Navigator.pop(context);
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.brand,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                  BorderRadius.circular(AppRadius.md),
                                ),
                              ),
                              child: Text(
                                "Show ${_filteredProperties.length} Properties",
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  // ──────────────────────────────────────────────────────────
  // COUNTER FILTER (Bedrooms / Bathrooms)
  // ──────────────────────────────────────────────────────────

  Widget _counterFilter({
    required String label,
    required int? value,
    required ValueChanged<int?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.remove_circle_outline),
                color: AppColors.brand,
                onPressed: value != null && value > 0
                    ? () => onChanged(value - 1)
                    : null,
              ),
              Text(
                value?.toString() ?? "Any",
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.add_circle_outline),
                color: AppColors.brand,
                onPressed: () => onChanged((value ?? -1) + 1),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ──────────────────────────────────────────────────────────
  // FILTER CHIP HELPER
  // ──────────────────────────────────────────────────────────

  Widget _filterChip({
    required String label,
    IconData? icon,
    bool isActive = false,
    bool enabled = true,
    required VoidCallback onTap,
  }) {
    return Material(
      color: isActive ? AppColors.brandLight : Colors.grey[100],
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 16,
                  color: isActive ? AppColors.brand : Colors.grey[600],
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                  color: enabled
                      ? (isActive ? AppColors.brand : Colors.black87)
                      : Colors.grey[400],
                ),
              ),
              if (isActive) ...[
                const SizedBox(width: 4),
                Icon(
                  Icons.close,
                  size: 14,
                  color: AppColors.brand,
                ),
              ] else ...[
                const SizedBox(width: 4),
                Icon(
                  Icons.keyboard_arrow_down,
                  size: 16,
                  color: enabled ? Colors.grey[600] : Colors.grey[400],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ──────────────────────────────────────────────────────────
  // CLEAR BUTTON
  // ──────────────────────────────────────────────────────────

  Widget _clearButton() {
    return Material(
      color: Colors.red[50],
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: InkWell(
        onTap: () {
          _searchCtrl.clear();
          setState(() {
            _selectedCounty = null;
            _selectedTown = null;
            _selectedEstate = null;
            _selectedAmenities.clear();
            _selectedPropertyTypes.clear();
            _minBedrooms = null;
            _minBathrooms = null;
            _rentRange = RangeValues(0, _maxRent);
            _nearbyOnly = false;
            _radiusKm = 5;
            _sort = "Newest";
          });
          _applyFilters();
        },
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.clear_all,
                size: 16,
                color: Colors.red[700],
              ),
              const SizedBox(width: 4),
              Text(
                "Clear",
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.red[700],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ──────────────────────────────────────────────────────────
  // PROPERTY CARD
  // ──────────────────────────────────────────────────────────

  Widget _propertyCard(PropertyModel property) {
    return GestureDetector(
      onTap: () async {
        await Navigator.pushNamed(
          context,
          AppRoutes.propertyDetail,
          arguments: property,
        );
        _loadProperties();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 18,
              spreadRadius: 1,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Image ───────────────────────────────────────
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppRadius.lg),
              ),
              child: SizedBox(
                height: 210,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Hero(
                      tag: property.id,
                      child: property.imageUrls.isNotEmpty
                          ? Image.network(
                        property.imageUrls.first,
                        fit: BoxFit.cover,
                        frameBuilder: (
                            context,
                            child,
                            frame,
                            wasSynchronouslyLoaded,
                            ) {
                          if (wasSynchronouslyLoaded) return child;
                          return AnimatedOpacity(
                            opacity: frame == null ? 0 : 1,
                            duration: const Duration(milliseconds: 300),
                            child: child,
                          );
                        },
                        loadingBuilder: (context, child, progress) {
                          if (progress == null) return child;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            color: AppColors.surfaceAlt,
                            child: const Center(
                              child: CircularProgressIndicator(
                                color: AppColors.brand,
                              ),
                            ),
                          );
                        },
                        errorBuilder: (_, __, ___) => _placeholderImage(),
                      )
                          : _placeholderImage(),
                    ),

                    // Boosted badge
                    if (property.isBoosted)
                      Positioned(
                        left: 12,
                        top: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.accent,
                            borderRadius:
                            BorderRadius.circular(AppRadius.pill),
                          ),
                          child: const Text(
                            "BOOSTED",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ),

                    // Favourite button
                    Positioned(
                      right: 12,
                      top: 12,
                      child: CircleAvatar(
                        radius: 18,
                        backgroundColor:
                        Colors.white.withValues(alpha: .95),
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          icon: const Icon(
                            Icons.favorite_border,
                            color: Colors.red,
                            size: 20,
                          ),
                          onPressed: () {
                            // Connect favorites later.
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── Details ─────────────────────────────────────
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          property.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      if (property.isVerified)
                        const VerifiedBadge(compact: true),
                    ],
                  ),

                  const SizedBox(height: 10),

                  Text(
                    "KSh ${NumberFormat('#,##0').format(property.rent)} / month",
                    style: const TextStyle(
                      fontSize: 22,
                      color: AppColors.brand,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 10),

                  Row(
                    children: [
                      const Icon(
                        Icons.home_work_outlined,
                        size: 16,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        property.propertyTypeLabel,
                        style: AppText.bodySmall,
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 16,
                        color: AppColors.brand,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          property.locationLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.bodySmall,
                        ),
                      ),
                    ],
                  ),

                  if (property.amenities.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: property.amenities
                          .take(4)
                          .map(
                            (amenity) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.brandLight.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            border: Border.all(
                              color: AppColors.brand.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Text(
                            amenity,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppColors.brand,
                            ),
                          ),
                        ),
                      )
                          .toList(),
                    ),
                  ],

                  const SizedBox(height: 18),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () async {
                        await Navigator.pushNamed(
                          context,
                          AppRoutes.propertyDetail,
                          arguments: property,
                        );
                        _loadProperties();
                      },
                      child: const Text("View Details"),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ──────────────────────────────────────────────────────────
  // PLACEHOLDER IMAGE
  // ──────────────────────────────────────────────────────────

  Widget _placeholderImage() {
    return Container(
      color: AppColors.brandLight,
      child: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.home_work_rounded,
              size: 64,
              color: AppColors.brand,
            ),
            SizedBox(height: 12),
            Text(
              "No Photo",
              style: TextStyle(
                color: AppColors.brand,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ──────────────────────────────────────────────────────────
  // EMPTY STATE
  // ──────────────────────────────────────────────────────────

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 110,
              height: 110,
              decoration: const BoxDecoration(
                color: AppColors.brandLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.search_off_rounded,
                size: 60,
                color: AppColors.brand,
              ),
            ),

            const SizedBox(height: 24),

            const Text(
              "No properties found",
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            const Text(
              "Try changing your search keywords or filters.",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textMuted,
                height: 1.5,
              ),
            ),

            const SizedBox(height: 30),

            ElevatedButton.icon(
              onPressed: () {
                _searchCtrl.clear();
                setState(() {
                  _selectedCounty = null;
                  _selectedTown = null;
                  _selectedEstate = null;
                  _selectedAmenities.clear();
                  _selectedPropertyTypes.clear();
                  _minBedrooms = null;
                  _minBathrooms = null;
                  _rentRange = RangeValues(0, _maxRent);
                  _nearbyOnly = false;
                  _radiusKm = 5;
                  _sort = "Newest";
                });
                _applyFilters();
              },
              icon: const Icon(Icons.refresh),
              label: const Text("Clear Filters"),
            ),
          ],
        ),
      ),
    );
  }

  // ──────────────────────────────────────────────────────────
  // SECTION TITLE (utility)
  // ──────────────────────────────────────────────────────────

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────
// EXTENSION: PropertyType readable label
// ──────────────────────────────────────────────────────────

extension PropertyTypeLabel on PropertyType {
  String get label {
    switch (this) {
      case PropertyType.singleRoom:
        return 'Single Room';
      case PropertyType.bedsitter:
        return 'Bedsitter';
      case PropertyType.studio:
        return 'Studio';
      case PropertyType.oneBedroom:
        return '1 Bedroom';
      case PropertyType.twoBedroom:
        return '2 Bedroom';
      case PropertyType.threeBedroom:
        return '3 Bedroom';
      case PropertyType.threePlusBedroom:
        return '3+ Bedroom';
      case PropertyType.shop:
        return 'Shop';
      case PropertyType.office:
        return 'Office';
    }
  }
}
