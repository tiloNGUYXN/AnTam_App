import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:ungdung_antam/core/constants/app_constants.dart';
import 'package:ungdung_antam/core/services/firebase_service.dart';
import 'package:ungdung_antam/data/models/app_user.dart';

class AuthService {
  final _auth = FirebaseService.auth;
  final _db = FirebaseService.firestore;

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<AppUser> register({
    required String email,
    required String password,
    required String fullName,
    required String role,
    String? phone,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = credential.user!;
    await user.updateDisplayName(fullName);

    final appUser = AppUser(
      id: user.uid,
      email: email,
      fullName: fullName,
      role: role,
      phone: phone,
    );
    await _db.collection(AppConstants.users).doc(user.uid).set(appUser.toMap());
    return appUser;
  }

  Future<void> signIn({required String email, required String password}) async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  Future<void> resetPassword(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  Future<void> signOut() => _auth.signOut();

  Stream<AppUser?> watchCurrentProfile() {
    final user = _auth.currentUser;
    if (user == null) return Stream.value(null);
    return _db
        .collection(AppConstants.users)
        .doc(user.uid)
        .snapshots()
        .map((doc) => doc.exists ? AppUser.fromDoc(doc) : null);
  }

  Future<AppUser?> fetchProfile(String uid) async {
    final doc = await _db.collection(AppConstants.users).doc(uid).get();
    return doc.exists ? AppUser.fromDoc(doc) : null;
  }

  Future<void> updateFamilyId(String uid, String familyId) {
    return _db.collection(AppConstants.users).doc(uid).update({
      'familyId': familyId,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
