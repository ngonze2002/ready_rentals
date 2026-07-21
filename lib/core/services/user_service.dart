import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../constants/app_constants.dart';
import '../../models/user_model.dart';

class UserService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  CollectionReference get _users =>
      _db.collection(AppStrings.usersCollection);

  User? get _user => _auth.currentUser;

  // ─── GET USER STREAM (for live updates) ───
  Stream<UserModel?> userStream(String uid) {
    return _users.doc(uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return UserModel.fromMap(
        doc.data() as Map<String, dynamic>,
        doc.id,
      );
    });
  }

  // ─── GET USER ONCE ───
  Future<UserModel?> getUser(String uid) async {
    final doc = await _users.doc(uid).get();
    if (!doc.exists) return null;
    return UserModel.fromMap(
      doc.data() as Map<String, dynamic>,
      doc.id,
    );
  }

  // ─── GET CURRENT USER STREAM ───
  Stream<UserModel?> currentUserStream() {
    if (_user == null) return Stream.value(null);
    return userStream(_user!.uid);
  }

  // ─── UPDATE USER ───
  Future<void> updateUser({
    required String uid,
    String? fullName,
    String? phone,
    String? photoUrl,
    String? nationalId,
    Map<String, bool>? notificationPrefs,
  }) async {
    final updates = <String, dynamic>{
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (fullName != null) updates['fullName'] = fullName;
    if (phone != null) updates['phone'] = phone;
    if (photoUrl != null) updates['photoUrl'] = photoUrl;
    if (nationalId != null) updates['nationalId'] = nationalId;
    if (notificationPrefs != null) {
      updates['notificationPrefs'] = notificationPrefs;
    }

    await _users.doc(uid).update(updates);
  }

  // ─── UPDATE ONLINE STATUS ───
  Future<void> setOnlineStatus(bool isOnline) async {
    if (_user == null) return;
    await _users.doc(_user!.uid).update({
      'isOnline': isOnline,
      'lastSeen': FieldValue.serverTimestamp(),
    });
  }

  // ─── GET ALL LANDLORDS (for discovery) ───
  Stream<List<UserModel>> getLandlords() {
    return _users
        .where('role', isEqualTo: 'landlord')
        .orderBy('averageRating', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
          .map(
            (doc) => UserModel.fromMap(
          doc.data() as Map<String, dynamic>,
          doc.id,
        ),
      )
          .toList(),
    );
  }

  // ─── GET TOP RATED LANDLORDS ───
  Stream<List<UserModel>> getTopRatedLandlords({int limit = 10}) {
    return _users
        .where('role', isEqualTo: 'landlord')
        .where('averageRating', isGreaterThanOrEqualTo: 4.5)
        .where('reviewCount', isGreaterThanOrEqualTo: 10)
        .orderBy('averageRating', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
          .map(
            (doc) => UserModel.fromMap(
          doc.data() as Map<String, dynamic>,
          doc.id,
        ),
      )
          .toList(),
    );
  }
}