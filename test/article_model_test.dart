import 'package:flutter_test/flutter_test.dart';
import 'package:newsflow/data/models/article_model.dart';

void main() {
  group('ArticleModel', () {
    test('fromJson creates model correctly', () {
      final json = {
        'source': {'id': '1', 'name': 'Test Source'},
        'author': 'John Doe',
        'title': 'Test Article',
        'description': 'A test description',
        'url': 'https://example.com',
        'urlToImage': 'https://example.com/image.jpg',
        'publishedAt': '2024-01-01T00:00:00Z',
        'content': 'Test content',
      };

      final model = ArticleModel.fromJson(json);

      expect(model.source.id, '1');
      expect(model.source.name, 'Test Source');
      expect(model.author, 'John Doe');
      expect(model.title, 'Test Article');
      expect(model.description, 'A test description');
      expect(model.url, 'https://example.com');
      expect(model.urlToImage, 'https://example.com/image.jpg');
      expect(model.publishedAt, DateTime.utc(2024, 1, 1));
      expect(model.content, 'Test content');
    });

    test('fromJson handles null values', () {
      final json = {
        'source': {'id': null, 'name': null},
        'title': 'Test Article',
        'url': 'https://example.com',
        'publishedAt': null,
      };

      final model = ArticleModel.fromJson(json);

      expect(model.source.id, null);
      expect(model.source.name, 'Unknown');
      expect(model.title, 'Test Article');
      expect(model.author, null);
    });

    test('toJson produces correct map', () {
      final model = ArticleModel(
        source: Source(id: '1', name: 'Test'),
        author: 'Author',
        title: 'Title',
        description: 'Desc',
        url: 'https://url.com',
        urlToImage: 'https://url.com/img.jpg',
        publishedAt: DateTime.utc(2024, 1, 1),
        content: 'Content',
      );

      final json = model.toJson();

      expect(json['title'], 'Title');
      expect(json['source']['name'], 'Test');
      expect(json['url'], 'https://url.com');
    });

    test('copyWith preserves unchanged fields', () {
      final model = ArticleModel(
        source: Source(id: '1', name: 'Test'),
        author: 'Author',
        title: 'Title',
        description: 'Desc',
        url: 'https://url.com',
        urlToImage: 'https://url.com/img.jpg',
        publishedAt: DateTime.utc(2024, 1, 1),
        content: 'Content',
      );

      final copy = model.copyWith(title: 'New Title');

      expect(copy.title, 'New Title');
      expect(copy.author, 'Author');
      expect(copy.source.name, 'Test');
    });
  });

  group('Source', () {
    test('fromJson handles missing id', () {
      final json = {'name': 'Test Source'};
      final source = Source.fromJson(json);
      expect(source.id, null);
      expect(source.name, 'Test Source');
    });
  });
}
