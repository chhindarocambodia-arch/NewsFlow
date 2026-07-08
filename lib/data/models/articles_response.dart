import 'article_model.dart';

class ArticlesResponse {
  final String status;
  final int totalResults;
  final List<ArticleModel> articles;

  ArticlesResponse({
    required this.status,
    required this.totalResults,
    required this.articles,
  });

  factory ArticlesResponse.fromJson(Map<String, dynamic> json) {
    return ArticlesResponse(
      status: json['status'] as String? ?? '',
      totalResults: json['totalResults'] as int? ?? 0,
      articles: (json['articles'] as List<dynamic>?)
              ?.map((e) => ArticleModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}
