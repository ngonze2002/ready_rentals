import 'dart:math' show cos, sqrt, asin, sin;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';
import '../../models/property_model.dart';
import '../constants/app_constants.dart';

class PropertyService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final _uuid = const Uuid();

  CollectionReference get _col =>
      _db.collection(AppStrings.propertiesCollection);

  // ── Create ────────────────────────────────────────────────
  Future<String> createProperty(PropertyModel property) async {
    if (_auth.currentUser == null) {
      throw FirebaseAuthException(
        code: 'not-authenticated',
        message: 'Please sign in first.',
      );
    }

    final id = _uuid.v4();
    final data = property.toMap();
    data['id'] = id;
    data['createdAt'] = FieldValue.serverTimestamp();
    data['updatedAt'] = FieldValue.serverTimestamp();

    await _col.doc(id).set(data);
    return id;
  }

  // ── Update ────────────────────────────────────────────────
  Future<void> updateProperty(
      String id,
      Map<String, dynamic> data,
      ) async {
    final doc = await _col.doc(id).get();

    if (!doc.exists) {
      throw Exception('Property not found.');
    }

    final existing = doc.data() as Map<String, dynamic>;

    if (existing['landlordId'] != _auth.currentUser?.uid) {
      throw Exception('You cannot edit this property.');
    }

    data['updatedAt'] = FieldValue.serverTimestamp();
    await _col.doc(id).update(data);
  }

  // ── Delete ────────────────────────────────────────────────
  Future<void> deleteProperty(String id) async {
    final doc = await _col.doc(id).get();

    if (!doc.exists) {
      throw Exception('Property not found.');
    }

    final data = doc.data() as Map<String, dynamic>;

    if (data['landlordId'] != _auth.currentUser?.uid) {
      throw Exception('You are not allowed to delete this property.');
    }

    await _col.doc(id).delete();
  }

  // ── Toggle vacancy ────────────────────────────────────────
  Future<void> toggleStatus(String id, PropertyStatus status) async {
    await _col.doc(id).update({
      'status': status.name,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ── Get single (with view tracking) ───────────────────────
  Future<PropertyModel?> getProperty(
      String propertyId, {
        String? viewerUid,
      }) async {
    final propertyRef = _col.doc(propertyId);

    await _db.runTransaction((transaction) async {
      final propertySnap = await transaction.get(propertyRef);

      if (!propertySnap.exists) return;
      if (viewerUid == null) return;

      final data = propertySnap.data() as Map<String, dynamic>;
      if (data['landlordId'] == viewerUid) return;

      final viewedRef = propertyRef.collection('viewedBy').doc(viewerUid);
      final viewedSnap = await transaction.get(viewedRef);

      if (!viewedSnap.exists) {
        transaction.set(viewedRef, {
          'uid': viewerUid,
          'viewedAt': FieldValue.serverTimestamp(),
        });
        transaction.update(propertyRef, {
          'viewCount': FieldValue.increment(1),
        });
      }
    });

    final doc = await propertyRef.get();
    if (!doc.exists) return null;

    return PropertyModel.fromMap(
      doc.data() as Map<String, dynamic>,
      doc.id,
    );
  }

  // ── Live single property stream ──────────────────────────
  Stream<PropertyModel?> propertyStream(String id) {
    return _col.doc(id).snapshots().map((doc) {
      if (!doc.exists) return null;
      return PropertyModel.fromMap(
        doc.data() as Map<String, dynamic>,
        doc.id,
      );
    });
  }

  // ── Landlord's listings ───────────────────────────────────
  // NOTE: Intentionally does NOT filter by isPublished so landlords
  // can see all their listings (including removed/under_review) in dashboard.
  Stream<List<PropertyModel>> landlordProperties(String landlordId) {
    if (landlordId.isEmpty) {
      return Stream.value([]);
    }
    return _col
        .where('landlordId', isEqualTo: landlordId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs
        .map((d) => PropertyModel.fromMap(
        d.data() as Map<String, dynamic>, d.id))
        .toList());
  }

  // ── Landlord inquiry count stream ─────────────────────────
  Stream<int> landlordInquiriesStream(String landlordId) {
    if (landlordId.isEmpty) {
      return Stream.value(0);
    }
    return _db
        .collection(AppStrings.chatsCollection)
        .where('landlordId', isEqualTo: landlordId)
        .snapshots()
        .map((s) => s.docs.length);
  }

  // ── Per-property inquiry count stream ─────────────────────
  Stream<Map<String, int>> propertyInquiriesStream(String landlordId) {
    if (landlordId.isEmpty) {
      return Stream.value({});
    }
    return _db
        .collection(AppStrings.chatsCollection)
        .where('landlordId', isEqualTo: landlordId)
        .snapshots()
        .map((s) {
      final counts = <String, int>{};
      for (final doc in s.docs) {
        final pid =
            (doc.data() as Map<String, dynamic>)['propertyId'] as String? ??
                '';
        if (pid.isNotEmpty) counts[pid] = (counts[pid] ?? 0) + 1;
      }
      return counts;
    });
  }

  // ── Feed (home screen) ────────────────────────────────────
  Stream<List<PropertyModel>> feedProperties({
    String? county,
    int limit = 20,
  }) {
    Query query = _col
        .where('isPublished', isEqualTo: true)
        .where('status', isEqualTo: 'vacant')
        .orderBy('isBoosted', descending: true)
        .orderBy('createdAt', descending: true)
        .limit(limit);

    if (county != null) {
      query = query.where('county', isEqualTo: county);
    }

    return query.snapshots().map((s) => s.docs
        .map((d) => PropertyModel.fromMap(
        d.data() as Map<String, dynamic>, d.id))
        .toList());
  }

  Future<PropertyModel?> getPropertyWithoutIncrement(String id) async {
    final doc = await _col.doc(id).get();
    if (!doc.exists) return null;

    return PropertyModel.fromMap(
      doc.data() as Map<String, dynamic>,
      id,
    );
  }


// ─── GET PROPERTIES BY LANDLORD (public profile) ───
  Stream<List<PropertyModel>> getPropertiesByLandlord(String landlordId) {
    if (landlordId.isEmpty) {
      return Stream.value([]);
    }
    return _db
        .collection(AppStrings.propertiesCollection)
        .where('landlordId', isEqualTo: landlordId)
        .where('isPublished', isEqualTo: true)
        .where('status', isEqualTo: PropertyStatus.vacant.name)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
          .map(
            (doc) => PropertyModel.fromMap(
          doc.data() as Map<String, dynamic>,
          doc.id,
        ),
      )
          .toList(),
    );
  }

  // ══════════════════════════════════════════════════════════
  // SEARCH + FILTER — Optimised for Firestore
  // ══════════════════════════════════════════════════════════
  //
  // Strategy:
  // 1. Push every possible constraint into the Firestore query
  //    to minimise document reads.
  // 2. Apply remaining filters (amenities, text search, nearby)
  //    in-memory on the returned snapshot.
  //
  // Firestore composite-index requirements:
  //   • isPublished Ascending, status Ascending, isBoosted Descending, createdAt Descending
  //   • isPublished Ascending, status Ascending, county Ascending, isBoosted Descending, createdAt Descending
  //   • isPublished Ascending, status Ascending, town Ascending, isBoosted Descending, createdAt Descending
  //   • isPublished Ascending, status Ascending, estate Ascending, isBoosted Descending, createdAt Descending
  //   • isPublished Ascending, status Ascending, rent Ascending, createdAt Descending
  //   • isPublished Ascending, status Ascending, propertyType Ascending, isBoosted Descending, createdAt Descending
  //
  // If you hit "The query requires an index" in debug console,
  // click the link Firebase provides to create it automatically.

  Future<List<PropertyModel>> searchProperties({
    required PropertyFilter filter,
    String? query,
    int limit = 50,
  }) async {
    // ── Build the Firestore query ───────────────────────────
    Query q = _col;

    // 0. Always require published listings for tenant search
    q = q.where('isPublished', isEqualTo: true);

    // 1. Status (always filter vacant first — narrowest early)
    if (filter.vacantOnly) {
      q = q.where('status', isEqualTo: 'vacant');
    }

    // 2. Location hierarchy (county → town → estate)
    //    Each level narrows the result set before rent/type filters.
    if (filter.county != null && filter.county!.isNotEmpty) {
      q = q.where('county', isEqualTo: filter.county);
    }
    if (filter.town != null && filter.town!.isNotEmpty) {
      q = q.where('town', isEqualTo: filter.town);
    }
    if (filter.estate != null && filter.estate!.isNotEmpty) {
      q = q.where('estate', isEqualTo: filter.estate);
    }

    // 3. Rent range
    //    Firestore supports only one range field per query.
    //    If you need both minRent AND maxRent, we must use
    //    a single range on 'rent' with startAt / endAt logic
    //    OR pick the dominant one for Firestore and filter
    //    the other in-memory.
    //
    //    Here we push both if possible (Firestore allows
    //    >= and <= on the same field in one query).
    if (filter.minRent != null) {
      q = q.where('rent', isGreaterThanOrEqualTo: filter.minRent);
    }
    if (filter.maxRent != null) {
      q = q.where('rent', isLessThanOrEqualTo: filter.maxRent);
    }

    // 4. Property type(s)
    //    Firestore 'whereIn' supports up to 30 values.
    if (filter.propertyTypes.isNotEmpty) {
      final typeNames = filter.propertyTypes.map((t) => t.name).toList();
      if (typeNames.length <= 30) {
        q = q.where('propertyType', whereIn: typeNames);
      }
      // If >30 types (unlikely), skip Firestore filter and do in-memory.
    }

    // 5. Bedrooms / Bathrooms
    //    These are range filters. If rent range is already used,
    //    Firestore only allows ONE range field per composite query.
    //    We skip pushing these to Firestore when rent range is active
    //    and handle them in-memory to avoid index complexity.
    final bool hasRentRange =
        filter.minRent != null || filter.maxRent != null;

    if (!hasRentRange && filter.minBedrooms != null) {
      q = q.where('bedrooms', isGreaterThanOrEqualTo: filter.minBedrooms);
    }
    if (!hasRentRange && filter.minBathrooms != null) {
      q = q.where('bathrooms', isGreaterThanOrEqualTo: filter.minBathrooms);
    }

    // 6. Ordering & limit
    //    Always order by isBoosted first so boosted listings surface.
    q = q.orderBy('isBoosted', descending: true);
    q = q.orderBy('createdAt', descending: true);
    q = q.limit(limit);

    // ── Execute Firestore query ─────────────────────────────
    final snapshot = await q.get();

    var results = snapshot.docs
        .map((d) => PropertyModel.fromMap(
        d.data() as Map<String, dynamic>, d.id))
        .toList();

    // ── In-memory filters (what Firestore cannot do) ────────

    // 6b. Bedrooms / Bathrooms (if rent range blocked Firestore push)
    if (hasRentRange && filter.minBedrooms != null) {
      results = results
          .where((p) => p.bedrooms >= filter.minBedrooms!)
          .toList();
    }
    if (hasRentRange && filter.minBathrooms != null) {
      results = results
          .where((p) => p.bathrooms >= filter.minBathrooms!)
          .toList();
    }

    // 7. Text search (title, estate, town, description)
    if (query != null && query.trim().isNotEmpty) {
      final q2 = query.trim().toLowerCase();
      results = results.where((p) {
        return p.title.toLowerCase().contains(q2) ||
            p.estate.toLowerCase().contains(q2) ||
            p.town.toLowerCase().contains(q2) ||
            p.county.toLowerCase().contains(q2) ||
            p.description.toLowerCase().contains(q2);
      }).toList();
    }

    // 8. Amenities (array-contains only checks ONE element)
    //    We need EVERY selected amenity to be present.
    if (filter.amenities.isNotEmpty) {
      results = results.where((p) {
        return filter.amenities.every(p.amenities.contains);
      }).toList();
    }

    // 9. Nearby / radius filter (Haversine distance)
    if (filter.nearbyOnly &&
        filter.latitude != null &&
        filter.longitude != null &&
        filter.radiusKm != null &&
        filter.radiusKm! > 0) {
      results = results.where((p) {
        final distanceKm = _haversineDistance(
          filter.latitude!,
          filter.longitude!,
          p.latitude,
          p.longitude,
        );
        return distanceKm <= filter.radiusKm!;
      }).toList();
    }

    return results;
  }

  // ── Haversine distance (km) ───────────────────────────────
  double _haversineDistance(
      double lat1,
      double lon1,
      double lat2,
      double lon2,
      ) {
    const double r = 6371; // Earth radius in km
    final double dLat = _toRadians(lat2 - lat1);
    final double dLon = _toRadians(lon2 - lon1);
    final double a =
        (sin(dLat / 2) * sin(dLat / 2)) +
            cos(_toRadians(lat1)) *
                cos(_toRadians(lat2)) *
                (sin(dLon / 2) * sin(dLon / 2));
    final double c = 2 * asin(sqrt(a));
    return r * c;
  }

  double _toRadians(double degrees) => degrees * (3.141592653589793 / 180);

  // ── Map bounding box query ────────────────────────────────
  Future<List<PropertyModel>> propertiesInBounds({
    required double swLat,
    required double swLng,
    required double neLat,
    required double neLng,
  }) async {
    final snapshot = await _col
        .where('isPublished', isEqualTo: true)
        .where('status', isEqualTo: 'vacant')
        .where('latitude', isGreaterThanOrEqualTo: swLat)
        .where('latitude', isLessThanOrEqualTo: neLat)
        .get();

    return snapshot.docs
        .map((d) => PropertyModel.fromMap(
        d.data() as Map<String, dynamic>, d.id))
        .where((p) => p.longitude >= swLng && p.longitude <= neLng)
        .toList();
  }

  // ── Favorites ─────────────────────────────────────────────
  Future<void> addFavorite(String userId, String propertyId) async {
    await _db
        .collection(AppStrings.usersCollection)
        .doc(userId)
        .collection(AppStrings.favoritesCollection)
        .doc(propertyId)
        .set({'savedAt': FieldValue.serverTimestamp()});

    await _col.doc(propertyId).update({
      'favouriteCount': FieldValue.increment(1),
    });
  }

  Future<void> removeFavorite(String userId, String propertyId) async {
    await _db
        .collection(AppStrings.usersCollection)
        .doc(userId)
        .collection(AppStrings.favoritesCollection)
        .doc(propertyId)
        .delete();

    final doc = await _col.doc(propertyId).get();
    if (doc.exists) {
      final current =
      ((doc.data() as Map<String, dynamic>)['favouriteCount'] ?? 0)
      as int;
      if (current > 0) {
        await _col.doc(propertyId).update({
          'favouriteCount': FieldValue.increment(-1),
        });
      }
    }
  }

  Stream<bool> isFavorite(String userId, String propertyId) {
    if (userId.isEmpty) {
      return Stream.value(false);
    }
    return _db
        .collection(AppStrings.usersCollection)
        .doc(userId)
        .collection(AppStrings.favoritesCollection)
        .doc(propertyId)
        .snapshots()
        .map((d) => d.exists);
  }

  Future<void> incrementViewCount(String propertyId) async {
    await _db
        .collection(AppStrings.propertiesCollection)
        .doc(propertyId)
        .update({
      'viewCount': FieldValue.increment(1),
    });
  }

  Future<List<PropertyModel>> getFavorites(String userId) async {
    if (userId.isEmpty) {
      return [];
    }
    final favDocs = await _db
        .collection(AppStrings.usersCollection)
        .doc(userId)
        .collection(AppStrings.favoritesCollection)
        .get();

    final ids = favDocs.docs.map((d) => d.id).toList();
    if (ids.isEmpty) return [];

    final results = await Future.wait(
      ids.map((id) => getPropertyWithoutIncrement(id)),
    );
    return results.whereType<PropertyModel>().toList();
  }

  Stream<List<PropertyModel>> favoritesStream(String userId) {
    // Guard against empty userId — prevents crash after sign-out
    if (userId.isEmpty) {
      return Stream.value([]);
    }
    return _db
        .collection(AppStrings.usersCollection)
        .doc(userId)
        .collection(AppStrings.favoritesCollection)
        .snapshots()
        .asyncMap((snapshot) async {
      if (snapshot.docs.isEmpty) {
        return <PropertyModel>[];
      }

      final futures = snapshot.docs.map(
            (doc) => getPropertyWithoutIncrement(doc.id),
      );

      final properties = await Future.wait(futures);
      return properties.whereType<PropertyModel>().toList();
    });
  }
}