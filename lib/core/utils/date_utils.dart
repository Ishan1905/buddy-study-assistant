import 'package:intl/intl.dart';

/// Date formatting, date-key generation, and study streak helpers.
abstract final class AppDateUtils {
  static final DateFormat _dateKeyFormat = DateFormat('yyyy-MM-dd');
  static final DateFormat _greetingDateFormat = DateFormat('EEEE, MMMM d');
  static final DateFormat _shortDateFormat = DateFormat('MMM d');
  static final DateFormat _timeFormat = DateFormat('h:mm a');
  static final DateFormat _weekdayShortFormat = DateFormat('EEE');

  /// Canonical YYYY-MM-DD key used in Firestore `study_sessions.dateKey`.
  static String toDateKey(DateTime date) => _dateKeyFormat.format(date.toLocal());

  static String formatGreetingDate(DateTime date) =>
      _greetingDateFormat.format(date.toLocal());

  static String formatShortDate(DateTime date) =>
      _shortDateFormat.format(date.toLocal());

  static String formatTime(DateTime date) =>
      _timeFormat.format(date.toLocal());

  static String formatWeekdayShort(DateTime date) =>
      _weekdayShortFormat.format(date.toLocal());

  static String timeOfDayGreeting(DateTime now) {
    final hour = now.hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  /// Returns a 7-element list of local midnight `DateTime` values ending today.
  static List<DateTime> lastSevenDays([DateTime? anchor]) {
    final now = (anchor ?? DateTime.now()).toLocal();
    final today = DateTime(now.year, now.month, now.day);
    return List<DateTime>.generate(
      7,
      (index) => today.subtract(Duration(days: 6 - index)),
      growable: false,
    );
  }

  /// Calculates consecutive study days ending today (or yesterday if today has
  /// no completed session yet).
  static int calculateStreak(Set<String> activeDateKeys, [DateTime? anchor]) {
    if (activeDateKeys.isEmpty) return 0;

    final now = (anchor ?? DateTime.now()).toLocal();
    var cursor = DateTime(now.year, now.month, now.day);

    if (!activeDateKeys.contains(toDateKey(cursor))) {
      cursor = cursor.subtract(const Duration(days: 1));
      if (!activeDateKeys.contains(toDateKey(cursor))) {
        return 0;
      }
    }

    var streak = 0;
    while (activeDateKeys.contains(toDateKey(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  static bool isSameDay(DateTime a, DateTime b) {
    final al = a.toLocal();
    final bl = b.toLocal();
    return al.year == bl.year && al.month == bl.month && al.day == bl.day;
  }

  static bool isOverdue(DateTime dueDate, [DateTime? anchor]) {
    final now = (anchor ?? DateTime.now()).toLocal();
    final today = DateTime(now.year, now.month, now.day);
    final due = dueDate.toLocal();
    final dueDay = DateTime(due.year, due.month, due.day);
    return dueDay.isBefore(today);
  }
}
