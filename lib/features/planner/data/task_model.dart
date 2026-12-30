import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Priority levels for tasks.
enum TaskPriority {
  low('Low'),
  medium('Medium'),
  high('High');

  const TaskPriority(this.label);
  final String label;

  static TaskPriority fromString(String? raw) {
    return switch (raw?.toLowerCase()) {
      'high' => TaskPriority.high,
      'medium' => TaskPriority.medium,
      _ => TaskPriority.low,
    };
  }
}

/// Immutable study task stored at `users/{uid}/tasks/{taskId}`.
@immutable
class StudyTask {
  const StudyTask({
    required this.id,
    required this.title,
    this.description = '',
    this.subject = 'General',
    this.priority = TaskPriority.medium,
    this.dueDate,
    this.isCompleted = false,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String title;
  final String description;
  final String subject;
  final TaskPriority priority;
  final DateTime? dueDate;
  final bool isCompleted;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  StudyTask copyWith({
    String? id,
    String? title,
    String? description,
    String? subject,
    TaskPriority? priority,
    DateTime? dueDate,
    bool clearDueDate = false,
    bool? isCompleted,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return StudyTask(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      subject: subject ?? this.subject,
      priority: priority ?? this.priority,
      dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
      isCompleted: isCompleted ?? this.isCompleted,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Serializes this task for Firestore. Uses `Timestamp` when `DateTime` values
  /// are provided so serialization works both in production and unit tests.
  Map<String, dynamic> toMap({bool useServerTimestamps = false}) {
    return <String, dynamic>{
      'title': title.trim(),
      'description': description.trim(),
      'subject': subject.trim().isEmpty ? 'General' : subject.trim(),
      'priority': priority.name,
      'dueDate': dueDate != null ? Timestamp.fromDate(dueDate!) : null,
      'isCompleted': isCompleted,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : (useServerTimestamps ? FieldValue.serverTimestamp() : null),
      'updatedAt': updatedAt != null
          ? Timestamp.fromDate(updatedAt!)
          : (useServerTimestamps ? FieldValue.serverTimestamp() : null),
    };
  }

  factory StudyTask.fromMap(String id, Map<String, dynamic> map) {
    return StudyTask(
      id: id,
      title: (map['title'] as String?) ?? '',
      description: (map['description'] as String?) ?? '',
      subject: (map['subject'] as String?) ?? 'General',
      priority: TaskPriority.fromString(map['priority'] as String?),
      dueDate: parseTimestamp(map['dueDate']),
      isCompleted: (map['isCompleted'] as bool?) ?? false,
      createdAt: parseTimestamp(map['createdAt']),
      updatedAt: parseTimestamp(map['updatedAt']),
    );
  }

  static DateTime? parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    return null;
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is StudyTask &&
            runtimeType == other.runtimeType &&
            id == other.id &&
            title == other.title &&
            description == other.description &&
            subject == other.subject &&
            priority == other.priority &&
            dueDate == other.dueDate &&
            isCompleted == other.isCompleted &&
            createdAt == other.createdAt &&
            updatedAt == other.updatedAt;
  }

  @override
  int get hashCode => Object.hash(
        id,
        title,
        description,
        subject,
        priority,
        dueDate,
        isCompleted,
        createdAt,
        updatedAt,
      );
}
