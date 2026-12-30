import 'package:cloud_firestore/cloud_firestore.dart';

import 'note_model.dart';

/// Firestore repository scoped strictly to `users/{uid}/notes/{noteId}`.
class NoteRepository {
  NoteRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _notesCollection(String uid) =>
      _firestore.collection('users').doc(uid).collection('notes');

  Stream<List<StudyNote>> watchNotes(String uid) {
    return _notesCollection(uid)
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => StudyNote.fromMap(doc.id, doc.data()))
              .toList(growable: false),
        );
  }

  Future<void> addNote(String uid, StudyNote note) async {
    final ref = _notesCollection(uid).doc();
    await ref.set(
      note.copyWith(id: ref.id).toMap(useServerTimestamps: true),
    );
  }

  Future<void> restoreNote(String uid, StudyNote note) async {
    await _notesCollection(uid)
        .doc(note.id)
        .set(note.toMap(useServerTimestamps: true));
  }

  Future<void> updateNote(String uid, StudyNote note) async {
    final data = note.toMap(useServerTimestamps: true);
    data.remove('createdAt');
    await _notesCollection(uid).doc(note.id).set(
          data,
          SetOptions(merge: true),
        );
  }

  Future<void> deleteNote(String uid, String noteId) async {
    await _notesCollection(uid).doc(noteId).delete();
  }
}
