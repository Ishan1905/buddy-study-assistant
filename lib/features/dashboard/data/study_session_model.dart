import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Supported study timer modes.
enum StudyTimerMode {
  stopwatch('Stopwatch'),
  pomodoro('Pomodoro');

  const StudyTimerMode(this.label);
  final String label;

  static StudyTimerMode fromString(String? raw) {
    return raw?.toLowerCase() == 'pomodoro'
        ? StudyTimerMode.pomodoro
        : StudyTimerMode.stopwatch;
  }
}

/// Immutable completed study session stored at
/// `users/{uid}/study_sessions/{sessionId}`.
@immutable
class StudySession {
  const StudySession({
    required this.id,
    required this.subject,
    this.linkedTaskId,
    required this.mode,
    required this.durationSeconds,
    required this.startedAt,
    required this.endedAt,
    required this.dateKey,
  });

  final String id;
  final String subject;
  final String? linkedTaskId;
  final StudyTimerMode mode;
  final int durationSeconds;
  final DateTime startedAt;
  final DateTime endedAt;
  final String dateKey;

  StudySession copyWith({
    String? id,
    String? subject,
    String? linkedTaskId,
    StudyTimerMode? mode,
    int? durationSeconds,
    DateTime? startedAt,
    DateTime? endedAt,
    String? dateKey,
  }) {
    return StudySession(
      id: id ?? this.id,
      subject: subject ?? this.subject,
      linkedTaskId: linkedTaskId ?? this.linkedTaskId,
      mode: mode ?? this.mode,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      dateKey: dateKey ?? this.dateKey,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'subject': subject.trim().isEmpty ? 'General' : subject.trim(),
      'linkedTaskId': linkedTaskId,
      'mode': mode.name,
      'durationSeconds': durationSeconds,
      'startedAt': Timestamp.fromDate(startedAt),
      'endedAt': Timestamp.fromDate(endedAt),
      'dateKey': dateKey,
    };
  }

  factory StudySession.fromMap(String id, Map<String, dynamic> map) {
    final started = _parseTimestamp(map['startedAt']) ?? DateTime.now();
    final ended = _parseTimestamp(map['endedAt']) ?? started;
    return StudySession(
      id: id,
      subject: (map['subject'] as String?) ?? 'General',
      linkedTaskId: map['linkedTaskId'] as String?,
      mode: StudyTimerMode.fromString(map['mode'] as String?),
      durationSeconds: (map['durationSeconds'] as num?)?.toInt() ?? 0,
      startedAt: started,
      endedAt: ended,
      dateKey: (map['dateKey'] as String?) ?? '',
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
        other is StudySession &&
            runtimeType == other.runtimeType &&
            id == other.id &&
            subject == other.subject &&
            linkedTaskId == other.linkedTaskId &&
            mode == other.mode &&
            durationSeconds == other.durationSeconds &&
            startedAt == other.startedAt &&
            endedAt == other.endedAt &&
            dateKey == other.dateKey;
  }

  @override
  int get hashCode => Object.hash(
        id,
        subject,
        linkedTaskId,
        mode,
        durationSeconds,
        startedAt,
        endedAt,
        dateKey,
      );
}
