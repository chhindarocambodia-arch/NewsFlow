import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../../../core/errors/exceptions.dart';

class AiService {
  final Dio _dio;

  AiService() : _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 30),
    receiveTimeout: const Duration(seconds: 60),
  ));

  String? get _apiKey => dotenv.env['AI_API_KEY'];
  String get _apiUrl => dotenv.env['AI_API_URL'] ?? 'https://api.openai.com/v1/chat/completions';
  String get _model => dotenv.env['AI_MODEL'] ?? 'gpt-4o-mini';

  Future<String> _sendMessage(List<Map<String, String>> messages, {double temperature = 0.3, int maxTokens = 500}) async {
    if (_apiKey == null || _apiKey!.isEmpty) {
      throw ServerException(message: 'AI_API_KEY not configured in .env file');
    }

    try {
      final response = await _dio.post(
        _apiUrl,
        options: Options(headers: {
          'Authorization': 'Bearer $_apiKey',
          'Content-Type': 'application/json',
        }),
        data: {
          'model': _model,
          'messages': messages,
          'temperature': temperature,
          'max_tokens': maxTokens,
        },
      );

      final data = response.data;
      if (data['choices'] != null && data['choices'].isNotEmpty) {
        return data['choices'][0]['message']['content']?.toString().trim() ?? '';
      }
      throw ServerException(message: 'No response from AI');
    } on DioException catch (e) {
      if (e.response != null) {
        final msg = e.response?.data?['error']?['message']?.toString() ?? 'AI request failed';
        throw ServerException(message: msg);
      }
      throw ServerException(message: 'Failed to connect to AI service');
    }
  }

  Future<String> summarizeArticle({
    required String title,
    String? description,
    String? content,
  }) async {
    String text = [title, description, content]
        .where((s) => s != null && s.isNotEmpty)
        .join('\n\n')
        .trim();

    if (text.length > 8000) {
      text = text.substring(0, 8000);
    }

    return _sendMessage([
      {
        'role': 'system',
        'content': 'You are a helpful news assistant. Summarize the following news article in 3-4 concise bullet points in the same language as the article. Focus on key facts and main takeaways.',
      },
      {
        'role': 'user',
        'content': 'Summarize this article:\n\n$text',
      },
    ]);
  }

  Future<String> chat({
    required List<Map<String, String>> messages,
    String systemPrompt = 'You are a helpful AI assistant for the NewsFlow app. Answer questions about the app, news, and general topics concisely and accurately.',
  }) async {
    final allMessages = [
      {'role': 'system', 'content': systemPrompt},
      ...messages,
    ];
    return _sendMessage(allMessages, temperature: 0.7, maxTokens: 1000);
  }

  Future<String> recommendArticles({
    required List<String> interests,
    required List<String> historyTitles,
  }) async {
    final historyStr = historyTitles.isEmpty
        ? 'No reading history yet.'
        : historyTitles.take(10).map((t) => '- $t').join('\n');
    final interestsStr = interests.isEmpty ? 'General' : interests.join(', ');

    return _sendMessage([
      {
        'role': 'system',
        'content': 'You are a news recommendation engine. Based on the user\'s interests and reading history, suggest 5 specific news topics or article ideas they would enjoy. Return ONLY a JSON array of strings, each being a specific search query or topic. No markdown, no explanations.',
      },
      {
        'role': 'user',
        'content': 'Interests: $interestsStr\n\nRecent reading history:\n$historyStr\n\nSuggest 5 news topics I should read about.',
      },
    ], temperature: 0.4, maxTokens: 500);
  }

  Future<String> translateArticle({
    required String text,
    required String targetLanguage,
  }) async {
    final truncated = text.length > 6000 ? text.substring(0, 6000) : text;
    return _sendMessage([
      {
        'role': 'system',
        'content': 'You are a professional translator. Translate the following text to $targetLanguage. Preserve the original formatting, tone, and meaning. Return only the translation without any explanations.',
      },
      {
        'role': 'user',
        'content': truncated,
      },
    ]);
  }
}
