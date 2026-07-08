import '../entities/article_entity.dart';
import '../../core/errors/failures.dart';

abstract class NewsRepository {
  Future<({List<ArticleEntity> articles, Failure? failure})> getTopHeadlines({
    String? country,
    String? category,
    String? query,
    int page = 1,
    int pageSize = 20,
  });

  Future<({List<ArticleEntity> articles, Failure? failure})> searchNews({
    required String query,
    int page = 1,
    int pageSize = 20,
    String? sortBy,
  });
}
