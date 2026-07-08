class BookmarkEntity {
  final String articleId;
  final String title;
  final String? image;
  final String url;
  final String? sourceName;
  final DateTime savedAt;

  BookmarkEntity({
    required this.articleId,
    required this.title,
    this.image,
    required this.url,
    this.sourceName,
    required this.savedAt,
  });
}
