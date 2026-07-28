import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/mpesa_transaction.dart';

class BoostPackageService {
  BoostPackageService._();

  static final BoostPackageService instance = BoostPackageService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _db.collection('boost_packages');

  /// Real-time stream
  Stream<List<BoostPackage>> streamPackages() {
    return _collection
        .where('enabled', isEqualTo: true)
        .orderBy('order')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => BoostPackage.fromFirestore(doc))
          .toList();
    });
  }

  /// One-time fetch
  Future<List<BoostPackage>> getPackages() async {
    final snapshot = await _collection
        .where('enabled', isEqualTo: true)
        .orderBy('order')
        .get();

    return snapshot.docs
        .map((doc) => BoostPackage.fromFirestore(doc))
        .toList();
  }

  Future<BoostPackage?> getPackage(String id) async {
    final doc = await _collection.doc(id).get();

    if (!doc.exists) return null;

    return BoostPackage.fromFirestore(doc);
  }
}