import 'package:cloud_firestore/cloud_firestore.dart';

import 'study_session_model.dart';

/// Firestore repository scoped strictly to
/// `users/{uid}/study_sessions/{sessionId}`.
class StudySessionRepository {
  StudySessionRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _sessionsCollection(String uid) =>
      _firestore.collection('users').doc(uid).collection('study_sessions');

  Stream<List<StudySession>> watchSessions(String uid) {
    return _sessionsCollection(uid)
        .orderBy('startedAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => StudySession.fromMap(doc.id, doc.data()))
              .toList(growable: false),
        );
  }

  Future<StudySession> addSession(String uid, StudySession session) async {
    final ref = _sessionsCollection(uid).doc();
    final saved = session.copyWith(id: ref.id);
    await ref.set(saved.toMap());
    return saved;
  }

  Future<void> restoreSession(String uid, StudySession session) async {
    await _sessionsCollection(uid).doc(session.id).set(session.toMap());
  }

  Future<void> deleteSession(String uid, String sessionId) async {
    await _sessionsCollection(uid).doc(sessionId).delete();
  }
}
