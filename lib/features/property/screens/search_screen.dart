import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/property_service.dart';
import '../../../models/property_model.dart';
import '../../../widgets/common_widgets.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _searchCtrl = TextEditingController();
  final _propertyService = PropertyService();
  final _focusNode = FocusNode();

  List<PropertyModel> _results = [];
  bool _loading = false;
  bool _searched = false;
  PropertyFilter _filter = const PropertyFilter();
  PropertyType? _quickType;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _focusNode.requestFocus());
    _runSearch();
  }

  Future<void> _runSearch() async {
    setState(() => _loading = true);
    try {
      final results = await _propertyService.searchProperties(
        filter: _filter.copyWith(
          propertyTypes: _quickType != null ? [_quickType!] : _filter.propertyTypes,
        ),
        query: _searchCtrl.text.trim(),
      );
      setState(() {
        _results = results;
        _loading = false;
        _searched = true;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  void _openFilters() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _FiltersSheet(
        current: _filter,
        onApply: (f) {
          setState(() => _filter = f);
          _runSearch();
        },
      ),
    );
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar
            Container(
              color: AppColors.white,
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                        onPressed: () => Navigator.pop(context),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _searchCtrl,
                          focusNode: _focusNode,
                          decoration: InputDecoration(
                            hintText: 'Zimmerman, Roysambu, Kasarani...',
                            prefixIcon: const Icon(Icons.search_rounded,
                                color: AppColors.brand, size: 20),
                            suffixIcon: _searchCtrl.text.isNotEmpty
                                ? IconButton(
                              icon: const Icon(Icons.close, size: 18),
                              onPressed: () {
                                _searchCtrl.clear();
                                _runSearch();
                              },
                            )
                                : null,
                            filled: true,
                            fillColor: AppColors.surfaceAlt,
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(AppRadius.pill),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          onSubmitted: (_) => _runSearch(),
                          onChanged: (v) {
                            setState(() {});
                            if (v.isEmpty) _runSearch();
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: _openFilters,
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: _hasFilters
                                ? AppColors.brand
                                : AppColors.surfaceAlt,
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                          ),
                          child: Icon(
                            Icons.tune_rounded,
                            size: 20,
                            color: _hasFilters
                                ? Colors.white
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Quick type chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        _qChip(null, 'All'),
                        _qChip(PropertyType.bedsitter, 'Bedsitter'),
                        _qChip(PropertyType.oneBedroom, '1 Bed'),
                        _qChip(PropertyType.twoBedroom, '2 Bed'),
                        _qChip(PropertyType.studio, 'Studio'),
                        _qChip(PropertyType.singleRoom, 'Single Room'),
                        _qChip(PropertyType.shop, 'Shop'),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Results header
            if (_searched)
              Container(
                color: AppColors.bg,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Row(
                  children: [
                    Text(
                      _loading
                          ? 'Searching...'
                          : '${_results.length} result${_results.length != 1 ? 's' : ''}',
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
                                size: 13, color: AppColors.brand),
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
              ),

            const SizedBox(height: 8),

            // Results list
            Expanded(
              child: _loading
                  ? ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: 3,
                itemBuilder: (_, __) => const PropertyCardShimmer(),
              )
                  : _results.isEmpty && _searched
                  ? EmptyState(
                icon: Icons.search_off_outlined,
                title: 'No results found',
                message:
                'Try a different estate, town, or adjust your filters.',
                actionLabel: 'Clear filters',
                onAction: () {
                  setState(() {
                    _filter = const PropertyFilter();
                    _quickType = null;
                  });
                  _runSearch();
                },
              )
                  : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                itemCount: _results.length,
                itemBuilder: (context, i) {
                  final p = _results[i];
                  return PropertyCard(
                    property: p,
                    onTap: () => Navigator.pushNamed(
                      context,
                      AppRoutes.propertyDetail,
                      arguments: p,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool get _hasFilters =>
      _filter.minRent != null ||
          _filter.maxRent != null ||
          _filter.propertyTypes.isNotEmpty ||
          _filter.county != null ||
          _filter.estate != null;

  Widget _qChip(PropertyType? type, String label) {
    final active = _quickType == type;
    return GestureDetector(
      onTap: () {
        setState(() => _quickType = type);
        _runSearch();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: active ? AppColors.brand : AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(
              color: active ? AppColors.brand : AppColors.border, width: 0.5),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: active ? Colors.white : AppColors.textSecondary,
                fontFamily: 'Inter')),
      ),
    );
  }
}

// ── Filters bottom sheet ───────────────────────────────────
class _FiltersSheet extends StatefulWidget {
  final PropertyFilter current;
  final Function(PropertyFilter) onApply;

  const _FiltersSheet({required this.current, required this.onApply});

  @override
  State<_FiltersSheet> createState() => _FiltersSheetState();
}

class _FiltersSheetState extends State<_FiltersSheet> {
  late PropertyFilter _filter;
  final _minCtrl = TextEditingController();
  final _maxCtrl = TextEditingController();
  String? _county;

  static const _types = [
    PropertyType.singleRoom, PropertyType.bedsitter, PropertyType.studio,
    PropertyType.oneBedroom, PropertyType.twoBedroom, PropertyType.threeBedroom,
    PropertyType.shop, PropertyType.office,
  ];
  static const _typeLabels = [
    'Single Room', 'Bedsitter', 'Studio',
    '1 Bedroom', '2 Bedroom', '3 Bedroom',
    'Shop', 'Office',
  ];

  @override
  void initState() {
    super.initState();
    _filter = widget.current;
    if (_filter.minRent != null) _minCtrl.text = _filter.minRent!.toInt().toString();
    if (_filter.maxRent != null) _maxCtrl.text = _filter.maxRent!.toInt().toString();
    _county = _filter.county;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom),
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12, bottom: 16),
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('Filters', style: AppText.h3),
                      const Spacer(),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _filter = const PropertyFilter();
                            _minCtrl.clear();
                            _maxCtrl.clear();
                            _county = null;
                          });
                        },
                        child: const Text('Reset all',
                            style: TextStyle(color: AppColors.danger, fontSize: 13)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _sectionLabel('Price range (KSh/month)'),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _minCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              hintText: 'Min', prefixText: 'KSh '),
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: Text('—',
                            style: TextStyle(color: AppColors.textMuted)),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _maxCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              hintText: 'Max', prefixText: 'KSh '),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  _sectionLabel('Property type'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: List.generate(_types.length, (i) {
                      final active = _filter.propertyTypes.contains(_types[i]);
                      return GestureDetector(
                        onTap: () {
                          final types = List<PropertyType>.from(_filter.propertyTypes);
                          if (active) { types.remove(_types[i]); }
                          else { types.add(_types[i]); }
                          setState(() => _filter = _filter.copyWith(propertyTypes: types));
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 9),
                          decoration: BoxDecoration(
                            color: active ? AppColors.brand : AppColors.surfaceAlt,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            border: Border.all(
                              color: active ? AppColors.brand : AppColors.border,
                            ),
                          ),
                          child: Text(_typeLabels[i],
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: active ? Colors.white : AppColors.textSecondary,
                                  fontFamily: 'Inter')),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 24),
                  _sectionLabel('County'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: AppStrings.counties.map((c) {
                      final active = _county == c;
                      return GestureDetector(
                        onTap: () => setState(
                                () => _county = active ? null : c),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 9),
                          decoration: BoxDecoration(
                            color: active ? AppColors.brand : AppColors.surfaceAlt,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            border: Border.all(
                              color: active ? AppColors.brand : AppColors.border,
                            ),
                          ),
                          child: Text(c,
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: active ? Colors.white : AppColors.textSecondary,
                                  fontFamily: 'Inter')),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: ElevatedButton(
              onPressed: () {
                final applied = _filter.copyWith(
                  minRent: _minCtrl.text.isNotEmpty
                      ? double.tryParse(_minCtrl.text)
                      : null,
                  maxRent: _maxCtrl.text.isNotEmpty
                      ? double.tryParse(_maxCtrl.text)
                      : null,
                  county: _county,
                );
                widget.onApply(applied);
                Navigator.pop(context);
              },
              child: const Text('Apply filters'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text) => Text(text,
      style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.textSecondary,
          fontFamily: 'Inter'));
}