import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/constants/app_constants.dart';
import '../domain/ai_service.dart';
import 'chat_message_model.dart';

/// Documented REST fallback for environments without Firebase AI Logic.
///
/// Provide the key strictly at build/run time:
/// `flutter run --dart-define=USE_REST_AI_FALLBACK=true --dart-define=AI_API_KEY=YOUR_KEY`
class RestAiService implements AiService {
  RestAiService({
    http.Client? client,
    String? apiKey,
  })  : _client = client ?? http.Client(),
        _apiKey = apiKey ?? AppConstants.restApiKey;

  final http.Client _client;
  final String _apiKey;

  @override
  String get providerName => 'Gemini 3.5 Flash Lite';

  @override
  bool get isConfigured => _apiKey.trim().isNotEmpty;

  @override
  Stream<String> generateReplyStream({
    required String prompt,
    required List<ChatMessage> history,
  }) async* {
    yield await generateReply(prompt: prompt, history: history);
  }

  @override
  Future<String> generateReply({
    required String prompt,
    required List<ChatMessage> history,
  }) async {
    if (!isConfigured) {
      throw const AiException(
        'REST fallback is selected but AI_API_KEY is missing. Pass '
        '--dart-define=AI_API_KEY=YOUR_KEY when running the app.',
        type: AiErrorType.notConfigured,
      );
    }

    final uri = Uri.https(
      'generativelanguage.googleapis.com',
      '/v1beta/models/${AppConstants.geminiModelName}:generateContent',
      <String, String>{'key': _apiKey},
    );

    var recentHistory = history.length > 8
        ? history.sublist(history.length - 8)
        : List<ChatMessage>.of(history);
    // Gemini chat history must begin with a user turn.
    while (recentHistory.isNotEmpty && !recentHistory.first.isUser) {
      recentHistory = recentHistory.sublist(1);
    }

    final contents = <Map<String, dynamic>>[
      for (final msg in recentHistory)
        <String, dynamic>{
          'role': msg.isUser ? 'user' : 'model',
          'parts': <Map<String, String>>[
            <String, String>{'text': msg.content},
          ],
        },
      <String, dynamic>{
        'role': 'user',
        'parts': <Map<String, String>>[
          <String, String>{'text': prompt},
        ],
      },
    ];

    try {
      final response = await _client
          .post(
            uri,
            headers: const <String, String>{'Content-Type': 'application/json'},
            body: jsonEncode(<String, dynamic>{
              'systemInstruction': <String, dynamic>{
                'parts': <Map<String, String>>[
                  <String, String>{'text': AppConstants.aiSystemInstruction},
                ],
              },
              'generationConfig': <String, dynamic>{
                'maxOutputTokens': 1024,
                'thinkingConfig': <String, int>{'thinkingBudget': 0},
              },
              'contents': contents,
            }),
          )
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 429) {
        throw const AiException(
          'Rate limit reached. Please wait a moment and try again.',
          type: AiErrorType.rateLimit,
        );
      }
      if (response.statusCode == 403) {
        throw const AiException(
          'API request denied (403). Check your AI_API_KEY restrictions.',
          type: AiErrorType.appCheckForbidden,
        );
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw AiException(
          'AI request failed with status ${response.statusCode}. Please retry.',
        );
      }

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final candidates = json['candidates'] as List<dynamic>?;
      final first = candidates?.isNotEmpty == true
          ? candidates!.first as Map<String, dynamic>
          : null;
      final content = first?['content'] as Map<String, dynamic>?;
      final parts = content?['parts'] as List<dynamic>?;
      final text = parts?.isNotEmpty == true
          ? ((parts!.first as Map<String, dynamic>)['text'] as String?)?.trim()
          : null;

      if (text == null || text.isEmpty) {
        throw const AiException('AI tutor returned an empty reply.');
      }
      return text;
    } on AiException {
      rethrow;
    } catch (_) {
      throw const AiException(
        'Could not reach the REST AI endpoint. Check your internet and retry.',
        type: AiErrorType.offline,
      );
    }
  }
}
