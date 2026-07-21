import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/kenya_locations.dart';
import '../../../core/services/app_provider.dart';
import '../../../core/services/property_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/property_model.dart';

class AddListingScreen extends StatefulWidget {
  const AddListingScreen({super.key});

  @override
  State<AddListingScreen> createState() => _AddListingScreenState();
}

class _AddListingScreenState extends State<AddListingScreen> {
  final _propertyService = PropertyService();
  final _picker = ImagePicker();
  int _step = 0;

  // When this screen is opened via AppRoutes.editListing, the existing
  // PropertyModel is passed as the route argument and stored here.
  // All form fields are pre-filled in didChangeDependencies().
  PropertyModel? _editProperty;
  bool get _isEditing => _editProperty != null;

  // Step 1 — Info
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  PropertyType _propertyType = PropertyType.oneBedroom;

  // Step 2 — Pricing
  final _rentCtrl = TextEditingController();
  final _depositCtrl = TextEditingController();

  // Step 3 — Amenities
  final Set<String> _selectedAmenities = {};

  // Step 4 — Location
  final _countyCtrl = TextEditingController(text: 'Nairobi');
  final _townCtrl = TextEditingController();
  final _estateCtrl = TextEditingController();
  final MapController _mapCtrl = MapController();

  LatLng _pinLocation = const LatLng(-1.2921, 36.8219);

  // Step 5 — Photos & Video
  final List<File> _images = [];

  File? _video;

  // Track which existing remote images have been marked for deletion (edit mode)
  final List<String> _deletedImageUrls = [];

  bool _deleteExistingVideo = false;

  bool _submitting = false;

  final List<_StepMeta> _steps = [
    _StepMeta('Property info', Icons.info_outline_rounded),
    _StepMeta('Pricing', Icons.attach_money_rounded),
    _StepMeta('Amenities', Icons.check_box_outlined),
    _StepMeta('Location', Icons.location_on_outlined),
    _StepMeta('Photos', Icons.photo_library_outlined),
  ];

  bool _prefilled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Pre-fill only once so navigating back doesn't reset the fields.
    if (_prefilled) return;
    _prefilled = true;

    final arg = ModalRoute.of(context)?.settings.arguments;
    if (arg is PropertyModel) {
      _editProperty = arg;
      _titleCtrl.text = arg.title;
      _descCtrl.text = arg.description;
      _propertyType = arg.propertyType;
      _rentCtrl.text = arg.rent.toStringAsFixed(0);
      _depositCtrl.text = arg.deposit.toStringAsFixed(0);
      _selectedAmenities.addAll(arg.amenities);
      _countyCtrl.text = arg.county;
      _townCtrl.text = arg.town;
      _estateCtrl.text = arg.estate;
      _pinLocation = LatLng(arg.latitude, arg.longitude);
      // Existing remote image URLs are shown separately; the landlord
      // can add new local images which will be appended on save.
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _rentCtrl.dispose();
    _depositCtrl.dispose();
    _countyCtrl.dispose();
    _townCtrl.dispose();
    _estateCtrl.dispose();
    super.dispose();
  }

  bool _canProceed() {
    switch (_step) {
      case 0:
        return _titleCtrl.text.trim().length >= 3 &&
            _descCtrl.text.trim().length >= 10;
      case 1:
        return _rentCtrl.text.isNotEmpty &&
            double.tryParse(_rentCtrl.text) != null;
      case 2:
        return true;
      case 3:
        final countyData = kenyaLocations[_countyCtrl.text];
        final townExists = countyData?.containsKey(_townCtrl.text) ?? false;
        final estateExists = countyData?[_townCtrl.text]?.contains(_estateCtrl.text) ?? false;
        return countyData != null && townExists && estateExists;
      case 4:
        return _images.isNotEmpty || _isEditing;
      default:
        return false;
    }
  }

  Future<void> _pickImages() async {
    final picked = await _picker.pickMultiImage(imageQuality: 75);
    if (picked.isNotEmpty) {
      setState(() {
        const maxImages = 10;

        final remaining = maxImages - _images.length;

        _images.addAll(
          picked
              .take(remaining)
              .map((x) => File(x.path)),
        );

        if (picked.length > remaining) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Maximum of 10 images allowed.'),
            ),
          );
        }
      });
    }
  }

  Future<void> _pickVideo() async {
    final picked = await _picker.pickVideo(
      source: ImageSource.gallery,
      maxDuration: const Duration(minutes: 2),
    );

    if (picked == null) return;

    _video = File(picked.path);

    setState(() {});
  }

  Future<void> _submit() async {
    if (_submitting) return;

    // In create mode a photo is required. In edit mode existing
    // remote photos are kept, so new local images are optional.
    if (!_isEditing && _images.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please upload at least one property photo.'),
        ),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final provider = context.read<AppProvider>();
      if (provider.currentUser == null) {
        throw Exception('You are not logged in.');
      }
      final uid = provider.currentUser!.uid;
      final name = provider.currentUser!.fullName;
      final phone = provider.currentUser!.phone;
      final storageService = StorageService();

      if (_isEditing) {
        // ── UPDATE existing listing ───────────────────────
        final id = _editProperty!.id;

        // Delete removed images from Cloudinary/Storage
        for (final url in _deletedImageUrls) {
          await storageService.deleteFile(url);
        }

        // Start with existing URLs, minus any marked for deletion
        List<String> imageUrls = _editProperty!.imageUrls
            .where((url) => !_deletedImageUrls.contains(url))
            .toList();

        if (_images.isNotEmpty) {
          final imagesToUpload = _images.map((x) => File(x.path)).toList();
          final newUrls = await storageService.uploadPropertyImages(
            propertyId: id,
            images: imagesToUpload,
          );
          imageUrls.addAll(newUrls);
        }

        // Delete old video if replaced or removed
        if ((_deleteExistingVideo || _video != null) &&
            _editProperty!.videoUrl != null) {
          await storageService.deleteFile(_editProperty!.videoUrl!);
        }

        String? videoUrl = _deleteExistingVideo ? null : _editProperty!.videoUrl;

        if (_video != null) {
          videoUrl = await storageService.uploadPropertyVideo(
            propertyId: id,
            video: _video!,
          );
        }

        await _propertyService.updateProperty(id, {
          'title': _titleCtrl.text.trim(),
          'landlordPhotoUrl': provider.currentUser?.photoUrl,
          'description': _descCtrl.text.trim(),
          'rent': double.tryParse(_rentCtrl.text.trim()) ?? _editProperty!.rent,
          'deposit': double.tryParse(_depositCtrl.text.trim()) ??
              _editProperty!.deposit,
          'propertyType': _propertyType.name,
          'county': _countyCtrl.text.trim(),
          'town': _townCtrl.text.trim(),
          'estate': _estateCtrl.text.trim(),
          'latitude': _pinLocation.latitude,
          'longitude': _pinLocation.longitude,
          'amenities': _selectedAmenities.toList(),
          'imageUrls': imageUrls,
          'videoUrl': videoUrl,
        });

        if (!mounted) return;
        setState(() => _submitting = false);
        _showUpdateSuccess();
      } else {
        // ── CREATE new listing ────────────────────────────
        final property = PropertyModel(
          id: '',
          landlordId: uid,
          landlordName: name,
          landlordPhone: phone,
          landlordPhotoUrl: provider.currentUser?.photoUrl,
          title: _titleCtrl.text.trim(),
          description: _descCtrl.text.trim(),
          rent: double.tryParse(_rentCtrl.text.trim()) ?? 0,
          deposit: double.tryParse(_depositCtrl.text.trim()) ??
              (double.tryParse(_rentCtrl.text.trim()) ?? 0),
          propertyType: _propertyType,
          county: _countyCtrl.text.trim(),
          town: _townCtrl.text.trim(),
          estate: _estateCtrl.text.trim(),
          latitude: _pinLocation.latitude,
          longitude: _pinLocation.longitude,
          amenities: _selectedAmenities.toList(),
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        final id = await _propertyService.createProperty(property);

        List<String> imageUrls = [];

        if (_images.isNotEmpty) {
          imageUrls = await storageService.uploadPropertyImages(
            propertyId: id,
            images: _images,
          );
        }

        String? videoUrl;

        if (_video != null) {
          videoUrl = await storageService.uploadPropertyVideo(
            propertyId: id,
            video: _video!,
          );
        }

        await _propertyService.updateProperty(id, {
          'imageUrls': imageUrls,
          'videoUrl': videoUrl,
        });

        if (!mounted) return;
        setState(() => _submitting = false);
        _showSuccess();
      }
    } catch (e) {
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to save listing.\n${e.toString()}'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  // Shown after a successful edit save
  void _showUpdateSuccess() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.successLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_rounded,
                  size: 36, color: AppColors.success),
            ),
            const SizedBox(height: 20),
            const Text('Listing updated!', style: AppText.h3,
                textAlign: TextAlign.center),
            const SizedBox(height: 8),
            const Text(
              'Your changes are now live for tenants to see.',
              style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textMuted,
                  fontFamily: 'Inter',
                  height: 1.5),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop(); // close dialog
                Navigator.of(context).pop(); // back to dashboard
              },
              child: const Text('Back to dashboard'),
            ),
          ],
        ),
      ),
    );
  }

  void _showSuccess() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.successLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_rounded,
                  size: 36, color: AppColors.success),
            ),
            const SizedBox(height: 20),
            const Text('Listing published!', style: AppText.h3,
                textAlign: TextAlign.center),
            const SizedBox(height: 8),
            const Text(
              'Your property is now live. Tenants can find and contact you.',
              style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textMuted,
                  fontFamily: 'Inter',
                  height: 1.5),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context)
                    .pushReplacementNamed(AppRoutes.landlordDashboard);
              },
              child: const Text('Go to dashboard'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: _step > 0
              ? () => setState(() => _step--)
              : () => Navigator.pop(context),
        ),
        title: Text(
          _isEditing
              ? 'Edit: ${_steps[_step].title}'
              : _steps[_step].title,
          style: AppText.h4,
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: (_step + 1) / _steps.length,
            backgroundColor: AppColors.border,
            color: AppColors.brand,
            minHeight: 3,
          ),
        ),
      ),
      body: Column(
        children: [
          // Step indicators
          Container(
            color: AppColors.white,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Row(
              children: List.generate(_steps.length, (i) {
                final done = i < _step;
                final active = i == _step;
                return Expanded(
                  child: Row(
                    children: [
                      Column(
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: done
                                  ? AppColors.success
                                  : active
                                  ? AppColors.brand
                                  : AppColors.surfaceAlt,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: done
                                    ? AppColors.success
                                    : active
                                    ? AppColors.brand
                                    : AppColors.border,
                              ),
                            ),
                            child: Icon(
                              done ? Icons.check_rounded : _steps[i].icon,
                              size: 14,
                              color: done || active
                                  ? Colors.white
                                  : AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _steps[i].title,
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w500,
                              color: active
                                  ? AppColors.brand
                                  : done
                                  ? AppColors.success
                                  : AppColors.textMuted,
                              fontFamily: 'Inter',
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                      if (i < _steps.length - 1)
                        Expanded(
                          child: Container(
                            height: 1.5,
                            margin: const EdgeInsets.only(bottom: 18),
                            color: done ? AppColors.success : AppColors.border,
                          ),
                        ),
                    ],
                  ),
                );
              }),
            ),
          ),
          // Step content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: _buildStep(),
            ),
          ),
          // Bottom CTA
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            decoration: const BoxDecoration(
              color: AppColors.white,
              border:
              Border(top: BorderSide(color: AppColors.border, width: 0.5)),
            ),
            child: Row(
              children: [
                if (_step > 0)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => setState(() => _step--),
                      child: const Text('Back'),
                    ),
                  ),
                if (_step > 0) const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _canProceed()
                        ? () {
                      if (_step < _steps.length - 1) {
                        setState(() => _step++);
                      } else {
                        _submit();
                      }
                    }
                        : null,
                    child: _submitting
                        ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                        : Text(_step == _steps.length - 1
                        ? (_isEditing ? 'Save changes' : 'Publish listing')
                        : 'Next'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep() {
    switch (_step) {
      case 0:
        return _buildStep1();
      case 1:
        return _buildStep2();
      case 2:
        return _buildStep3();
      case 3:
        return _buildStep4();
      case 4:
        return _buildStep5();
      default:
        return const SizedBox();
    }
  }

  // ── Step 1: Property info ─────────────────────────────────
  Widget _buildStep1() {
    final types = [
      (PropertyType.singleRoom, 'Single Room', Icons.single_bed_outlined),
      (PropertyType.bedsitter, 'Bedsitter', Icons.door_front_door_outlined),
      (PropertyType.studio, 'Studio', Icons.apartment_outlined),
      (PropertyType.oneBedroom, '1 Bedroom', Icons.bed_outlined),
      (PropertyType.twoBedroom, '2 Bedroom', Icons.weekend_outlined),
      (PropertyType.threeBedroom, '3 Bedroom', Icons.home_outlined),
      (PropertyType.shop, 'Shop', Icons.store_outlined),
      (PropertyType.office, 'Office', Icons.business_center_outlined),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel('Property type'),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 2.8,
          children: types.map((t) {
            final active = _propertyType == t.$1;
            return GestureDetector(
              onTap: () => setState(() => _propertyType = t.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                decoration: BoxDecoration(
                  color: active ? AppColors.brand : AppColors.white,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: Border.all(
                    color: active ? AppColors.brand : AppColors.border,
                    width: active ? 1.5 : 0.5,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(t.$3,
                        size: 16,
                        color: active ? Colors.white : AppColors.textSecondary),
                    const SizedBox(width: 6),
                    Text(t.$2,
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: active ? Colors.white : AppColors.textSecondary,
                            fontFamily: 'Inter')),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 20),
        _sectionLabel('Listing title'),
        const SizedBox(height: 8),
        TextField(
          controller: _titleCtrl,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
              hintText: 'e.g. Spacious 1-bedroom near Zimmerman stage'),
        ),
        const SizedBox(height: 16),
        _sectionLabel('Description'),
        const SizedBox(height: 8),
        TextField(
          controller: _descCtrl,
          maxLines: 5,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            hintText:
            'Describe the property: floor, condition, nearby landmarks, house rules...',
          ),
        ),
      ],
    );
  }

  // ── Step 2: Pricing ───────────────────────────────────────
  Widget _buildStep2() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.brandLight,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Row(
            children: const [
              Icon(Icons.info_outline_rounded, size: 18, color: AppColors.brand),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'All prices in Kenyan Shillings (KSh). Tenants see your exact amounts.',
                  style: TextStyle(
                      fontSize: 12,
                      color: AppColors.brand,
                      fontFamily: 'Inter',
                      height: 1.4),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _sectionLabel('Monthly rent (KSh)'),
        const SizedBox(height: 8),
        TextField(
          controller: _rentCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
          ],
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            hintText: 'e.g. 12000',
            prefixText: 'KSh ',
            prefixStyle: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
                fontFamily: 'Inter'),
          ),
        ),
        const SizedBox(height: 20),
        _sectionLabel('Security deposit (KSh)'),
        const SizedBox(height: 8),
        TextField(
          controller: _depositCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
          ],
          decoration: InputDecoration(
            hintText: _rentCtrl.text.isNotEmpty
                ? 'e.g. ${_rentCtrl.text} (usually 1 month rent)'
                : 'e.g. 12000',
            prefixText: 'KSh ',
            prefixStyle: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
                fontFamily: 'Inter'),
          ),
        ),
        const SizedBox(height: 24),
        _sectionLabel('Quick price hints'),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: ['5,000', '7,500', '10,000', '12,000', '15,000', '20,000']
              .map((p) => GestureDetector(
            onTap: () {
              final val = p.replaceAll(',', '');
              setState(() {
                _rentCtrl.text = val;
                if (_depositCtrl.text.isEmpty) {
                  _depositCtrl.text = val;
                }
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(color: AppColors.border),
              ),
              child: Text('KSh $p',
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                      fontFamily: 'Inter')),
            ),
          ))
              .toList(),
        ),
      ],
    );
  }

  // ── Step 3: Amenities ─────────────────────────────────────
  Widget _buildStep3() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Select all amenities that apply. These show on your listing card.',
          style: TextStyle(
              fontSize: 13,
              color: AppColors.textMuted,
              fontFamily: 'Inter',
              height: 1.5),
        ),
        const SizedBox(height: 20),
        ...AppStrings.amenities.map((a) {
          final selected = _selectedAmenities.contains(a);
          return GestureDetector(
            onTap: () {
              setState(() {
                if (selected) {
                  _selectedAmenities.remove(a);
                } else {
                  _selectedAmenities.add(a);
                }
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                color: selected ? AppColors.brandLight : AppColors.white,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: selected ? AppColors.brand : AppColors.border,
                  width: selected ? 1.5 : 0.5,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.brand
                          : AppColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Icon(
                      _amenityIcon(a),
                      size: 18,
                      color: selected ? Colors.white : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(a,
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: selected
                                ? AppColors.brand
                                : AppColors.textPrimary,
                            fontFamily: 'Inter')),
                  ),
                  if (selected)
                    const Icon(Icons.check_circle_rounded,
                        color: AppColors.brand, size: 20),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  // ── Step 4: Location ──────────────────────────────────────
  Widget _buildStep4() {
    // Get available towns based on selected county
    final selectedCountyData = kenyaLocations[_countyCtrl.text] ?? {};
    final availableTowns = selectedCountyData.keys.toList()..sort();

    // Get available estates based on selected town
    final availableEstates = selectedCountyData[_townCtrl.text] ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel('County'),
        const SizedBox(height: 8),
        // County Dropdown
        Container(
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            border: Border.all(color: AppColors.border, width: 0.5),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButtonFormField<String>(
              value: kenyaLocations.containsKey(_countyCtrl.text) ? _countyCtrl.text : null,
              isExpanded: true,
              hint: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14),
                child: Text('Select county', style: TextStyle(color: AppColors.textMuted, fontFamily: 'Inter')),
              ),
              decoration: const InputDecoration(
                contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                border: InputBorder.none,
              ),
              icon: const Padding(
                padding: EdgeInsets.only(right: 14),
                child: Icon(Icons.arrow_drop_down, color: AppColors.textSecondary),
              ),
              items: (kenyaLocations.keys.toList()..sort()).map((county) {
                return DropdownMenuItem<String>(
                  value: county,
                  child: Text(county, style: const TextStyle(fontFamily: 'Inter', fontSize: 14)),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _countyCtrl.text = value;
                    _townCtrl.clear();
                    _estateCtrl.clear();
                  });
                }
              },
            ),
          ),
        ),
        const SizedBox(height: 16),
        _sectionLabel('Town / Sub-county'),
        const SizedBox(height: 8),
        // Town Dropdown
        Container(
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            border: Border.all(
              color: availableTowns.isNotEmpty ? AppColors.border : AppColors.border.withOpacity(0.5),
              width: 0.5,
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButtonFormField<String>(
              value: availableTowns.contains(_townCtrl.text) ? _townCtrl.text : null,
              isExpanded: true,
              hint: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Text(
                  availableTowns.isNotEmpty ? 'Select town' : 'Select a county first',
                  style: const TextStyle(color: AppColors.textMuted, fontFamily: 'Inter'),
                ),
              ),
              decoration: const InputDecoration(
                contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                border: InputBorder.none,
              ),
              icon: Padding(
                padding: const EdgeInsets.only(right: 14),
                child: Icon(
                  Icons.arrow_drop_down,
                  color: availableTowns.isNotEmpty ? AppColors.textSecondary : AppColors.textMuted,
                ),
              ),
              items: availableTowns.map((town) {
                return DropdownMenuItem<String>(
                  value: town,
                  child: Text(town, style: const TextStyle(fontFamily: 'Inter', fontSize: 14)),
                );
              }).toList(),
              onChanged: availableTowns.isNotEmpty
                  ? (value) {
                if (value != null) {
                  setState(() {
                    _townCtrl.text = value;
                    _estateCtrl.clear();
                  });
                }
              }
                  : null,
            ),
          ),
        ),
        const SizedBox(height: 16),
        _sectionLabel('Estate / Neighbourhood'),
        const SizedBox(height: 8),
        // Estate Dropdown
        Container(
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            border: Border.all(
              color: availableEstates.isNotEmpty ? AppColors.border : AppColors.border.withOpacity(0.5),
              width: 0.5,
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButtonFormField<String>(
              value: availableEstates.contains(_estateCtrl.text) ? _estateCtrl.text : null,
              isExpanded: true,
              hint: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Text(
                  availableEstates.isNotEmpty ? 'Select estate' : 'Select a town first',
                  style: const TextStyle(color: AppColors.textMuted, fontFamily: 'Inter'),
                ),
              ),
              decoration: const InputDecoration(
                contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                border: InputBorder.none,
              ),
              icon: Padding(
                padding: const EdgeInsets.only(right: 14),
                child: Icon(
                  Icons.arrow_drop_down,
                  color: availableEstates.isNotEmpty ? AppColors.textSecondary : AppColors.textMuted,
                ),
              ),
              items: availableEstates.map((estate) {
                return DropdownMenuItem<String>(
                  value: estate,
                  child: Text(estate, style: const TextStyle(fontFamily: 'Inter', fontSize: 14)),
                );
              }).toList(),
              onChanged: availableEstates.isNotEmpty
                  ? (value) {
                if (value != null) {
                  setState(() {
                    _estateCtrl.text = value;
                  });
                }
              }
                  : null,
            ),
          ),
        ),
        const SizedBox(height: 8),
        // Estate quick-suggestion chips
        if (_estateCtrl.text.isEmpty && availableEstates.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: availableEstates
                .take(8)
                .map((e) => GestureDetector(
              onTap: () => setState(() => _estateCtrl.text = e),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(e,
                    style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        fontFamily: 'Inter')),
              ),
            ))
                .toList(),
          ),
        const SizedBox(height: 20),
        _sectionLabel('Drop a pin on the map'),
        const SizedBox(height: 10),
        Container(
          height: 200,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.border, width: 0.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: FlutterMap(
            mapController: _mapCtrl,
            options: MapOptions(
              initialCenter: _pinLocation,
              initialZoom: 15,
              onTap: (tapPosition, point) {
                setState(() {
                  _pinLocation = point;
                });
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.readyrentals.app',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: _pinLocation,
                    width: 50,
                    height: 50,
                    child: const Icon(
                      Icons.location_pin,
                      color: Colors.red,
                      size: 42,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Lat: ${_pinLocation.latitude.toStringAsFixed(4)}, '
              'Lng: ${_pinLocation.longitude.toStringAsFixed(4)}',
          style: const TextStyle(
              fontSize: 11,
              color: AppColors.textMuted,
              fontFamily: 'Inter'),
        ),
      ],
    );
  }

  // ── Step 5: Photos ────────────────────────────────────────
  Widget _buildStep5() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.accentLight,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Row(
            children: const [
              Icon(Icons.star_rounded, size: 18, color: AppColors.accent),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Listings with 4+ photos get 3× more views. Add your best shots!',
                  style: TextStyle(
                      fontSize: 12,
                      color: AppColors.warning,
                      fontFamily: 'Inter',
                      height: 1.4),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // ── Existing remote images (edit mode only) ────────
        if (_isEditing && _editProperty!.imageUrls.isNotEmpty) ...[
          Row(
            children: [
              const Text(
                'Current photos',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                    fontFamily: 'Inter'),
              ),
              const Spacer(),
              if (_deletedImageUrls.isNotEmpty)
                Text(
                  '${_deletedImageUrls.length} marked for deletion',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.danger,
                    fontFamily: 'Inter',
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemCount: _editProperty!.imageUrls.length,
            itemBuilder: (_, i) {
              final url = _editProperty!.imageUrls[i];
              final isDeleted = _deletedImageUrls.contains(url);
              return Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: Image.network(
                      url,
                      fit: BoxFit.cover,
                      color: isDeleted ? Colors.black.withOpacity(0.5) : null,
                      colorBlendMode: isDeleted ? BlendMode.darken : null,
                      errorBuilder: (_, __, ___) => Container(
                        color: AppColors.surfaceAlt,
                        child: const Icon(Icons.broken_image_outlined,
                            color: AppColors.textMuted),
                      ),
                    ),
                  ),
                  if (isDeleted)
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.4),
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.delete_outline,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                    ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          if (isDeleted) {
                            _deletedImageUrls.remove(url);
                          } else {
                            _deletedImageUrls.add(url);
                          }
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: isDeleted ? AppColors.success : Colors.red,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isDeleted ? Icons.undo_rounded : Icons.close,
                          color: Colors.white,
                          size: 14,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          const Text(
            'Add more photos (optional)',
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
                fontFamily: 'Inter'),
          ),
          const SizedBox(height: 8),
        ],

        // ── Existing video (edit mode only) ──────────────
        if (_isEditing &&
            _editProperty!.videoUrl != null &&
            _editProperty!.videoUrl!.isNotEmpty &&
            !_deleteExistingVideo) ...[
          const SizedBox(height: 18),
          Row(
            children: [
              const Text(
                'Current video',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'Inter',
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () {
                  setState(() => _deleteExistingVideo = true);
                },
                icon: const Icon(Icons.delete_outline, size: 16, color: AppColors.danger),
                label: const Text(
                  'Remove',
                  style: TextStyle(color: AppColors.danger, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            height: 220,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.black12,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.videocam,
              size: 60,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Show undo option if video was marked for deletion
        if (_isEditing && _deleteExistingVideo) ...[
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.danger.withOpacity(0.08),
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.danger.withOpacity(0.2)),
            ),
            child: Row(
              children: [
                const Icon(Icons.videocam_off_outlined, color: AppColors.danger, size: 20),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Video will be removed on save',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.danger,
                      fontFamily: 'Inter',
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () {
                    setState(() => _deleteExistingVideo = false);
                  },
                  icon: const Icon(Icons.undo_rounded, size: 16),
                  label: const Text('Undo', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        const SizedBox(height: 20),

        //────────────────────────────────────────────
        // Local images
        //────────────────────────────────────────────
        const Text(
          'Property photos',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            fontFamily: 'Inter',
          ),
        ),
        const SizedBox(height: 10),
        if (_images.isEmpty)
          GestureDetector(
            onTap: _pickImages,
            child: Container(
              height: 150,
              decoration: BoxDecoration(
                color: AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(color: AppColors.border),
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.add_photo_alternate_outlined,
                    size: 44,
                    color: AppColors.brand,
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Add Photos',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.brand,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text('Maximum 10'),
                ],
              ),
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemCount: _images.length + 1,
            itemBuilder: (_, i) {
              if (i == _images.length) {
                return GestureDetector(
                  onTap: _pickImages,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      color: AppColors.surfaceAlt,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Icon(
                      Icons.add,
                      color: AppColors.brand,
                    ),
                  ),
                );
              }
              return Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: Image.file(
                      _images[i],
                      fit: BoxFit.cover,
                    ),
                  ),
                  Positioned(
                    top: 5,
                    right: 5,
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          _images.removeAt(i);
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.close,
                          color: Colors.white,
                          size: 14,
                        ),
                      ),
                    ),
                  ),
                  if (i == 0)
                    Positioned(
                      left: 5,
                      bottom: 5,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.brand,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: const Text(
                          'Cover',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),

        const SizedBox(height: 28),

        //────────────────────────────────────────────
        // VIDEO
        //────────────────────────────────────────────
        const Text(
          'Property video (optional)',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            fontFamily: 'Inter',
          ),
        ),
        const SizedBox(height: 8),
        if (_video == null)
          GestureDetector(
            onTap: _pickVideo,
            child: Container(
              height: 180,
              decoration: BoxDecoration(
                color: AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(
                  color: AppColors.border,
                ),
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.video_library_outlined,
                    size: 50,
                    color: AppColors.brand,
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Upload Property Video',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Maximum 2 minutes',
                  ),
                ],
              ),
            ),
          )
        else
          Column(
            children: [
              Container(
                height: 220,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                alignment: Alignment.center,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.videocam,
                      size: 60,
                      color: Colors.white54,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Video selected: ${_video!.path.split('/').last}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.refresh),
                      label: const Text("Replace"),
                      onPressed: _pickVideo,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.delete),
                      label: const Text("Remove"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                      ),
                      onPressed: () {
                        _video = null;
                        setState(() {});
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),

        const SizedBox(height: 20),
        const Text(
          '💡 Tips for great photos:',
          style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
              fontFamily: 'Inter'),
        ),
        const SizedBox(height: 8),
        ...[
          'Take photos in daylight',
          'Show entrance, living area, kitchen, bathroom',
          'Avoid cluttered or dark shots',
          'First photo becomes the cover image',
        ].map((tip) => Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(
            children: [
              const Icon(Icons.check_circle_outline_rounded,
                  size: 14, color: AppColors.brand),
              const SizedBox(width: 8),
              Text(
                tip,
                style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                    fontFamily: 'Inter'),
              ),
            ],
          ),
        )),

        // ── Video recording note ─────────────────────────
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.infoLight,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Row(
            children: const [
              Icon(Icons.info_outline, size: 18, color: AppColors.info),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'A short walkthrough video increases inquiries by 40%. Keep it under 2 minutes.',
                  style: TextStyle(
                      fontSize: 12,
                      color: AppColors.info,
                      fontFamily: 'Inter',
                      height: 1.4),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _sectionLabel(String text) => Text(text,
      style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.textSecondary,
          fontFamily: 'Inter'));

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
      'Garden': Icons.park_outlined,
      'Servant quarter': Icons.cottage_outlined,
    };
    return map[a] ?? Icons.check_circle_outline;
  }
}

class _StepMeta {
  final String title;
  final IconData icon;
  const _StepMeta(this.title, this.icon);
}