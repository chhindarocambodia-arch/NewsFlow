import 'package:connectivity_plus/connectivity_plus.dart';
import '../../core/errors/failures.dart';
import '../../core/errors/exceptions.dart';
import '../../domain/entities/article_entity.dart';
import '../../domain/repositories/news_repository.dart';
import '../datasources/remote/news_remote_datasource.dart';
import '../datasources/local/news_local_datasource.dart';
import '../models/article_model.dart';

class NewsRepositoryImpl implements NewsRepository {
  final NewsRemoteDataSource _remoteDataSource;
  final NewsLocalDataSource _localDataSource;
  final Connectivity _connectivity;

  NewsRepositoryImpl(
    this._remoteDataSource,
    this._localDataSource,
    this._connectivity,
  );

  @override
  Future<({List<ArticleEntity> articles, Failure? failure})> getTopHeadlines({
    String? country,
    String? category,
    String? query,
    int page = 1,
    int pageSize = 20,
  }) async {
    final isOnline = await _checkConnectivity();
    if (!isOnline) {
      final cached = _localDataSource.getCachedArticles(
        _cacheKey(category: category, query: query),
      );
      if (cached != null) {
        final cachedList = cached.map(_toEntity).toList();
        return (
          articles: cachedList,
          failure: const NetworkFailure(),
        );
      }
      return (
        articles: <ArticleEntity>[],
        failure: const NetworkFailure(),
      );
    }

    try {
      final response = await _remoteDataSource.getTopHeadlines(
        country: country,
        category: category,
        query: query,
        page: page,
        pageSize: pageSize,
      );
      final List<ArticleEntity> entities =
          response.articles.map(_toEntity).toList();
      if (page == 1) {
        await _localDataSource.cacheArticles(
          _cacheKey(category: category, query: query),
          response.articles,
        );
      }
      return (articles: entities, failure: null);
    } on ServerException catch (e) {
      final cached = _localDataSource.getCachedArticles(
        _cacheKey(category: category, query: query),
      );
      if (cached != null) {
        final cachedList = cached.map(_toEntity).toList();
        return (articles: cachedList, failure: ServerFailure(e.message));
      }
      return (articles: <ArticleEntity>[], failure: ServerFailure(e.message));
    } catch (e) {
      return (articles: <ArticleEntity>[], failure: ServerFailure('Failed to fetch news: $e'));
    }
  }

  @override
  Future<({List<ArticleEntity> articles, Failure? failure})> searchNews({
    required String query,
    int page = 1,
    int pageSize = 20,
    String? sortBy,
  }) async {
    final isOnline = await _checkConnectivity();
    if (!isOnline) {
      final cached = _localDataSource.getCachedArticles(
        _cacheKey(query: query),
      );
      if (cached != null) {
        final cachedList = cached.map(_toEntity).toList();
        return (
          articles: cachedList,
          failure: const NetworkFailure(),
        );
      }
      return (
        articles: <ArticleEntity>[],
        failure: const NetworkFailure(),
      );
    }

    try {
      final response = await _remoteDataSource.searchNews(
        query: query,
        page: page,
        pageSize: pageSize,
        sortBy: sortBy,
      );
      final List<ArticleEntity> entities =
          response.articles.map(_toEntity).toList();
      if (page == 1) {
        await _localDataSource.cacheArticles(
          _cacheKey(query: query),
          response.articles,
        );
      }
      return (articles: entities, failure: null);
    } on ServerException catch (e) {
      return (articles: <ArticleEntity>[], failure: ServerFailure(e.message));
    } catch (e) {
      return (articles: <ArticleEntity>[], failure: ServerFailure('Failed to search news: $e'));
    }
  }

  Future<bool> _checkConnectivity() async {
    try {
      final result = await _connectivity.checkConnectivity();
      return result.any((r) => r != ConnectivityResult.none);
    } catch (_) {
      return true;
    }
  }

  String _cacheKey({String? category, String? query}) {
    if (category != null) return 'category_$category';
    if (query != null) return 'search_$query';
    return 'top_headlines';
  }

  ArticleEntity _toEntity(ArticleModel model) {
    return ArticleEntity(
      sourceId: model.source.id,
      sourceName: model.source.name,
      author: model.author,
      title: model.title,
      description: model.description,
      url: model.url,
      urlToImage: model.urlToImage,
      publishedAt: model.publishedAt,
      content: model.content,
    );
  }
}
