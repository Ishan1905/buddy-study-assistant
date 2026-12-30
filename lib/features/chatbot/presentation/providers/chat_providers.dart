import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/chat_message_model.dart';
import '../../data/chat_repository.dart';
import '../../data/firebase_ai_service.dart';
import '../../data/rest_ai_service.dart';
import '../../domain/ai_service.dart';

/// SINGLE PROVIDER FILE to switch between Firebase AI Logic (default) and the
/// documented REST fallback (`--dart-define=USE_REST_AI_FALLBACK=true
/// --dart-define=AI_API_KEY=...`).
final aiServiceProvider = Provider<AiService>((ref) {
  if (AppConstants.useRestAiFallback) {
    return RestAiService();
  }
  return FirebaseAiService();
});

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  return ChatRepository();
});

final chatMessagesStreamProvider = StreamProvider<List<ChatMessage>>((ref) {
  final uid = ref.watch(authStateProvider).asData?.value?.uid;
  if (uid == null) {
    return Stream<List<ChatMessage>>.value(const <ChatMessage>[]);
  }
  return ref.watch(chatRepositoryProvider).watchMessages(uid);
});

/// UI state for in-flight AI tutor requests (live streamed text + error/retry).
@immutable
class ChatSendState {
  const ChatSendState({
    this.isSending = false,
    this.streamingText = '',
    this.errorMessage,
    this.failedPrompt,
  });

  final bool isSending;
  final String streamingText;
  final String? errorMessage;
  final String? failedPrompt;

  bool get hasError => errorMessage != null;
  bool get hasStreamingText => streamingText.isNotEmpty;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is ChatSendState &&
            runtimeType == other.runtimeType &&
            isSending == other.isSending &&
            streamingText == other.streamingText &&
            errorMessage == other.errorMessage &&
            failedPrompt == other.failedPrompt;
  }

  @override
  int get hashCode =>
      Object.hash(isSending, streamingText, errorMessage, failedPrompt);
}

/// Non-idempotent chat controller with Riverpod 3.x auto-retry disabled.
final chatControllerProvider =
    NotifierProvider<ChatController, ChatSendState>(
  ChatController.new,
  retry: (retryCount, error) => null,
);

class ChatController extends Notifier<ChatSendState> {
  static const Duration _aiTimeout = Duration(seconds: 15);
  int _activeRequestId = 0;

  @override
  ChatSendState build() => const ChatSendState();

  /// Cancels the in-flight request UI immediately so the user is never stuck.
  void cancelPending() {
    debugPrint('[AI Tutor] cancelPending() called');
    _activeRequestId++;
    if (state.isSending) {
      state = const ChatSendState();
    }
  }

  Future<void> sendMessage(
    String rawPrompt, {
    bool isRetry = false,
  }) async {
    final prompt = rawPrompt.trim();
    if (prompt.isEmpty || state.isSending) return;

    final requestId = ++_activeRequestId;
    final uid = ref.read(authStateProvider).asData?.value?.uid;
    debugPrint(
      '[AI Tutor] 1. sendMessage start (requestId=$requestId, uid=$uid, '
      'isRetry=$isRetry, model=${AppConstants.geminiModelName})',
    );
    if (uid == null) {
      debugPrint('[AI Tutor] Aborted: uid is null');
      state = ChatSendState(
        errorMessage: 'Please sign in again before sending messages.',
        failedPrompt: prompt,
      );
      return;
    }

    final repo = ref.read(chatRepositoryProvider);
    final aiService = ref.read(aiServiceProvider);
    var currentHistory =
        ref.read(chatMessagesStreamProvider).asData?.value ??
            const <ChatMessage>[];
    if (isRetry &&
        currentHistory.isNotEmpty &&
        currentHistory.last.isUser &&
        currentHistory.last.content.trim() == prompt) {
      currentHistory = currentHistory.sublist(0, currentHistory.length - 1);
    }

    state = const ChatSendState(isSending: true);
    String? errorToDisplay;

    try {
      // Do NOT block the outgoing AI call on Firestore's WebChannel ACK.
      // Previously, awaiting repo.addMessage() could hang forever on Web
      // before any Gemini request was ever fired.
      if (!isRetry) {
        debugPrint('[AI Tutor] 2. writing user message to Firestore (non-blocking)');
        unawaited(
          repo
              .addMessage(uid, role: ChatRole.user, content: prompt)
              .timeout(const Duration(seconds: 8))
              .then((_) {
            debugPrint('[AI Tutor] 2b. user message write acknowledged');
          }).catchError((Object e) {
            debugPrint('[AI Tutor] 2b. user message write error (non-fatal): $e');
          }),
        );
      }

      debugPrint('[AI Tutor] 3. calling aiService.generateReplyStream(...)');
      final buffer = StringBuffer();
      var chunkCount = 0;

      await () async {
        await for (final chunk in aiService.generateReplyStream(
          prompt: prompt,
          history: currentHistory,
        )) {
          if (!ref.mounted || requestId != _activeRequestId) return;
          chunkCount++;
          if (chunkCount == 1) {
            debugPrint('[AI Tutor] 4. received first chunk (${chunk.length} chars)');
          }
          buffer.write(chunk);
          state = ChatSendState(
            isSending: true,
            streamingText: buffer.toString(),
          );
        }
      }()
          .timeout(_aiTimeout);

      if (!ref.mounted || requestId != _activeRequestId) return;

      final finalReply = buffer.toString().trim();
      debugPrint(
        '[AI Tutor] 5. stream complete (chunks=$chunkCount, length=${finalReply.length})',
      );
      if (finalReply.isEmpty) {
        throw const AiException(
          'The AI tutor returned an empty response. Please try rephrasing.',
        );
      }

      debugPrint('[AI Tutor] 6. saving assistant reply to Firestore');
      try {
        await repo
            .addMessage(uid, role: ChatRole.assistant, content: finalReply)
            .timeout(const Duration(seconds: 8));
        debugPrint('[AI Tutor] 6b. assistant reply saved');
      } catch (writeError) {
        debugPrint(
          '[AI Tutor] 6b. assistant reply write error (non-fatal): $writeError',
        );
      }
    } on TimeoutException catch (error, stackTrace) {
      debugPrint('[AI Tutor] TIMEOUT after ${_aiTimeout.inSeconds}s: $error\n$stackTrace');
      errorToDisplay =
          'AI request timed out after ${_aiTimeout.inSeconds}s. Check that '
          'Firebase AI Logic (${AppConstants.geminiModelName}) is enabled and '
          'App Check is not blocking Web requests.';
    } on AiException catch (error, stackTrace) {
      debugPrint('[AI Tutor] AiException: ${error.message}\n$stackTrace');
      errorToDisplay = error.message;
    } catch (error, stackTrace) {
      debugPrint('[AI Tutor] RAW EXCEPTION: $error\n$stackTrace');
      errorToDisplay =
          'AI error: ${error.toString().split('\n').first}';
    } finally {
      debugPrint(
        '[AI Tutor] 7. finally -> clearing Thinking state '
        '(mounted=${ref.mounted}, requestMatch=${requestId == _activeRequestId}, '
        'hasError=${errorToDisplay != null})',
      );
      if (ref.mounted && requestId == _activeRequestId) {
        state = errorToDisplay != null
            ? ChatSendState(
                isSending: false,
                errorMessage: errorToDisplay,
                failedPrompt: prompt,
              )
            : const ChatSendState(isSending: false);
      }
    }
  }

  Future<void> retryLast() async {
    final failedPrompt = state.failedPrompt;
    if (failedPrompt == null) return;
    await sendMessage(failedPrompt, isRetry: true);
  }

  void dismissError() {
    state = const ChatSendState();
  }

  Future<void> clearChat() async {
    final uid = ref.read(authStateProvider).asData?.value?.uid;
    if (uid == null) return;
    await ref.read(chatRepositoryProvider).clearChat(uid);
    if (!ref.mounted) return;
    state = const ChatSendState();
  }
}
