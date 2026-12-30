import 'dart:async';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../../../core/constants/app_constants.dart';
import '../domain/ai_service.dart';
import 'chat_message_model.dart';

/// Default AI backend backed by Firebase AI Logic (Gemini Developer API).
///
/// Enforces explicit timeouts on every call so the chat UI can never hang
/// indefinitely in a `Thinking...` state.
class FirebaseAiService implements AiService {
  FirebaseAiService({GenerativeModel? model}) : _injectedModel = model;

  static const int _maxHistoryMessages = 8;
  static const Duration _streamFirstChunkTimeout = Duration(seconds: 15);
  static const Duration _fallbackTimeout = Duration(seconds: 20);

  final GenerativeModel? _injectedModel;
  GenerativeModel? _fastModel;
  GenerativeModel? _standardModel;

  @override
  String get providerName => 'Gemini 3.5 Flash Lite';

  @override
  bool get isConfigured => Firebase.apps.isNotEmpty;

  GenerativeModel _getFastModel() {
    if (_injectedModel != null) return _injectedModel;
    return _fastModel ??= FirebaseAI.googleAI().generativeModel(
      model: AppConstants.geminiModelName,
      systemInstruction: Content.system(AppConstants.aiSystemInstruction),
      generationConfig: GenerationConfig(
        maxOutputTokens: 1024,
        thinkingConfig: ThinkingConfig.withThinkingBudget(0),
      ),
    );
  }

  GenerativeModel _getStandardModel() {
    if (_injectedModel != null) return _injectedModel;
    return _standardModel ??= FirebaseAI.googleAI().generativeModel(
      model: AppConstants.geminiModelName,
      systemInstruction: Content.system(AppConstants.aiSystemInstruction),
      generationConfig: GenerationConfig(
        maxOutputTokens: 1024,
      ),
    );
  }

  @override
  Future<String> generateReply({
    required String prompt,
    required List<ChatMessage> history,
  }) async {
    final buffer = StringBuffer();
    await for (final chunk in generateReplyStream(
      prompt: prompt,
      history: history,
    )) {
      buffer.write(chunk);
    }
    final text = buffer.toString().trim();
    if (text.isEmpty) {
      throw const AiException(
        'The AI tutor returned an empty response. Please try rephrasing.',
      );
    }
    return text;
  }

  @override
  Stream<String> generateReplyStream({
    required String prompt,
    required List<ChatMessage> history,
  }) async* {
    if (!isConfigured) {
      throw const AiException(
        'Firebase is not configured yet. Complete `flutterfire configure` or '
        'switch to the REST fallback with --dart-define=AI_API_KEY=...',
        type: AiErrorType.notConfigured,
      );
    }

    final recentHistory = _buildHistoryContents(history);

    // 1. Try fast streaming with thinkingBudget: 0 and a strict timeout.
    var emittedAny = false;
    try {
      final chat = _getFastModel().startChat(history: recentHistory);
      await for (final chunk in chat
          .sendMessageStream(Content.text(prompt))
          .timeout(_streamFirstChunkTimeout)) {
        final text = chunk.text;
        if (text != null && text.isNotEmpty) {
          emittedAny = true;
          yield text;
        }
      }
      if (emittedAny) return;
    } catch (error, stackTrace) {
      debugPrint(
        'Fast stream failed or timed out, trying standard fallback: $error\n$stackTrace',
      );
      if (emittedAny) {
        throw _mapError(error);
      }
    }

    // 2. Reliable non-thinking-config fallback with strict timeout.
    try {
      final fallbackChat = _getStandardModel().startChat(history: recentHistory);
      final response = await fallbackChat
          .sendMessage(Content.text(prompt))
          .timeout(_fallbackTimeout);
      final text = response.text?.trim();
      if (text == null || text.isEmpty) {
        throw const AiException(
          'The AI tutor returned an empty response. Please try rephrasing.',
        );
      }
      yield text;
    } on TimeoutException {
      throw const AiException(
        'Request timed out. Verify Firebase AI Logic (Gemini Developer API) is '
        'enabled in Firebase Console and App Check is configured for this platform '
        '(or run with --dart-define=USE_REST_AI_FALLBACK=true --dart-define=AI_API_KEY=YOUR_KEY).',
        type: AiErrorType.offline,
      );
    } on AiException {
      rethrow;
    } catch (error, stackTrace) {
      debugPrint('FirebaseAI standard fallback failed: $error\n$stackTrace');
      throw _mapError(error);
    }
  }

  List<Content> _buildHistoryContents(List<ChatMessage> history) {
    var trimmed = history.length > _maxHistoryMessages
        ? history.sublist(history.length - _maxHistoryMessages)
        : List<ChatMessage>.of(history);
    // Gemini chat history must begin with a user turn.
    while (trimmed.isNotEmpty && !trimmed.first.isUser) {
      trimmed = trimmed.sublist(1);
    }
    return trimmed
        .map(
          (message) => message.isUser
              ? Content.text(message.content)
              : Content.model(<Part>[TextPart(message.content)]),
        )
        .toList(growable: true);
  }

  AiException _mapError(Object error) {
    final raw = error.toString();
    final message = raw.toLowerCase();

    if (error is TimeoutException || message.contains('timeout')) {
      return const AiException(
        'Request timed out. Verify Firebase AI Logic is enabled and App Check '
        'is configured (or use --dart-define=USE_REST_AI_FALLBACK=true --dart-define=AI_API_KEY=...).',
        type: AiErrorType.offline,
      );
    }

    if (message.contains('appcheck') ||
        message.contains('app check') ||
        message.contains('403') ||
        message.contains('permission_denied') ||
        message.contains('attestation')) {
      return const AiException(
        'App Check blocked this request (403). Verify your debug token / '
        'reCAPTCHA key is registered in Firebase Console > App Check.',
        type: AiErrorType.appCheckForbidden,
      );
    }

    if (message.contains('429') ||
        message.contains('quota') ||
        message.contains('rate limit') ||
        message.contains('resource_exhausted')) {
      return const AiException(
        'Rate limit reached for the Gemini API. Please wait a few seconds and retry.',
        type: AiErrorType.rateLimit,
      );
    }

    if (message.contains('socketexception') ||
        message.contains('network') ||
        message.contains('failed host lookup') ||
        message.contains('offline')) {
      return const AiException(
        'You appear to be offline. Check your internet connection and retry.',
        type: AiErrorType.offline,
      );
    }

    final firstLine = raw.split('\n').first.trim();
    final preview =
        firstLine.length > 140 ? '${firstLine.substring(0, 140)}...' : firstLine;
    return AiException('AI error: $preview');
  }
}
