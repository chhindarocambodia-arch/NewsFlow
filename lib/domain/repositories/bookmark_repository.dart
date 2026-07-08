import '../entities/bookmark_entity.dart';

abstract class BookmarkRepository {
  Future<List<BookmarkEntity>> getBookmarks(String uid);
  Future<void> addBookmark(String uid, BookmarkEntity bookmark);
  Future<void> removeBookmark(String uid, String articleId);
  Future<bool> isBookmarked(String uid, String articleId);
}
