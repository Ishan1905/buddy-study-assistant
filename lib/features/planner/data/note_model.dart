import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Immutable study note stored at `users/{uid}/notes/{noteId}`.
@immutable
class StudyNote {
  const StudyNote({
    required this.id,
    required this.title,
    required this.content,
    this.subject = 'General',
    this.colorTag = 'indigo',
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String title;
  final String content;
  final String subject;
  final String colorTag;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  StudyNote copyWith({
    String? id,
    String? title,
    String? content,
    String? subject,
    String? colorTag,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return StudyNote(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      subject: subject ?? this.subject,
      colorTag: colorTag ?? this.colorTag,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap({bool useServerTimestamps = false}) {
    return <String, dynamic>{
      'title': title.trim(),
      'content': content.trim(),
      'subject': subject.trim().isEmpty ? 'General' : subject.trim(),
      'colorTag': colorTag,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : (useServerTimestamps ? FieldValue.serverTimestamp() : null),
      'updatedAt': updatedAt != null
          ? Timestamp.fromDate(updatedAt!)
          : (useServerTimestamps ? FieldValue.serverTimestamp() : null),
    };
  }

  factory StudyNote.fromMap(String id, Map<String, dynamic> map) {
    return StudyNote(
      id: id,
      title: (map['title'] as String?) ?? '',
      content: (map['content'] as String?) ?? '',
      subject: (map['subject'] as String?) ?? 'General',
      colorTag: (map['colorTag'] as String?) ?? 'indigo',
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
        other is StudyNote &&
            runtimeType == other.runtimeType &&
            id == other.id &&
            title == other.title &&
            content == other.content &&
            subject == other.subject &&
            colorTag == other.colorTag &&
            createdAt == other.createdAt &&
            updatedAt == other.updatedAt;
  }

  @override
  int get hashCode =>
      Object.hash(id, title, content, subject, colorTag, createdAt, updatedAt);
}
