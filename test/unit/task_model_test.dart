import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_buddy/features/planner/data/task_model.dart';

void main() {
  group('StudyTask serialization', () {
    test('round-trips toMap() and fromMap() with Firestore Timestamp', () {
      final due = DateTime(2026, 12, 31, 18, 30);
      final created = DateTime(2026, 12, 28, 9, 0);
      final updated = DateTime(2026, 12, 28, 12, 0);

      final original = StudyTask(
        id: 'task_123',
        title: 'Revise Graph Algorithms',
        description: 'Review BFS, DFS, and Dijkstra edge cases.',
        subject: 'Computer Science',
        priority: TaskPriority.high,
        dueDate: due,
        isCompleted: true,
        createdAt: created,
        updatedAt: updated,
      );

      final map = original.toMap();
      expect(map['dueDate'], isA<Timestamp>());
      expect(map['createdAt'], isA<Timestamp>());
      expect(map['updatedAt'], isA<Timestamp>());
      expect(map['priority'], 'high');
      expect(map['isCompleted'], isTrue);

      final restored = StudyTask.fromMap('task_123', map);
      expect(restored, original);
    });

    test('handles null optional fields and defaults safely', () {
      final restored = StudyTask.fromMap(
        'task_minimal',
        const <String, dynamic>{
          'title': 'Read Chapter 3',
        },
      );

      expect(restored.id, 'task_minimal');
      expect(restored.title, 'Read Chapter 3');
      expect(restored.description, '');
      expect(restored.subject, 'General');
      expect(restored.priority, TaskPriority.low);
      expect(restored.dueDate, isNull);
      expect(restored.isCompleted, isFalse);
      expect(restored.createdAt, isNull);
      expect(restored.updatedAt, isNull);

      final serialized = restored.toMap();
      expect(serialized['dueDate'], isNull);
    });
  });
}
