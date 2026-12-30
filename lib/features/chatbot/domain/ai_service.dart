import '../data/chat_message_model.dart';

/// User-facing AI failure categories.
enum AiErrorType {
  offline,
  rateLimit,
  appCheckForbidden,
  notConfigured,
  unknown,
}

/// Typed exception thrown by [AiService] implementations.
class AiException implements Exception {
  const AiException(this.message, {this.type = AiErrorType.unknown});

  final String message;
  final AiErrorType type;

  @override
  String toString() => message;
}

/// Provider-agnostic AI tutoring contract.
abstract class AiService {
  /// Short label shown in Settings (e.g., `Firebase AI Logic`).
  String get providerName;

  /// Whether this backend is ready to send requests with current config.
  bool get isConfigured;

  /// Generates a complete response to [prompt] using optional prior [history].
  Future<String> generateReply({
    required String prompt,
    required List<ChatMessage> history,
  });

  /// Streams incremental text chunks as the model generates them so the UI
  /// feels instant instead of waiting for the full response.
  Stream<String> generateReplyStream({
    required String prompt,
    required List<ChatMessage> history,
  }) async* {
    yield await generateReply(prompt: prompt, history: history);
  }
}
