import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/errors/exceptions.dart';
import '../../models/articles_response.dart';

class NewsApiService {
  late final Dio _dio;
  final String _apiKey;
  final String _proxyUrl;

  NewsApiService() : _apiKey = dotenv.env['NEWS_API_KEY'] ?? '', _proxyUrl = dotenv.env['NEWS_API_PROXY_URL'] ?? '' {
    if (_apiKey.isEmpty) {
      throw ServerException(message: 'NEWS_API_KEY not found in .env file');
    }

    _dio = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
    ));
    if (kDebugMode) {
      _dio.interceptors.add(LogInterceptor(
        requestBody: true,
        responseBody: true,
      ));
    }
  }

  Future<ArticlesResponse> getTopHeadlines({
    String? country,
    String? category,
    String? query,
    int page = 1,
    int pageSize = 20,
  }) async {
    try {
      final params = <String, String>{
        'apiKey': _apiKey,
        'country': country ?? 'us',
        'page': page.toString(),
        'pageSize': pageSize.toString(),
        if (category != null) 'category': category,
        if (query != null) 'q': query,
      };

      final url = _buildUrl(ApiConstants.topHeadlines, params);
      final response = await _dio.get(url);
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw ServerException(message: 'Unexpected response format from NewsAPI');
      }
      return ArticlesResponse.fromJson(data);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<ArticlesResponse> searchNews({
    required String query,
    int page = 1,
    int pageSize = 20,
    String? sortBy,
  }) async {
    try {
      final params = <String, String>{
        'apiKey': _apiKey,
        'q': query,
        'page': page.toString(),
        'pageSize': pageSize.toString(),
        if (sortBy != null) 'sortBy': sortBy,
      };

      final url = _buildUrl(ApiConstants.everything, params);
      final response = await _dio.get(url);
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw ServerException(message: 'Unexpected response format from NewsAPI');
      }
      return ArticlesResponse.fromJson(data);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  String _buildUrl(String endpoint, Map<String, String> params) {
    final fullUrl = '${ApiConstants.baseUrl}$endpoint?${Uri(queryParameters: params).query}';

    if (kIsWeb) {
      final proxy = _proxyUrl.isNotEmpty ? _proxyUrl : 'https://corsproxy.io/?';
      return '$proxy${Uri.encodeFull(fullUrl)}';
    }

    return fullUrl;
  }

  ServerException _handleDioError(DioException e) {
    final errorMsg = e.message ?? '';

    if (errorMsg.contains('XMLHttpRequest') || errorMsg.contains('CORS')) {
      return ServerException(
        message: 'CORS blocked by browser. Deploy the Cloudflare Worker from proxy/ folder for production.',
        statusCode: 0,
      );
    }

    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return ServerException(message: 'Connection timed out. Check your internet.');
      case DioExceptionType.connectionError:
        return ServerException(message: 'No internet connection');
      case DioExceptionType.badResponse:
        final statusCode = e.response?.statusCode ?? 500;
        final body = e.response?.data;
        String apiMsg = _getErrorMessage(statusCode);
        if (apiMsg.startsWith('Something went wrong') && body is Map<String, dynamic> && body['message'] is String) {
          apiMsg = '${body['message']}';
        }
        return ServerException(message: apiMsg, statusCode: statusCode);
      default:
        final msg = e.message ?? 'An unexpected error occurred';
        return ServerException(message: msg);
    }
  }

  String _getErrorMessage(int statusCode) {
    switch (statusCode) {
      case 400:
        return 'Bad request — check your search query';
      case 401:
        return 'Invalid API key. Check your .env file.';
      case 404:
        return 'Resource not found';
      case 429:
        return 'Rate limit exceeded. Wait a moment and try again.';
      case 500:
        return 'NewsAPI server error. Try again later.';
      default:
        return 'Something went wrong (Error $statusCode)';
    }
  }
}
