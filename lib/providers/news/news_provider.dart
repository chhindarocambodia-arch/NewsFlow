import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../../core/errors/failures.dart';
import '../../data/repositories/news_repository_impl.dart';
import '../../data/datasources/remote/news_remote_datasource.dart';
import '../../data/datasources/local/news_local_datasource.dart';
import '../../data/services/remote/news_api_service.dart';
import '../../domain/entities/article_entity.dart';
import '../../domain/repositories/news_repository.dart';

final connectivityProvider = Provider<Connectivity>((ref) {
  return Connectivity();
});

final newsApiServiceProvider = Provider<NewsApiService>((ref) {
  return NewsApiService();
});

final newsRemoteDataSourceProvider = Provider<NewsRemoteDataSource>((ref) {
  return NewsRemoteDataSource(ref.watch(newsApiServiceProvider));
});

final newsLocalDataSourceProvider = Provider<NewsLocalDataSource>((ref) {
  return NewsLocalDataSource();
});

final newsRepositoryProvider = Provider<NewsRepository>((ref) {
  return NewsRepositoryImpl(
    ref.watch(newsRemoteDataSourceProvider),
    ref.watch(newsLocalDataSourceProvider),
    ref.watch(connectivityProvider),
  );
});

enum NewsStatus { initial, loading, loaded, error }

class NewsState {
  final NewsStatus status;
  final List<ArticleEntity> articles;
  final Failure? failure;
  final bool hasMore;
  final int currentPage;

  const NewsState({
    this.status = NewsStatus.initial,
    this.articles = const [],
    this.failure,
    this.hasMore = true,
    this.currentPage = 1,
  });

  NewsState copyWith({
    NewsStatus? status,
    List<ArticleEntity>? articles,
    Failure? failure,
    bool? hasMore,
    int? currentPage,
  }) {
    return NewsState(
      status: status ?? this.status,
      articles: articles ?? this.articles,
      failure: failure ?? this.failure,
      hasMore: hasMore ?? this.hasMore,
      currentPage: currentPage ?? this.currentPage,
    );
  }
}

class NewsNotifier extends StateNotifier<NewsState> {
  final NewsRepository _repository;

  NewsNotifier(this._repository) : super(const NewsState());

  Future<void> getTopHeadlines({
    String? country,
    String? category,
    String? query,
    bool refresh = false,
  }) async {
    if (refresh) {
      state = state.copyWith(
        status: NewsStatus.loading,
        currentPage: 1,
        hasMore: true,
      );
    } else if (state.status == NewsStatus.initial) {
      state = state.copyWith(status: NewsStatus.loading);
    }

    final page = refresh ? 1 : state.currentPage;
    final result = await _repository.getTopHeadlines(
      country: country,
      category: category,
      query: query,
      page: page,
    );

    if (result.failure != null && result.articles.isEmpty) {
      state = state.copyWith(
        status: NewsStatus.error,
        failure: result.failure,
      );
      return;
    }

    final articles = refresh
        ? result.articles
        : [...state.articles, ...result.articles];

    state = state.copyWith(
      status: NewsStatus.loaded,
      articles: articles,
      failure: result.failure,
      hasMore: result.articles.length >= 20,
      currentPage: page + 1,
    );
  }

  Future<void> searchNews({
    required String query,
    bool refresh = false,
  }) async {
    if (refresh || state.status == NewsStatus.initial) {
      state = state.copyWith(
        status: NewsStatus.loading,
        currentPage: 1,
        hasMore: true,
      );
    }

    final page = refresh ? 1 : state.currentPage;
    final result = await _repository.searchNews(
      query: query,
      page: page,
    );

    if (result.failure != null && result.articles.isEmpty) {
      state = state.copyWith(
        status: NewsStatus.error,
        failure: result.failure,
      );
      return;
    }

    final articles = refresh
        ? result.articles
        : [...state.articles, ...result.articles];

    state = state.copyWith(
      status: NewsStatus.loaded,
      articles: articles,
      failure: result.failure,
      hasMore: result.articles.length >= 20,
      currentPage: page + 1,
    );
  }

  void reset() {
    state = const NewsState();
  }
}

final topHeadlinesProvider =
    StateNotifierProvider.autoDispose<NewsNotifier, NewsState>((ref) {
  final repository = ref.watch(newsRepositoryProvider);
  return NewsNotifier(repository);
});

final searchResultsProvider =
    StateNotifierProvider.autoDispose<NewsNotifier, NewsState>((ref) {
  final repository = ref.watch(newsRepositoryProvider);
  return NewsNotifier(repository);
});
