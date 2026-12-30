import 'package:firebase_auth/firebase_auth.dart';

/// Maps `FirebaseAuthException` codes to friendly, user-safe messages.
class AppAuthException implements Exception {
  const AppAuthException(this.message, {this.code});

  final String message;
  final String? code;

  factory AppAuthException.fromFirebase(FirebaseAuthException error) {
    final friendly = switch (error.code) {
      'invalid-credential' ||
      'wrong-password' ||
      'user-not-found' =>
        'Incorrect email or password. Please check your credentials and try again.',
      'email-already-in-use' =>
        'An account with this email already exists. Try signing in instead.',
      'invalid-email' => 'That email address does not look valid.',
      'weak-password' =>
        'Please choose a stronger password (at least 6 characters).',
      'user-disabled' =>
        'This account has been disabled. Contact support if this is unexpected.',
      'too-many-requests' =>
        'Too many attempts. Please wait a moment before trying again.',
      'network-request-failed' =>
        'No internet connection. Please check your network and retry.',
      'operation-not-allowed' =>
        'Email/Password sign-in is not enabled in your Firebase Console.',
      _ => 'Authentication failed. Please try again.',
    };
    return AppAuthException(friendly, code: error.code);
  }

  @override
  String toString() => message;
}
