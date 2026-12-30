import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

enum ChatRole {
  user,
  assistant;

  static ChatRole fromString(String? raw) =>
      raw?.toLowerCase() == 'user' ? ChatRole.user : ChatRole.assistant;
}

/// Immutable chat message stored at `users/{uid}/chat_messages/{messageId}`.
@immutable
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.createdAt,
  });

  final String id;
  final ChatRole role;
  final String content;
  final DateTime createdAt;

  bool get isUser => role == ChatRole.user;

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'role': role.name,
      'content': content,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory ChatMessage.fromMap(String id, Map<String, dynamic> map) {
    return ChatMessage(
      id: id,
      role: ChatRole.fromString(map['role'] as String?),
      content: (map['content'] as String?) ?? '',
      createdAt: _parseTimestamp(map['createdAt']) ?? DateTime.now(),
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
        other is ChatMessage &&
            runtimeType == other.runtimeType &&
            id == other.id &&
            role == other.role &&
            content == other.content &&
            createdAt == other.createdAt;
  }

  @override
  int get hashCode => Object.hash(id, role, content, createdAt);
}
