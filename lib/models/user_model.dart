import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole {
  tenant,
  landlord,
  admin,
}

class UserModel {
  final String uid;
  final String fullName;
  final String phone;
  final String email;
  final UserRole role;
  final bool isVerified;
  final bool isOnline;
  final String? photoUrl;
  final String? nationalId;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? lastSeen;
  final Map<String, bool> notificationPrefs;

  // ─── LANDLORD REPUTATION FIELDS ───
  final double averageRating;
  final int reviewCount;
  // ──────────────────────────────────

  static const Map<String, bool> defaultNotificationPrefs = {
    'chatMessages': true,
    'newListings': true,
    'viewingReminders': true,
    'priceDrops': false,
  };

  const UserModel({
    required this.uid,
    required this.fullName,
    required this.phone,
    required this.email,
    required this.role,
    required this.createdAt,
    this.isVerified = false,
    this.isOnline = false,
    this.photoUrl,
    this.nationalId,
    this.updatedAt,
    this.lastSeen,
    this.notificationPrefs = defaultNotificationPrefs,
    // ─── DEFAULTS ───
    this.averageRating = 0.0,
    this.reviewCount = 0,
    // ───────────────
  });

  factory UserModel.fromMap(Map<String, dynamic> map, String uid) {
    return UserModel(
      uid: map['uid'] ?? uid,
      fullName: map['fullName'] ?? '',
      phone: map['phone'] ?? '',
      email: map['email'] ?? '',
      role: UserRole.values.firstWhere(
            (r) => r.name == (map['role'] ?? 'tenant'),
        orElse: () => UserRole.tenant,
      ),
      isVerified: map['isVerified'] ?? false,
      isOnline: map['isOnline'] ?? false,
      photoUrl: map['photoUrl'] as String?,
      nationalId: map['nationalId'],
      createdAt: _toDateTime(map['createdAt']) ?? DateTime.now(),
      updatedAt: _toDateTime(map['updatedAt']),
      lastSeen: _toDateTime(map['lastSeen']),
      notificationPrefs: map['notificationPrefs'] != null
          ? Map<String, bool>.from(map['notificationPrefs'])
          : defaultNotificationPrefs,
      // ─── PARSE REPUTATION ───
      averageRating: (map['averageRating'] as num?)?.toDouble() ?? 0.0,
      reviewCount: (map['reviewCount'] as num?)?.toInt() ?? 0,
      // ────────────────────────
    );
  }

  static DateTime? _toDateTime(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'fullName': fullName,
      'phone': phone,
      'email': email,
      'role': role.name,
      'isVerified': isVerified,
      'isOnline': isOnline,
      'photoUrl': photoUrl,
      'nationalId': nationalId,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
      'lastSeen': lastSeen != null ? Timestamp.fromDate(lastSeen!) : null,
      'notificationPrefs': notificationPrefs,
      // ─── SERIALIZE REPUTATION ───
      'averageRating': averageRating,
      'reviewCount': reviewCount,
      // ────────────────────────────
    };
  }

  UserModel copyWith({
    String? fullName,
    String? phone,
    String? email,
    UserRole? role,
    bool? isVerified,
    bool? isOnline,
    String? photoUrl,
    String? nationalId,
    DateTime? updatedAt,
    DateTime? lastSeen,
    Map<String, bool>? notificationPrefs,
    // ─── REPUTATION COPYWITH ───
    double? averageRating,
    int? reviewCount,
    // ───────────────────────────
  }) {
    return UserModel(
      uid: uid,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      role: role ?? this.role,
      isVerified: isVerified ?? this.isVerified,
      isOnline: isOnline ?? this.isOnline,
      photoUrl: photoUrl ?? this.photoUrl,
      nationalId: nationalId ?? this.nationalId,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      lastSeen: lastSeen ?? this.lastSeen,
      notificationPrefs: notificationPrefs ?? this.notificationPrefs,
      // ─── REPUTATION COPYWITH ───
      averageRating: averageRating ?? this.averageRating,
      reviewCount: reviewCount ?? this.reviewCount,
      // ───────────────────────────
    );
  }

  // ─── BADGE HELPERS ───
  bool get isTopRated => averageRating >= 4.8 && reviewCount >= 20;
  bool get isSuperHost => averageRating >= 4.5 && reviewCount >= 50;
  bool get hasEnoughReviews => reviewCount >= 5;
}