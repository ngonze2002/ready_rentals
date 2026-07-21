import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../constants/app_constants.dart';
import '../../models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// v6.x: Standard constructor
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
  );

  User? get currentUser => _auth.currentUser;
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // EMAIL & PASSWORD
  Future<UserCredential> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    return await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    return await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException {
      rethrow;
    } catch (e) {
      throw FirebaseAuthException(
        code: 'unknown',
        message: 'Failed to send reset link. Please try again.',
      );
    }
  }

  // GOOGLE SIGN-IN (v6.x API)
  Future<UserCredential?> signInWithGoogle() async {
    try {
      // 1. Trigger the Google authentication flow
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

      // 2. User cancelled the sign-in
      if (googleUser == null) {
        return null;
      }

      // 3. Obtain authentication details (await the Future!)
      final GoogleSignInAuthentication googleAuth =
      await googleUser.authentication;

      // 4. Create a new credential
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // 5. Sign in to Firebase with the credential
      return await _auth.signInWithCredential(credential);
    } on FirebaseAuthException {
      rethrow;
    } catch (e) {
      throw FirebaseAuthException(
        code: 'google-sign-in-failed',
        message: 'Google sign-in failed. Please try again.',
      );
    }
  }

  // FIRESTORE PROFILE
  Future<void> createUserProfile(UserModel user) async {
    try {
      await _db
          .collection(AppStrings.usersCollection)
          .doc(user.uid)
          .set(user.toMap());
    } catch (e) {
      await _auth.currentUser?.delete();
      throw Exception('Failed to create profile. Please try again.');
    }
  }

  Future<UserModel?> getUserProfile(String uid) async {
    final doc = await _db
        .collection(AppStrings.usersCollection)
        .doc(uid)
        .get();
    if (!doc.exists) return null;
    return UserModel.fromMap(doc.data()!, uid);
  }

  Stream<UserModel?> userProfileStream(String uid) {
    return _db
        .collection(AppStrings.usersCollection)
        .doc(uid)
        .snapshots()
        .map((doc) => doc.exists ? UserModel.fromMap(doc.data()!, uid) : null);
  }

  Future<void> updateUserProfile(String uid, Map<String, dynamic> data) async {
    await _db.collection(AppStrings.usersCollection).doc(uid).update(data);
  }

  // SIGN OUT
  Future<void> signOut() async {
    await _googleSignIn.signOut();  // v6.x: signOut()
    await _auth.signOut();
  }

  // DELETE ACCOUNT
  Future<void> deleteAccount() async {
    final uid = _auth.currentUser?.uid;
    if (uid != null) {
      await _db.collection(AppStrings.usersCollection).doc(uid).delete();
      await _auth.currentUser?.delete();
    }
  }
}