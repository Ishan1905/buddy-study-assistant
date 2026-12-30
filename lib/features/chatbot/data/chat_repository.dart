import 'package:cloud_firestore/cloud_firestore.dart';

import 'chat_message_model.dart';

/// Firestore repository scoped strictly to
/// `users/{uid}/chat_messages/{messageId}`.
class ChatRepository {
  ChatRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _messagesCollection(String uid) =>
      _firestore.collection('users').doc(uid).collection('chat_messages');

  Stream<List<ChatMessage>> watchMessages(String uid) {
    return _messagesCollection(uid)
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => ChatMessage.fromMap(doc.id, doc.data()))
              .toList(growable: false),
        );
  }

  Future<ChatMessage> addMessage(
    String uid, {
    required ChatRole role,
    required String content,
  }) async {
    final ref = _messagesCollection(uid).doc();
    final message = ChatMessage(
      id: ref.id,
      role: role,
      content: content,
      createdAt: DateTime.now(),
    );
    await ref.set(message.toMap());
    return message;
  }

  Future<void> clearChat(String uid) async {
    final snapshot = await _messagesCollection(uid).get();
    if (snapshot.docs.isEmpty) return;

    const batchSize = 400;
    for (var i = 0; i < snapshot.docs.length; i += batchSize) {
      final batch = _firestore.batch();
      final end = (i + batchSize < snapshot.docs.length)
          ? i + batchSize
          : snapshot.docs.length;
      for (var j = i; j < end; j++) {
        batch.delete(snapshot.docs[j].reference);
      }
      await batch.commit();
    }
  }
}
