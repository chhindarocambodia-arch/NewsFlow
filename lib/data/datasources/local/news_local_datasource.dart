import '../../models/article_model.dart';
import '../../services/local/hive_service.dart';

class NewsLocalDataSource {
  Future<void> cacheArticles(String key, List<ArticleModel> articles) {
    final data = articles.map((e) => e.toJson()).toList();
    return HiveService.cacheArticles(key, data);
  }

  List<ArticleModel>? getCachedArticles(String key) {
    final data = HiveService.getCachedArticles(key);
    if (data != null) {
      return data.map((e) => ArticleModel.fromJson(e)).toList();
    }
    return null;
  }

  bool isCacheValid(String key) {
    return HiveService.isCacheValid(key);
  }
}
