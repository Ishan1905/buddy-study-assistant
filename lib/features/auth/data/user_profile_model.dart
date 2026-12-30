import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../../core/constants/app_constants.dart';

/// Immutable user profile stored at `users/{uid}`.
@immutable
class UserProfile {
  const UserProfile({
    required this.uid,
    required this.email,
    required this.displayName,
    this.dailyGoalMinutes = AppConstants.defaultDailyGoalMinutes,
    this.themeMode = 'system',
    this.createdAt,
    this.updatedAt,
  });

  final String uid;
  final String email;
  final String displayName;
  final int dailyGoalMinutes;
  final String themeMode;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  String get effectiveName {
    final trimmed = displayName.trim();
    if (trimmed.isNotEmpty) return trimmed;
    final atIndex = email.indexOf('@');
    if (atIndex > 0) return email.substring(0, atIndex);
    return 'Student';
  }

  UserProfile copyWith({
    String? uid,
    String? email,
    String? displayName,
    int? dailyGoalMinutes,
    String? themeMode,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      dailyGoalMinutes: dailyGoalMinutes ?? this.dailyGoalMinutes,
      themeMode: themeMode ?? this.themeMode,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) {
    final map = <String, dynamic>{
      'displayName': displayName.trim(),
      'email': email.trim(),
      'dailyGoalMinutes': dailyGoalMinutes,
      'themeMode': themeMode,
      'updatedAt': updatedAt != null
          ? Timestamp.fromDate(updatedAt!)
          : FieldValue.serverTimestamp(),
    };
    if (isNew) {
      map['createdAt'] = createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp();
    }
    return map;
  }

  factory UserProfile.fromMap(String uid, Map<String, dynamic> map) {
    return UserProfile(
      uid: uid,
      email: (map['email'] as String?) ?? '',
      displayName: (map['displayName'] as String?) ?? '',
      dailyGoalMinutes: (map['dailyGoalMinutes'] as num?)?.toInt() ??
          AppConstants.defaultDailyGoalMinutes,
      themeMode: (map['themeMode'] as String?) ?? 'system',
      createdAt: _parseTimestamp(map['createdAt']),
      updatedAt: _parseTimestamp(map['updatedAt']),
    );
  }

  static DateTime? _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    return null;
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is UserProfile &&
            runtimeType == other.runtimeType &&
            uid == other.uid &&
            email == other.email &&
            displayName == other.displayName &&
            dailyGoalMinutes == other.dailyGoalMinutes &&
            themeMode == other.themeMode &&
            createdAt == other.createdAt &&
            updatedAt == other.updatedAt;
  }

  @override
  int get hashCode => Object.hash(
        uid,
        email,
        displayName,
        dailyGoalMinutes,
        themeMode,
        createdAt,
        updatedAt,
      );
}
