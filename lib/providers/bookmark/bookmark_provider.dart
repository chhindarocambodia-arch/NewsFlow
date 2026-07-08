import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/errors/failures.dart';
import '../../data/repositories/bookmark_repository_impl.dart';
import '../../domain/entities/bookmark_entity.dart';
import '../../domain/repositories/bookmark_repository.dart';
import '../auth/auth_provider.dart';

final bookmarkRepositoryProvider = Provider<BookmarkRepository>((ref) {
  final authState = ref.watch(authProvider);
  final isGuest = authState.status == AuthStatus.guest || authState.user == null;
  final firestoreService = ref.watch(firestoreServiceProvider);
  return BookmarkRepositoryImpl(
    firestoreService: isGuest ? null : firestoreService,
    isGuest: isGuest,
  );
});

class BookmarkState {
  final List<BookmarkEntity> bookmarks;
  final bool isLoading;
  final Failure? failure;

  const BookmarkState({
    this.bookmarks = const [],
    this.isLoading = false,
    this.failure,
  });

  BookmarkState copyWith({
    List<BookmarkEntity>? bookmarks,
    bool? isLoading,
    Failure? failure,
  }) {
    return BookmarkState(
      bookmarks: bookmarks ?? this.bookmarks,
      isLoading: isLoading ?? this.isLoading,
      failure: failure ?? this.failure,
    );
  }
}

class BookmarkNotifier extends StateNotifier<BookmarkState> {
  final BookmarkRepository _repository;
  final String _uid;
  int _loadVersion = 0;

  BookmarkNotifier(this._repository, this._uid) : super(const BookmarkState()) {
    loadBookmarks();
  }

  Future<void> loadBookmarks() async {
    final version = ++_loadVersion;
    state = state.copyWith(isLoading: true);
    try {
      final bookmarks = await _repository.getBookmarks(_uid);
      if (version == _loadVersion) {
        state = state.copyWith(
          bookmarks: bookmarks,
          isLoading: false,
        );
      }
    } on Failure catch (e) {
      if (version == _loadVersion) {
        state = state.copyWith(isLoading: false, failure: e);
      }
    }
  }

  Future<void> addBookmark(BookmarkEntity bookmark) async {
    state = state.copyWith(
      bookmarks: [bookmark, ...state.bookmarks],
    );
    try {
      await _repository.addBookmark(_uid, bookmark);
    } catch (_) {
      state = state.copyWith(
        bookmarks: state.bookmarks.where((b) => b.articleId != bookmark.articleId).toList(),
      );
    }
  }

  Future<void> removeBookmark(String articleId) async {
    final int idx = state.bookmarks.indexWhere((b) => b.articleId == articleId);
    final BookmarkEntity? removed = idx != -1 ? state.bookmarks[idx] : null;
    state = state.copyWith(
      bookmarks: state.bookmarks.where((b) => b.articleId != articleId).toList(),
    );
    try {
      await _repository.removeBookmark(_uid, articleId);
    } catch (_) {
      state = state.copyWith(
        bookmarks: removed != null ? [...state.bookmarks, removed] : state.bookmarks,
      );
    }
  }

  Future<bool> isBookmarked(String articleId) async {
    return _repository.isBookmarked(_uid, articleId);
  }
}

final bookmarkProvider =
    StateNotifierProvider<BookmarkNotifier, BookmarkState>((ref) {
  final authState = ref.watch(authProvider);
  final uid = authState.user?.uid ?? 'guest';
  final repository = ref.watch(bookmarkRepositoryProvider);
  return BookmarkNotifier(repository, uid);
});
