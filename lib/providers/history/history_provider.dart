import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/services/remote/firestore_service.dart';
import '../../data/services/local/hive_service.dart';
import '../../domain/entities/bookmark_entity.dart';
import '../auth/auth_provider.dart';
import '../../data/models/bookmark_model.dart';

class HistoryState {
  final List<BookmarkEntity> history;
  final bool isLoading;

  const HistoryState({
    this.history = const [],
    this.isLoading = false,
  });

  HistoryState copyWith({
    List<BookmarkEntity>? history,
    bool? isLoading,
  }) {
    return HistoryState(
      history: history ?? this.history,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class HistoryNotifier extends StateNotifier<HistoryState> {
  final FirestoreService? _firestoreService;
  final String _uid;
  final bool _isGuest;
  int _loadVersion = 0;

  HistoryNotifier(this._firestoreService, this._uid, this._isGuest)
      : super(const HistoryState()) {
    loadHistory();
  }

  Future<void> loadHistory() async {
    final version = ++_loadVersion;
    state = state.copyWith(isLoading: true);
    try {
      if (_isGuest || _firestoreService == null) {
        final data = HiveService.getHistory();
        final items = data.map((e) => BookmarkEntity(
              articleId: e['articleId'] as String,
              title: e['title'] as String,
              image: e['image'] as String?,
              url: e['url'] as String,
              sourceName: e['sourceName'] as String?,
              savedAt: DateTime.parse(e['savedAt'] as String),
            )).toList();
        if (version == _loadVersion) {
          state = state.copyWith(history: items, isLoading: false);
        }
      } else {
        final items = await _firestoreService.getHistory(_uid);
        final entities = items.map((e) => BookmarkEntity(
              articleId: e.articleId,
              title: e.title,
              image: e.image,
              url: e.url,
              sourceName: e.sourceName,
              savedAt: e.savedAt,
            )).toList();
        if (version == _loadVersion) {
          state = state.copyWith(history: entities, isLoading: false);
        }
      }
    } catch (e) {
      if (version == _loadVersion) {
        state = state.copyWith(isLoading: false);
      }
    }
  }

  Future<void> addToHistory(BookmarkEntity item) async {
    if (_isGuest || _firestoreService == null) {
      await HiveService.addToHistory({
        'articleId': item.articleId,
        'title': item.title,
        'image': item.image,
        'url': item.url,
        'sourceName': item.sourceName,
        'savedAt': DateTime.now().toIso8601String(),
      });
    } else {
      final model = BookmarkModel(
        articleId: item.articleId,
        title: item.title,
        image: item.image,
        url: item.url,
        sourceName: item.sourceName,
        savedAt: DateTime.now(),
      );
      await _firestoreService.addToHistory(_uid, model);
    }
    state = state.copyWith(
      history: [item, ...state.history],
    );
  }

  Future<void> removeItem(String articleId) async {
    if (_isGuest || _firestoreService == null) {
      await HiveService.removeFromHistory(articleId);
    } else {
      await _firestoreService.removeFromHistory(_uid, articleId);
    }
    state = state.copyWith(
      history: state.history.where((e) => e.articleId != articleId).toList(),
    );
  }

  Future<void> clearHistory() async {
    if (_isGuest || _firestoreService == null) {
      await HiveService.clearHistory();
    } else {
      await _firestoreService.clearHistory(_uid);
    }
    state = state.copyWith(history: []);
  }
}

final historyProvider =
    StateNotifierProvider<HistoryNotifier, HistoryState>((ref) {
  final authState = ref.watch(authProvider);
  final isGuest = authState.status == AuthStatus.guest || authState.user == null;
  final uid = authState.user?.uid ?? 'guest';
  final firestoreService = ref.watch(firestoreServiceProvider);
  return HistoryNotifier(isGuest ? null : firestoreService, uid, isGuest);
});
