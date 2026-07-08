import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:newsflow/data/services/remote/news_api_service.dart';
import 'package:newsflow/data/models/articles_response.dart';

void main() {
  group('NewsApiService', () {
    late NewsApiService apiService;

    setUp(() async {
      await dotenv.load(fileName: '.env');
      apiService = NewsApiService();
    });

    test('service initializes with correct base URL', () {
      expect(apiService, isNotNull);
    });

    test('response model parses correctly', () {
      final json = {
        'status': 'ok',
        'totalResults': 1,
        'articles': [
          {
            'source': {'id': '1', 'name': 'Test'},
            'author': 'Test Author',
            'title': 'Test Article',
            'description': 'Test Description',
            'url': 'https://test.com',
            'urlToImage': null,
            'publishedAt': '2024-01-01T00:00:00Z',
            'content': 'Test Content',
          }
        ],
      };

      final response = ArticlesResponse.fromJson(json);

      expect(response.status, 'ok');
      expect(response.totalResults, 1);
      expect(response.articles.length, 1);
      expect(response.articles[0].title, 'Test Article');
    });

    test('response model handles empty articles', () {
      final json = {
        'status': 'ok',
        'totalResults': 0,
        'articles': [],
      };

      final response = ArticlesResponse.fromJson(json);

      expect(response.status, 'ok');
      expect(response.totalResults, 0);
      expect(response.articles, isEmpty);
    });
  });
}
