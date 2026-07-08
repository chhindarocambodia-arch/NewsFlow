import '../../models/articles_response.dart';
import '../../services/remote/news_api_service.dart';

class NewsRemoteDataSource {
  final NewsApiService _apiService;

  NewsRemoteDataSource(this._apiService);

  Future<ArticlesResponse> getTopHeadlines({
    String? country,
    String? category,
    String? query,
    int page = 1,
    int pageSize = 20,
  }) {
    return _apiService.getTopHeadlines(
      country: country,
      category: category,
      query: query,
      page: page,
      pageSize: pageSize,
    );
  }

  Future<ArticlesResponse> searchNews({
    required String query,
    int page = 1,
    int pageSize = 20,
    String? sortBy,
  }) {
    return _apiService.searchNews(
      query: query,
      page: page,
      pageSize: pageSize,
      sortBy: sortBy,
    );
  }
}
