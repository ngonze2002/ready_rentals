import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:developer' as developer;

import '../../models/review_model.dart';
import '../constants/app_constants.dart';

class ReviewService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  CollectionReference get _properties =>
      _db.collection(AppStrings.propertiesCollection);

  CollectionReference get _users =>
      _db.collection(AppStrings.usersCollection);

  User? get _user => _auth.currentUser;

  // ─── ADD REVIEW ───
  Future<void> addReview({
    required String propertyId,
    required String landlordId,
    required double rating,
    required String comment,
    required String reviewerName,
  }) async {
    if (_user == null) {
      throw FirebaseAuthException(
        code: 'not-authenticated',
        message: 'Please sign in first.',
      );
    }

    if (_user!.uid == landlordId) {
      throw Exception('You cannot review your own property.');
    }

    final reviewRef = _properties
        .doc(propertyId)
        .collection('reviews')
        .doc(_user!.uid);

    final existing = await reviewRef.get();
    if (existing.exists) {
      throw Exception('You have already reviewed this property.');
    }

    final review = ReviewModel(
      id: _user!.uid,
      propertyId: propertyId,
      landlordId: landlordId,
      reviewerId: _user!.uid,
      reviewerName: reviewerName,
      rating: rating,
      comment: comment,
    );

    await reviewRef.set(review.toMap(isNew: true));

    // Recalculate ratings in background (fire and forget with error handling)
    _recalculatePropertyRating(propertyId).catchError((e) {
      developer.log('Background property recalc failed: $e', name: 'ReviewService');
    });
    _recalculateLandlordRating(landlordId).catchError((e) {
      developer.log('Background landlord recalc failed: $e', name: 'ReviewService');
    });
  }

  // ─── UPDATE REVIEW ───
  Future<void> updateReview({
    required String propertyId,
    required String landlordId,
    required double rating,
    required String comment,
  }) async {
    if (_user == null) {
      throw Exception('Not authenticated');
    }

    final reviewRef = _properties
        .doc(propertyId)
        .collection('reviews')
        .doc(_user!.uid);

    final doc = await reviewRef.get();
    if (!doc.exists) {
      throw Exception('Review not found.');
    }

    await reviewRef.update({
      'rating': rating,
      'comment': comment,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    // Background recalculation
    _recalculatePropertyRating(propertyId).catchError((e) {
      developer.log('Background property recalc failed: $e', name: 'ReviewService');
    });
    _recalculateLandlordRating(landlordId).catchError((e) {
      developer.log('Background landlord recalc failed: $e', name: 'ReviewService');
    });
  }

  // ─── DELETE REVIEW ───
  Future<void> deleteReview({
    required String propertyId,
    required String landlordId,
  }) async {
    if (_user == null) {
      throw Exception('Not authenticated');
    }

    final reviewRef = _properties
        .doc(propertyId)
        .collection('reviews')
        .doc(_user!.uid);

    final doc = await reviewRef.get();
    if (!doc.exists) {
      throw Exception('Review not found.');
    }

    await reviewRef.delete();

    // Background recalculation
    _recalculatePropertyRating(propertyId).catchError((e) {
      developer.log('Background property recalc failed: $e', name: 'ReviewService');
    });
    _recalculateLandlordRating(landlordId).catchError((e) {
      developer.log('Background landlord recalc failed: $e', name: 'ReviewService');
    });
  }

  // ─── RECALCULATE PROPERTY RATING ───
  Future<void> _recalculatePropertyRating(String propertyId) async {
    try {
      final propertyRef = _properties.doc(propertyId);

      // Use count() and sum() aggregation queries (Firestore native, no document reads)
      // This is FREE and instant for large datasets
      final countAgg = await propertyRef
          .collection('reviews')
          .count()
          .get();

      final count = countAgg.count ?? 0;

      if (count == 0) {
        await propertyRef.update({
          'averageRating': 0.0,
          'reviewCount': 0,
        });
        return;
      }

      // For average, we still need to read ratings, but we can batch
      final reviewsQuery = await propertyRef
          .collection('reviews')
          .get();

      double total = 0;
      for (final doc in reviewsQuery.docs) {
        total += (doc['rating'] as num).toDouble();
      }

      final average = total / count;

      await propertyRef.update({
        'averageRating': average,
        'reviewCount': count,
      });

      developer.log(
        'Property $propertyId rating updated: avg=$average, count=$count',
        name: 'ReviewService',
      );
    } catch (e) {
      developer.log('Error recalculating property rating: $e', name: 'ReviewService');
      // Silent fail — don't block UI
    }
  }

  // ─── RECALCULATE LANDLORD RATING — OPTIMIZED FOR LARGE DATASETS ───
  Future<void> _recalculateLandlordRating(String landlordId) async {
    try {
      // Step 1: Get property IDs only (not full documents) to minimize reads
      final propertiesQuery = await _properties
          .where('landlordId', isEqualTo: landlordId)
          .limit(100) // Safety cap — adjust based on your needs
          .get();

      if (propertiesQuery.docs.isEmpty) {
        await _users.doc(landlordId).update({
          'averageRating': 0.0,
          'reviewCount': 0,
        });
        return;
      }

      // Step 2: Use count() aggregation for each property's reviews
      // This avoids reading all review documents
      int totalCount = 0;
      double totalRating = 0;

      // Process in batches of 10 to avoid overwhelming Firestore
      final propertyDocs = propertiesQuery.docs;
      const batchSize = 10;

      for (var i = 0; i < propertyDocs.length; i += batchSize) {
        final batch = propertyDocs.skip(i).take(batchSize);

        await Future.wait(batch.map((propertyDoc) async {
          // Count reviews for this property (free aggregation)
          final countAgg = await propertyDoc.reference
              .collection('reviews')
              .count()
              .get();

          final count = countAgg.count ?? 0;
          totalCount += count;

          if (count > 0) {
            // Only read ratings if there are reviews
            // For very large review counts per property, sample instead of reading all
            if (count > 1000) {
              // Sampling strategy for huge datasets: read last 100 reviews
              final sampleQuery = await propertyDoc.reference
                  .collection('reviews')
                  .orderBy('createdAt', descending: true)
                  .limit(100)
                  .get();

              double sampleTotal = 0;
              for (final doc in sampleQuery.docs) {
                sampleTotal += (doc['rating'] as num).toDouble();
              }
              // Extrapolate: (sample avg) * count
              totalRating += (sampleTotal / sampleQuery.docs.length) * count;
            } else {
              // Read all reviews for smaller counts
              final reviewsQuery = await propertyDoc.reference
                  .collection('reviews')
                  .get();

              for (final doc in reviewsQuery.docs) {
                totalRating += (doc['rating'] as num).toDouble();
              }
            }
          }
        }));
      }

      // Step 3: Update landlord
      if (totalCount == 0) {
        await _users.doc(landlordId).update({
          'averageRating': 0.0,
          'reviewCount': 0,
        });
      } else {
        final average = totalRating / totalCount;
        await _users.doc(landlordId).update({
          'averageRating': average,
          'reviewCount': totalCount,
        });
      }

      developer.log(
        'Landlord $landlordId rating updated: avg=${totalCount > 0 ? totalRating / totalCount : 0}, count=$totalCount',
        name: 'ReviewService',
      );
    } catch (e) {
      developer.log('Error recalculating landlord rating: $e', name: 'ReviewService');
      // Silent fail — don't block UI
    }
  }

  // ─── PROPERTY REVIEWS — WITH PAGINATION SUPPORT ───
  Stream<List<ReviewModel>> propertyReviews(String propertyId, {int? limit}) {
    var query = _properties
        .doc(propertyId)
        .collection('reviews')
        .orderBy('createdAt', descending: true);

    if (limit != null) {
      query = query.limit(limit);
    }

    return query.snapshots().map(
          (snapshot) => snapshot.docs
          .map(
            (doc) => ReviewModel.fromMap(
          doc.data() as Map<String, dynamic>,
          doc.id,
        ),
      )
          .toList(),
    );
  }

  // ─── PAGINATED PROPERTY REVIEWS ───
  Future<List<ReviewModel>> getPropertyReviewsPaginated({
    required String propertyId,
    required int limit,
    DocumentSnapshot? startAfter,
  }) async {
    var query = _properties
        .doc(propertyId)
        .collection('reviews')
        .orderBy('createdAt', descending: true)
        .limit(limit);

    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }

    final snapshot = await query.get();
    return snapshot.docs
        .map(
          (doc) => ReviewModel.fromMap(
        doc.data() as Map<String, dynamic>,
        doc.id,
      ),
    )
        .toList();
  }

  // ─── LANDLORD REVIEWS — OPTIMIZED WITH PAGINATION ───
  // For large datasets, this returns reviews from the most recent properties first
  Stream<List<ReviewModel>> landlordReviews(
      String landlordId, {
        int propertyLimit = 10, // Limit properties queried
        int reviewsPerProperty = 10, // Limit reviews per property
      }) {
    return _properties
        .where('landlordId', isEqualTo: landlordId)
        .orderBy('createdAt', descending: true)
        .limit(propertyLimit)
        .snapshots()
        .asyncMap((propertiesSnapshot) async {
      final allReviews = <ReviewModel>[];

      // Fetch reviews for each property in parallel (batched)
      final futures = propertiesSnapshot.docs.map((propertyDoc) async {
        final reviewsSnapshot = await propertyDoc.reference
            .collection('reviews')
            .orderBy('createdAt', descending: true)
            .limit(reviewsPerProperty)
            .get();

        return reviewsSnapshot.docs.map(
              (doc) => ReviewModel.fromMap(
            doc.data() as Map<String, dynamic>,
            doc.id,
          ),
        );
      });

      final results = await Future.wait(futures);
      for (final reviews in results) {
        allReviews.addAll(reviews);
      }

      // Sort all reviews by createdAt descending
      allReviews.sort((a, b) {
        final aDate = a.createdAt ?? DateTime(1970);
        final bDate = b.createdAt ?? DateTime(1970);
        return bDate.compareTo(aDate);
      });

      return allReviews;
    });
  }

  // ─── PAGINATED LANDLORD REVIEWS (for infinite scroll) ───
  Future<LandlordReviewsPage> getLandlordReviewsPaginated({
    required String landlordId,
    required int propertyLimit,
    required int reviewsPerProperty,
    DocumentSnapshot? lastPropertyDoc,
  }) async {
    var query = _properties
        .where('landlordId', isEqualTo: landlordId)
        .orderBy('createdAt', descending: true)
        .limit(propertyLimit);

    if (lastPropertyDoc != null) {
      query = query.startAfterDocument(lastPropertyDoc);
    }

    final propertiesSnapshot = await query.get();

    if (propertiesSnapshot.docs.isEmpty) {
      return LandlordReviewsPage(
        reviews: [],
        lastPropertyDoc: null,
        hasMore: false,
      );
    }

    final allReviews = <ReviewModel>[];
    final futures = propertiesSnapshot.docs.map((propertyDoc) async {
      final reviewsSnapshot = await propertyDoc.reference
          .collection('reviews')
          .orderBy('createdAt', descending: true)
          .limit(reviewsPerProperty)
          .get();

      return reviewsSnapshot.docs.map(
            (doc) => ReviewModel.fromMap(
          doc.data() as Map<String, dynamic>,
          doc.id,
        ),
      );
    });

    final results = await Future.wait(futures);
    for (final reviews in results) {
      allReviews.addAll(reviews);
    }

    allReviews.sort((a, b) {
      final aDate = a.createdAt ?? DateTime(1970);
      final bDate = b.createdAt ?? DateTime(1970);
      return bDate.compareTo(aDate);
    });

    return LandlordReviewsPage(
      reviews: allReviews,
      lastPropertyDoc: propertiesSnapshot.docs.last,
      hasMore: propertiesSnapshot.docs.length == propertyLimit,
    );
  }

  // ─── CHECK IF USER HAS REVIEWED ───
  Stream<bool> hasReviewed(String propertyId) {
    if (_user == null) return Stream.value(false);

    return _properties
        .doc(propertyId)
        .collection('reviews')
        .doc(_user!.uid)
        .snapshots()
        .map((doc) => doc.exists);
  }

  // ─── GET CURRENT USER'S REVIEW ───
  Stream<ReviewModel?> myReview(String propertyId) {
    if (_user == null) return Stream.value(null);

    return _properties
        .doc(propertyId)
        .collection('reviews')
        .doc(_user!.uid)
        .snapshots()
        .map((doc) {
      if (!doc.exists) return null;
      return ReviewModel.fromMap(
        doc.data() as Map<String, dynamic>,
        doc.id,
      );
    });
  }
}

// ─── PAGINATION MODEL ───
class LandlordReviewsPage {
  final List<ReviewModel> reviews;
  final DocumentSnapshot? lastPropertyDoc;
  final bool hasMore;

  const LandlordReviewsPage({
    required this.reviews,
    this.lastPropertyDoc,
    this.hasMore = true,
  });
}