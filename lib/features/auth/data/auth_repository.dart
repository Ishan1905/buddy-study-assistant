import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/constants/app_constants.dart';
import '../domain/auth_exception.dart';
import 'user_profile_model.dart';

/// Isolated Firebase Auth & user profile (`users/{uid}`) repository.
class AuthRepository {
  AuthRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  DocumentReference<Map<String, dynamic>> _profileDoc(String uid) =>
      _firestore.collection('users').doc(uid);

  Stream<UserProfile?> watchProfile(String uid) {
    return _profileDoc(uid).snapshots().map((snapshot) {
      final data = snapshot.data();
      if (data == null) return null;
      return UserProfile.fromMap(snapshot.id, data);
    });
  }

  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AppAuthException('Could not retrieve signed-in user.');
      }
      return _ensureProfileDocument(user);
    } on FirebaseAuthException catch (e) {
      throw AppAuthException.fromFirebase(e);
    }
  }

  Future<UserProfile> signUp({
    required String email,
    required String password,
    String displayName = '',
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AppAuthException('Could not create your account.');
      }

      final trimmedName = displayName.trim();
      if (trimmedName.isNotEmpty) {
        await user.updateDisplayName(trimmedName);
      }

      final profile = UserProfile(
        uid: user.uid,
        email: user.email ?? email.trim(),
        displayName: trimmedName,
        dailyGoalMinutes: AppConstants.defaultDailyGoalMinutes,
        themeMode: 'system',
      );
      await _profileDoc(user.uid).set(profile.toMap(isNew: true));
      return profile;
    } on FirebaseAuthException catch (e) {
      throw AppAuthException.fromFirebase(e);
    }
  }

  Future<void> updateProfile({
    required String uid,
    String? displayName,
    int? dailyGoalMinutes,
    String? themeMode,
  }) async {
    final updates = <String, dynamic>{
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (displayName != null) {
      updates['displayName'] = displayName.trim();
      final user = _auth.currentUser;
      if (user != null && user.uid == uid) {
        await user.updateDisplayName(displayName.trim());
      }
    }
    if (dailyGoalMinutes != null) {
      updates['dailyGoalMinutes'] = dailyGoalMinutes;
    }
    if (themeMode != null) {
      updates['themeMode'] = themeMode;
    }

    await _profileDoc(uid).set(updates, SetOptions(merge: true));
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  Future<UserProfile> _ensureProfileDocument(User user) async {
    final ref = _profileDoc(user.uid);
    final doc = await ref.get();
    final data = doc.data();
    if (data != null) {
      return UserProfile.fromMap(doc.id, data);
    }

    final profile = UserProfile(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName ?? '',
      dailyGoalMinutes: AppConstants.defaultDailyGoalMinutes,
      themeMode: 'system',
    );
    await ref.set(profile.toMap(isNew: true));
    return profile;
  }
}
