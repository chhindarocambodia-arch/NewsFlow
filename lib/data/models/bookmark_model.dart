import '../../core/utils/date_utils.dart';

class BookmarkModel {
  final String articleId;
  final String title;
  final String? image;
  final String url;
  final String? sourceName;
  final DateTime savedAt;

  BookmarkModel({
    required this.articleId,
    required this.title,
    this.image,
    required this.url,
    this.sourceName,
    required this.savedAt,
  });

  factory BookmarkModel.fromJson(Map<String, dynamic> json) {
    return BookmarkModel(
      articleId: json['articleId'] as String? ?? '',
      title: json['title'] as String? ?? '',
      image: json['image'] as String?,
      url: json['url'] as String? ?? '',
      sourceName: json['sourceName'] as String?,
      savedAt: parseTimestamp(json['savedAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'articleId': articleId,
      'title': title,
      'image': image,
      'url': url,
      'sourceName': sourceName,
      'savedAt': savedAt,
    };
  }

  Map<String, dynamic> toHive() {
    return {
      'articleId': articleId,
      'title': title,
      'image': image,
      'url': url,
      'sourceName': sourceName,
      'savedAt': savedAt.toIso8601String(),
    };
  }

  factory BookmarkModel.fromHive(Map<String, dynamic> json) {
    return BookmarkModel(
      articleId: json['articleId'] as String? ?? '',
      title: json['title'] as String? ?? '',
      image: json['image'] as String?,
      url: json['url'] as String? ?? '',
      sourceName: json['sourceName'] as String?,
      savedAt: parseTimestamp(json['savedAt']),
    );
  }
}
