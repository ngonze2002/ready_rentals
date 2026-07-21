import 'package:cloud_firestore/cloud_firestore.dart';

class ReviewModel {
  final String id;
  final String propertyId;
  final String landlordId; // <-- ADDED
  final String reviewerId;
  final String reviewerName;
  final double rating;
  final String comment;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ReviewModel({
    required this.id,
    required this.propertyId,
    required this.landlordId, // <-- ADDED
    required this.reviewerId,
    required this.reviewerName,
    required this.rating,
    required this.comment,
    this.createdAt,
    this.updatedAt,
  });

  factory ReviewModel.fromMap(
      Map<String, dynamic> map,
      String id,
      ) {
    return ReviewModel(
      id: id,
      propertyId: map['propertyId'] ?? '',
      landlordId: map['landlordId'] ?? '', // <-- ADDED
      reviewerId: map['reviewerId'] ?? '',
      reviewerName: map['reviewerName'] ?? '',
      rating: (map['rating'] ?? 0).toDouble(),
      comment: map['comment'] ?? '',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap({bool isNew = true}) {
    return {
      'propertyId': propertyId,
      'landlordId': landlordId, // <-- ADDED
      'reviewerId': reviewerId,
      'reviewerName': reviewerName,
      'rating': rating,
      'comment': comment,
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}