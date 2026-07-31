import 'package:cloud_firestore/cloud_firestore.dart';

enum PropertyStatus { vacant, occupied }

enum PropertyType {
  singleRoom,
  bedsitter,
  studio,
  oneBedroom,
  twoBedroom,
  threeBedroom,
  threePlusBedroom,
  shop,
  office,
}

class PropertyModel {
  final String id;
  final String landlordId;
  final String landlordName;
  final String? landlordPhone;
  final String? landlordPhotoUrl;

  final String title;
  final String description;

  final double rent;
  final double deposit;

  final PropertyType propertyType;

  final int bedrooms;
  final int bathrooms;

  final String county;
  final String town;
  final String estate;
  final String? street;

  final double latitude;
  final double longitude;

  final List<String> imageUrls;
  final String? videoUrl;

  final List<String> amenities;

  final PropertyStatus status; // vacancy status (vacant / occupied)

  final bool isVerified;
  final bool isBoosted;
  final bool isFeatured;

  final DateTime? boostedUntil;

  final int viewCount;
  final int favouriteCount;

  // ─── REVIEW FIELDS ───
  final double averageRating;
  final int reviewCount;
  // ─────────────────────

  // ─── ADMIN WORKFLOW FIELDS ───
  final bool isPublished;
  final String listingStatus; // 'published' | 'under_review' | 'removed'
  // ─────────────────────────────

  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? availableFrom;

  const PropertyModel({
    required this.id,
    required this.landlordId,
    required this.landlordName,
    this.landlordPhone,
    this.landlordPhotoUrl,
    required this.title,
    required this.description,
    required this.rent,
    required this.deposit,
    required this.propertyType,
    this.bedrooms = 1,
    this.bathrooms = 1,
    required this.county,
    required this.town,
    required this.estate,
    this.street,
    required this.latitude,
    required this.longitude,
    this.imageUrls = const [],
    this.videoUrl,
    this.amenities = const [],
    this.status = PropertyStatus.vacant,
    this.isVerified = false,
    this.isBoosted = false,
    this.isFeatured = false,
    this.boostedUntil,
    this.viewCount = 0,
    this.favouriteCount = 0,
    // ─── REVIEW DEFAULTS ───
    this.averageRating = 0.0,
    this.reviewCount = 0,
    // ───────────────────────
    // ─── ADMIN WORKFLOW DEFAULTS ───
    this.isPublished = true,
    this.listingStatus = 'published',
    // ───────────────────────────────
    required this.createdAt,
    required this.updatedAt,
    this.availableFrom,
  });

  static DateTime? _toDate(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  factory PropertyModel.fromMap(Map<String, dynamic> map, String id) {
    // The backend may write 'under_review' or 'removed' into the 'status'
    // field for admin workflow. We separate that from vacancy status.
    final rawStatus = map['status'] as String?;
    final vacancyStatus = rawStatus == 'occupied'
        ? PropertyStatus.occupied
        : PropertyStatus.vacant;

    // If the backend wrote an admin status string, capture it;
    // otherwise fall back to a dedicated 'listingStatus' field or default.
    final String adminStatus;
    if (rawStatus != null &&
        (rawStatus == 'under_review' ||
            rawStatus == 'removed' ||
            rawStatus == 'published')) {
      adminStatus = rawStatus;
    } else {
      adminStatus = map['listingStatus'] as String? ?? 'published';
    }

    return PropertyModel(
      id: (map['id'] as String?)?.isNotEmpty == true
          ? map['id']
          : id,
      landlordId: map['landlordId'] ?? '',
      landlordName: map['landlordName'] ?? '',
      landlordPhone: map['landlordPhone'],
      landlordPhotoUrl: map['landlordPhotoUrl'],
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      rent: (map['rent'] as num?)?.toDouble() ?? 0,
      deposit: (map['deposit'] as num?)?.toDouble() ?? 0,
      propertyType: PropertyType.values.firstWhere(
            (e) => e.name == (map['propertyType'] ?? 'bedsitter'),
        orElse: () => PropertyType.bedsitter,
      ),
      bedrooms: (map['bedrooms'] as num?)?.toInt() ?? 1,
      bathrooms: (map['bathrooms'] as num?)?.toInt() ?? 1,
      county: map['county'] ?? '',
      town: map['town'] ?? '',
      estate: map['estate'] ?? '',
      street: map['street'],
      latitude: (map['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (map['longitude'] as num?)?.toDouble() ?? 0,
      imageUrls: List<String>.from(map['imageUrls'] ?? const []),
      videoUrl: map['videoUrl'],
      amenities: List<String>.from(map['amenities'] ?? const []),
      status: vacancyStatus,
      isVerified: map['isVerified'] ?? false,
      isBoosted: map['isBoosted'] ?? false,
      isFeatured: map['isFeatured'] ?? false,
      boostedUntil: _toDate(map['boostedUntil']),
      viewCount: (map['viewCount'] as num?)?.toInt() ?? 0,
      favouriteCount: (map['favouriteCount'] as num?)?.toInt() ?? 0,
      // ─── REVIEW PARSING ───
      averageRating: (map['averageRating'] as num?)?.toDouble() ?? 0.0,
      reviewCount: (map['reviewCount'] as num?)?.toInt() ?? 0,
      // ──────────────────────
      // ─── ADMIN WORKFLOW PARSING ───
      isPublished: map['isPublished'] ?? true,
      listingStatus: adminStatus,
      // ───────────────────────────────
      createdAt: _toDate(map['createdAt']) ?? DateTime.now(),
      updatedAt: _toDate(map['updatedAt']) ?? DateTime.now(),
      availableFrom: _toDate(map['availableFrom']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'landlordId': landlordId,
      'landlordName': landlordName,
      'landlordPhone': landlordPhone,
      'landlordPhotoUrl': landlordPhotoUrl,
      'title': title,
      'description': description,
      'rent': rent,
      'deposit': deposit,
      'propertyType': propertyType.name,
      'bedrooms': bedrooms,
      'bathrooms': bathrooms,
      'county': county,
      'town': town,
      'estate': estate,
      'street': street,
      'latitude': latitude,
      'longitude': longitude,
      'imageUrls': imageUrls,
      'videoUrl': videoUrl,
      'amenities': amenities,
      'status': status.name,
      'isVerified': isVerified,
      'isBoosted': isBoosted,
      'isFeatured': isFeatured,
      'boostedUntil':
      boostedUntil != null ? Timestamp.fromDate(boostedUntil!) : null,
      'viewCount': viewCount,
      'favouriteCount': favouriteCount,
      // ─── REVIEW SERIALIZATION ───
      'averageRating': averageRating,
      'reviewCount': reviewCount,
      // ────────────────────────────
      // ─── ADMIN WORKFLOW SERIALIZATION ───
      'isPublished': isPublished,
      'listingStatus': listingStatus,
      // ────────────────────────────────────
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'availableFrom':
      availableFrom != null ? Timestamp.fromDate(availableFrom!) : null,
    };
  }

  String get propertyTypeLabel {
    switch (propertyType) {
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

  String get locationLabel => '$estate, $town';
  String get fullLocation => '$estate, $town, $county';
  bool get isVacant => status == PropertyStatus.vacant;
  String get coverImage => imageUrls.isEmpty ? '' : imageUrls.first;

  PropertyModel copyWith({
    String? title,
    String? description,
    double? rent,
    double? deposit,
    PropertyStatus? status,
    bool? isVerified,
    bool? isBoosted,
    bool? isFeatured,
    int? favouriteCount,
    int? viewCount,
    // ─── REVIEW COPYWITH ───
    double? averageRating,
    int? reviewCount,
    // ──────────────────────
    // ─── ADMIN WORKFLOW COPYWITH ───
    bool? isPublished,
    String? listingStatus,
    // ───────────────────────────────
    String? landlordPhotoUrl,
    List<String>? imageUrls,
    List<String>? amenities,
    DateTime? updatedAt,
  }) {
    return PropertyModel(
      id: id,
      landlordId: landlordId,
      landlordName: landlordName,
      landlordPhone: landlordPhone,
      landlordPhotoUrl: landlordPhotoUrl ?? this.landlordPhotoUrl,
      title: title ?? this.title,
      description: description ?? this.description,
      rent: rent ?? this.rent,
      deposit: deposit ?? this.deposit,
      propertyType: propertyType,
      bedrooms: bedrooms,
      bathrooms: bathrooms,
      county: county,
      town: town,
      estate: estate,
      street: street,
      latitude: latitude,
      longitude: longitude,
      imageUrls: imageUrls ?? this.imageUrls,
      videoUrl: videoUrl,
      amenities: amenities ?? this.amenities,
      status: status ?? this.status,
      isVerified: isVerified ?? this.isVerified,
      isBoosted: isBoosted ?? this.isBoosted,
      isFeatured: isFeatured ?? this.isFeatured,
      boostedUntil: boostedUntil,
      viewCount: viewCount ?? this.viewCount,
      favouriteCount: favouriteCount ?? this.favouriteCount,
      // ─── REVIEW COPYWITH ───
      averageRating: averageRating ?? this.averageRating,
      reviewCount: reviewCount ?? this.reviewCount,
      // ──────────────────────
      // ─── ADMIN WORKFLOW COPYWITH ───
      isPublished: isPublished ?? this.isPublished,
      listingStatus: listingStatus ?? this.listingStatus,
      // ───────────────────────────────
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      availableFrom: availableFrom,
    );
  }
}

// ──────────────────────────────────────────────────────────
// PROPERTY FILTER
// ──────────────────────────────────────────────────────────

class PropertyFilter {
  final String? county;
  final String? town;
  final String? estate;

  final double? minRent;
  final double? maxRent;

  final List<PropertyType> propertyTypes;
  final List<String> amenities;

  final int? minBedrooms;
  final int? minBathrooms;

  final bool vacantOnly;

  final bool nearbyOnly;
  final double? latitude;
  final double? longitude;
  final double? radiusKm;

  const PropertyFilter({
    this.county,
    this.town,
    this.estate,
    this.minRent,
    this.maxRent,
    this.propertyTypes = const [],
    this.amenities = const [],
    this.minBedrooms,
    this.minBathrooms,
    this.vacantOnly = true,
    this.nearbyOnly = false,
    this.latitude,
    this.longitude,
    this.radiusKm,
  });

  PropertyFilter copyWith({
    String? county,
    String? town,
    String? estate,
    double? minRent,
    double? maxRent,
    List<PropertyType>? propertyTypes,
    List<String>? amenities,
    int? minBedrooms,
    int? minBathrooms,
    bool? vacantOnly,
    bool? nearbyOnly,
    double? latitude,
    double? longitude,
    double? radiusKm,
  }) {
    return PropertyFilter(
      county: county ?? this.county,
      town: town ?? this.town,
      estate: estate ?? this.estate,
      minRent: minRent ?? this.minRent,
      maxRent: maxRent ?? this.maxRent,
      propertyTypes: propertyTypes ?? this.propertyTypes,
      amenities: amenities ?? this.amenities,
      minBedrooms: minBedrooms ?? this.minBedrooms,
      minBathrooms: minBathrooms ?? this.minBathrooms,
      vacantOnly: vacantOnly ?? this.vacantOnly,
      nearbyOnly: nearbyOnly ?? this.nearbyOnly,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      radiusKm: radiusKm ?? this.radiusKm,
    );
  }

  PropertyFilter clear() => const PropertyFilter();
}