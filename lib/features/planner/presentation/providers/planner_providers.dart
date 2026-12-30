import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/note_model.dart';
import '../../data/note_repository.dart';
import '../../data/task_model.dart';
import '../../data/task_repository.dart';

enum TaskStatusFilter { all, pending, completed }

final taskRepositoryProvider = Provider<TaskRepository>((ref) {
  return TaskRepository();
});

final noteRepositoryProvider = Provider<NoteRepository>((ref) {
  return NoteRepository();
});

final tasksStreamProvider = StreamProvider<List<StudyTask>>((ref) {
  final uid = ref.watch(authStateProvider).asData?.value?.uid;
  if (uid == null) return Stream<List<StudyTask>>.value(const <StudyTask>[]);
  return ref.watch(taskRepositoryProvider).watchTasks(uid);
});

final notesStreamProvider = StreamProvider<List<StudyNote>>((ref) {
  final uid = ref.watch(authStateProvider).asData?.value?.uid;
  if (uid == null) return Stream<List<StudyNote>>.value(const <StudyNote>[]);
  return ref.watch(noteRepositoryProvider).watchNotes(uid);
});

/// Task status filter (`All` / `Pending` / `Completed`).
final taskStatusFilterProvider =
    NotifierProvider<TaskStatusFilterNotifier, TaskStatusFilter>(
  TaskStatusFilterNotifier.new,
);

class TaskStatusFilterNotifier extends Notifier<TaskStatusFilter> {
  @override
  TaskStatusFilter build() => TaskStatusFilter.all;

  void setFilter(TaskStatusFilter filter) => state = filter;
}

/// Optional subject filter for tasks (`null` means all subjects).
final taskSubjectFilterProvider =
    NotifierProvider<TaskSubjectFilterNotifier, String?>(
  TaskSubjectFilterNotifier.new,
);

class TaskSubjectFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setSubject(String? subject) => state = subject;
}

/// Live search query for notes.
final noteSearchQueryProvider =
    NotifierProvider<NoteSearchQueryNotifier, String>(
  NoteSearchQueryNotifier.new,
);

class NoteSearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String query) => state = query;
}
