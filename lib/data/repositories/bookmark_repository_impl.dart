import '../../core/errors/failures.dart';
import '../../domain/repositories/bookmark_repository.dart';
import '../../domain/entities/bookmark_entity.dart';
import '../services/remote/firestore_service.dart';
import '../services/local/hive_service.dart';
import '../models/bookmark_model.dart';

class BookmarkRepositoryImpl implements BookmarkRepository {
  final FirestoreService? _firestoreService;
  final bool _isGuest;

  BookmarkRepositoryImpl({FirestoreService? firestoreService, bool isGuest = true})
      : _firestoreService = firestoreService,
        _isGuest = isGuest;

  @override
  Future<List<BookmarkEntity>> getBookmarks(String uid) async {
    try {
      if (_isGuest || _firestoreService == null) {
        final data = HiveService.getBookmarks();
        return data.map((e) => _toEntity(BookmarkModel.fromHive(e))).toList();
      }
      final bookmarks = await _firestoreService.getBookmarks(uid);
      return bookmarks.map(_toEntity).toList();
    } catch (e) {
      throw const CacheFailure('Failed to get bookmarks');
    }
  }

  @override
  Future<void> addBookmark(String uid, BookmarkEntity bookmark) async {
    try {
      final model = BookmarkModel(
        articleId: bookmark.articleId,
        title: bookmark.title,
        image: bookmark.image,
        url: bookmark.url,
        sourceName: bookmark.sourceName,
        savedAt: DateTime.now(),
      );
      if (_isGuest || _firestoreService == null) {
        await HiveService.addBookmark(model.toHive());
      } else {
        await _firestoreService.addBookmark(uid, model);
      }
    } catch (e) {
      throw const CacheFailure('Failed to add bookmark');
    }
  }

  @override
  Future<void> removeBookmark(String uid, String articleId) async {
    try {
      if (_isGuest || _firestoreService == null) {
        await HiveService.removeBookmark(articleId);
      } else {
        await _firestoreService.removeBookmark(uid, articleId);
      }
    } catch (e) {
      throw const CacheFailure('Failed to remove bookmark');
    }
  }

  @override
  Future<bool> isBookmarked(String uid, String articleId) async {
    try {
      if (_isGuest || _firestoreService == null) {
        return HiveService.isBookmarked(articleId);
      }
      return await _firestoreService.isBookmarked(uid, articleId);
    } catch (e) {
      return false;
    }
  }

  BookmarkEntity _toEntity(BookmarkModel model) {
    return BookmarkEntity(
      articleId: model.articleId,
      title: model.title,
      image: model.image,
      url: model.url,
      sourceName: model.sourceName,
      savedAt: model.savedAt,
    );
  }
}
