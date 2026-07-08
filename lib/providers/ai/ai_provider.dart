import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/errors/exceptions.dart';
import '../../core/errors/failures.dart';
import '../../data/services/remote/ai_service.dart';

final aiServiceProvider = Provider<AiService>((ref) {
  return AiService();
});

class AiState {
  final bool isLoading;
  final String? summary;
  final String? response;
  final String? translation;
  final String? translationLanguage;
  final List<String>? recommendations;
  final bool recommendationsLoading;
  final Failure? failure;
  final String? message;

  const AiState({
    this.isLoading = false,
    this.summary,
    this.response,
    this.translation,
    this.translationLanguage,
    this.recommendations,
    this.recommendationsLoading = false,
    this.failure,
    this.message,
  });

  AiState copyWith({
    bool? isLoading,
    Object? summary = _sentinel,
    Object? response = _sentinel,
    Object? translation = _sentinel,
    Object? translationLanguage = _sentinel,
    Object? recommendations = _sentinel,
    bool? recommendationsLoading,
    Object? failure = _sentinel,
    Object? message = _sentinel,
  }) {
    return AiState(
      isLoading: isLoading ?? this.isLoading,
      summary: identical(summary, _sentinel) ? this.summary : summary as String?,
      response: identical(response, _sentinel) ? this.response : response as String?,
      translation: identical(translation, _sentinel) ? this.translation : translation as String?,
      translationLanguage: identical(translationLanguage, _sentinel) ? this.translationLanguage : translationLanguage as String?,
      recommendations: identical(recommendations, _sentinel) ? this.recommendations : recommendations as List<String>?,
      recommendationsLoading: recommendationsLoading ?? this.recommendationsLoading,
      failure: identical(failure, _sentinel) ? this.failure : failure as Failure?,
      message: identical(message, _sentinel) ? this.message : message as String?,
    );
  }

  static const _sentinel = Object();
}

class AiNotifier extends StateNotifier<AiState> {
  final AiService _aiService;

  AiNotifier(this._aiService) : super(const AiState());

  Future<void> summarizeArticle({
    required String title,
    String? description,
    String? content,
  }) async {
    state = state.copyWith(isLoading: true, failure: null, summary: null, message: null);
    try {
      final summary = await _aiService.summarizeArticle(
        title: title,
        description: description,
        content: content,
      );
      state = state.copyWith(isLoading: false, summary: summary);
    } on ServerException catch (e) {
      state = state.copyWith(
        isLoading: false,
        failure: ServerFailure(e.message),
        message: e.message,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        message: e.toString(),
      );
    }
  }

  Future<void> chat({
    required List<Map<String, String>> messages,
  }) async {
    state = state.copyWith(isLoading: true, failure: null, response: null, message: null);
    try {
      final response = await _aiService.chat(messages: messages);
      state = state.copyWith(isLoading: false, response: response);
    } on ServerException catch (e) {
      state = state.copyWith(
        isLoading: false,
        failure: ServerFailure(e.message),
        message: e.message,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        message: e.toString(),
      );
    }
  }

  Future<void> translateArticle({
    required String text,
    required String targetLanguage,
  }) async {
    state = state.copyWith(isLoading: true, failure: null, translation: null, message: null, translationLanguage: null);
    try {
      final translation = await _aiService.translateArticle(
        text: text,
        targetLanguage: targetLanguage,
      );
      state = state.copyWith(isLoading: false, translation: translation, translationLanguage: targetLanguage);
    } on ServerException catch (e) {
      state = state.copyWith(
        isLoading: false,
        failure: ServerFailure(e.message),
        message: e.message,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        message: e.toString(),
      );
    }
  }

  Future<void> getRecommendations({
    required List<String> interests,
    required List<String> historyTitles,
  }) async {
    state = state.copyWith(recommendationsLoading: true, recommendations: null);
    try {
      final response = await _aiService.recommendArticles(
        interests: interests,
        historyTitles: historyTitles,
      );
      final parsed = _parseRecommendations(response);
      state = state.copyWith(recommendationsLoading: false, recommendations: parsed);
    } catch (e) {
      state = state.copyWith(recommendationsLoading: false, recommendations: []);
    }
  }

  List<String> _parseRecommendations(String response) {
    try {
      final json = response.replaceAll(RegExp(r'^```json\s*|\s*```$'), '');
      final list = jsonDecode(json) as List;
      return list.map((e) => e.toString()).toList();
    } catch (_) {
      return response
          .split(RegExp(r'\n|,|•'))
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty && s.length > 5)
          .toList();
    }
  }

  void clear() {
    state = const AiState();
  }
}

final aiProvider = StateNotifierProvider<AiNotifier, AiState>((ref) {
  final aiService = ref.watch(aiServiceProvider);
  return AiNotifier(aiService);
});
