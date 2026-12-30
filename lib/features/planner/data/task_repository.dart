import 'package:cloud_firestore/cloud_firestore.dart';

import 'task_model.dart';

/// Firestore repository scoped strictly to `users/{uid}/tasks/{taskId}`.
class TaskRepository {
  TaskRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _tasksCollection(String uid) =>
      _firestore.collection('users').doc(uid).collection('tasks');

  Stream<List<StudyTask>> watchTasks(String uid) {
    return _tasksCollection(uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => StudyTask.fromMap(doc.id, doc.data()))
              .toList(growable: false),
        );
  }

  Future<void> addTask(String uid, StudyTask task) async {
    final ref = _tasksCollection(uid).doc();
    await ref.set(
      task.copyWith(id: ref.id).toMap(useServerTimestamps: true),
    );
  }

  /// Restores a deleted task with its original ID (used for Undo).
  Future<void> restoreTask(String uid, StudyTask task) async {
    final ref = _tasksCollection(uid).doc(task.id);
    await ref.set(task.toMap(useServerTimestamps: true));
  }

  Future<void> updateTask(String uid, StudyTask task) async {
    final data = task.toMap(useServerTimestamps: true);
    data.remove('createdAt');
    await _tasksCollection(uid).doc(task.id).set(
          data,
          SetOptions(merge: true),
        );
  }

  Future<void> toggleCompleted(
    String uid, {
    required String taskId,
    required bool isCompleted,
  }) async {
    await _tasksCollection(uid).doc(taskId).update(<String, dynamic>{
      'isCompleted': isCompleted,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteTask(String uid, String taskId) async {
    await _tasksCollection(uid).doc(taskId).delete();
  }
}
