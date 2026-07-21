import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/app_provider.dart';

class LocationSettingsScreen extends StatefulWidget {
  const LocationSettingsScreen({super.key});

  @override
  State<LocationSettingsScreen> createState() =>
      _LocationSettingsScreenState();
}

class _LocationSettingsScreenState extends State<LocationSettingsScreen> {
  bool _detecting = false;

  Future<void> _useCurrentLocation() async {
    setState(() => _detecting = true);
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception(
            'Location permission denied. Enable it in your device settings.');
      }

      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('Please enable location services.');
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
        ),
      );

      final placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (placemarks.isEmpty) {
        throw Exception('Could not determine your location.');
      }

      final place = placemarks.first;
      final detectedCounty = _matchCounty(
          place.administrativeArea ?? place.subAdministrativeArea ?? '');

      if (!mounted) return;

      if (detectedCounty == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content:
              Text('Your area isn\'t covered yet — pick a county below.')),
        );
      } else {
        context.read<AppProvider>().setCounty(detectedCounty);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Location set to $detectedCounty'),
              backgroundColor: AppColors.brand),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _detecting = false);
    }
  }

  String? _matchCounty(String area) {
    if (area.isEmpty) return null;
    for (final county in AppStrings.counties) {
      if (area.toLowerCase().contains(county.toLowerCase()) ||
          county.toLowerCase().contains(area.toLowerCase())) {
        return county;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final currentCounty = context.watch<AppProvider>().currentCounty;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Location', style: AppText.h4),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(0.5),
          child: Container(height: 0.5, color: AppColors.border),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Listings and search results are prioritized around your selected county.',
            style: const TextStyle(
                fontSize: 13, color: AppColors.textMuted, fontFamily: 'Inter'),
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: _detecting ? null : _useCurrentLocation,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.brandLight,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Row(
                children: [
                  _detecting
                      ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: AppColors.brand),
                  )
                      : const Icon(Icons.my_location_rounded,
                      color: AppColors.brand, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _detecting
                          ? 'Detecting your location…'
                          : 'Use my current location',
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.brand,
                          fontFamily: 'Inter'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text('SELECT COUNTY',
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                  letterSpacing: 0.6,
                  fontFamily: 'Inter')),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.border, width: 0.5),
            ),
            child: Column(
              children: AppStrings.counties.map((c) {
                final selected = c == currentCounty;
                return Column(
                  children: [
                    ListTile(
                      title: Text(c,
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: selected
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              color: selected
                                  ? AppColors.brand
                                  : AppColors.textPrimary,
                              fontFamily: 'Inter')),
                      trailing: selected
                          ? const Icon(Icons.check_circle_rounded,
                          color: AppColors.brand, size: 20)
                          : null,
                      onTap: () {
                        context.read<AppProvider>().setCounty(c);
                      },
                    ),
                    if (c != AppStrings.counties.last)
                      const Divider(
                          height: 0, indent: 16, color: AppColors.border),
                  ],
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}