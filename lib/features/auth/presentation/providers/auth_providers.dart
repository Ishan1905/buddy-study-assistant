import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/firebase/firebase_bootstrap.dart';
import '../../data/auth_repository.dart';
import '../../data/user_profile_model.dart';

/// Overridden in `main.dart` with the real bootstrap outcome.
final firebaseBootstrapProvider = Provider<FirebaseBootstrapResult>((ref) {
  return FirebaseBootstrapResult.unconfigured;
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository();
});

/// Emits Firebase Auth user state changes.
final authStateProvider = StreamProvider<User?>((ref) {
  final bootstrap = ref.watch(firebaseBootstrapProvider);
  if (!bootstrap.isReady) {
    return const Stream<User?>.empty();
  }
  return ref.watch(authRepositoryProvider).authStateChanges();
});

/// Emits the authenticated user's Firestore profile document (`users/{uid}`).
final userProfileProvider = StreamProvider<UserProfile?>((ref) {
  final authUser = ref.watch(authStateProvider).asData?.value;
  if (authUser == null) {
    return Stream<UserProfile?>.value(null);
  }
  return ref.watch(authRepositoryProvider).watchProfile(authUser.uid);
});

/// Action controller for Sign In / Sign Up / Sign Out / Profile updates.
/// Retry is disabled because auth mutations are non-idempotent.
final authControllerProvider = AsyncNotifierProvider<AuthController, void>(
  AuthController.new,
  retry: (retryCount, error) => null,
);

class AuthController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    state = const AsyncLoading<void>();
    try {
      await ref
          .read(authRepositoryProvider)
          .signIn(email: email, password: password);
      if (!ref.mounted) return false;
      state = const AsyncData<void>(null);
      return true;
    } catch (error, stackTrace) {
      if (!ref.mounted) return false;
      state = AsyncError<void>(error, stackTrace);
      return false;
    }
  }

  Future<bool> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async {
    state = const AsyncLoading<void>();
    try {
      await ref.read(authRepositoryProvider).signUp(
            email: email,
            password: password,
            displayName: displayName,
          );
      if (!ref.mounted) return false;
      state = const AsyncData<void>(null);
      return true;
    } catch (error, stackTrace) {
      if (!ref.mounted) return false;
      state = AsyncError<void>(error, stackTrace);
      return false;
    }
  }

  Future<bool> updateProfile({
    String? displayName,
    int? dailyGoalMinutes,
    String? themeMode,
  }) async {
    final user = ref.read(authStateProvider).asData?.value;
    if (user == null) return false;

    state = const AsyncLoading<void>();
    try {
      await ref.read(authRepositoryProvider).updateProfile(
            uid: user.uid,
            displayName: displayName,
            dailyGoalMinutes: dailyGoalMinutes,
            themeMode: themeMode,
          );
      if (!ref.mounted) return false;
      state = const AsyncData<void>(null);
      return true;
    } catch (error, stackTrace) {
      if (!ref.mounted) return false;
      state = AsyncError<void>(error, stackTrace);
      return false;
    }
  }

  Future<void> signOut() async {
    state = const AsyncLoading<void>();
    try {
      await ref.read(authRepositoryProvider).signOut();
      if (!ref.mounted) return;
      state = const AsyncData<void>(null);
    } catch (error, stackTrace) {
      if (!ref.mounted) return;
      state = AsyncError<void>(error, stackTrace);
    }
  }
}
