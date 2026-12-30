/// Centralized application constants.
///
/// The Gemini model name lives exclusively here so swapping models requires
/// editing a single line.
abstract final class AppConstants {
  static const String appName = 'BuDDy';
  static const String appTagline = 'Your AI Study Assistant';

  /// Single source of truth for the Gemini model used by both Firebase AI Logic
  /// and the optional REST fallback.
  static const String geminiModelName = 'gemini-3.5-flash-lite';

  /// REST fallback API key passed exclusively via:
  /// `flutter run --dart-define=AI_API_KEY=YOUR_KEY`
  static const String restApiKey = String.fromEnvironment('AI_API_KEY');

  /// Toggle to select the REST fallback instead of Firebase AI Logic.
  /// Prefer keeping this false when Firebase AI Logic + App Check are enabled.
  static const bool useRestAiFallback = bool.fromEnvironment(
    'USE_REST_AI_FALLBACK',
    defaultValue: false,
  );

  /// Study timer defaults.
  static const int defaultDailyGoalMinutes = 120;
  static const int pomodoroFocusSeconds = 25 * 60;
  static const int pomodoroBreakSeconds = 5 * 60;
  static const int minimumValidSessionSeconds = 10;

  /// SharedPreferences keys.
  static const String prefThemeMode = 'buddy_theme_mode';
  static const String prefTimerState = 'buddy_active_timer_state';

  /// Preset subjects for quick tagging across Tasks, Notes, and Timer.
  static const List<String> defaultSubjects = <String>[
    'General',
    'Mathematics',
    'Computer Science',
    'Physics',
    'Chemistry',
    'Biology',
    'History',
    'Literature',
    'Languages',
  ];

  /// Starter prompts displayed in an empty AI Tutor chat.
  static const List<String> starterPrompts = <String>[
    'Explain recursion simply with an example',
    'Debug my C++ loop that skips the last element',
    'Build a 2-hour revision plan for my exam',
    'Compare BFS and DFS with time complexity',
  ];

  /// System instruction tuned for academic & programming tutoring.
  static const String aiSystemInstruction = '''
You are BuDDy, a calm, encouraging, and precise AI study tutor specializing in STEM, computer science, and academic revision.
- Break explanations into clear, step-by-step points.
- When writing code, keep examples concise, idiomatic, and cleanly formatted in fenced markdown code blocks with the language tag.
- Explicitly point out common pitfalls or edge cases.
- When a student asks for a study plan, produce a realistic time-blocked schedule with short breaks.
- If a question is ambiguous, answer the most likely interpretation and briefly note any assumptions.
''';
}
