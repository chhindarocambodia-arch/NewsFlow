import '../../core/utils/date_utils.dart';

class NotificationItem {
  final String id;
  final String title;
  final String body;
  final String? type;
  final String? articleUrl;
  final String? articleTitle;
  final String? imageUrl;
  final DateTime timestamp;
  final bool read;

  NotificationItem({
    required this.id,
    required this.title,
    required this.body,
    this.type,
    this.articleUrl,
    this.articleTitle,
    this.imageUrl,
    DateTime? timestamp,
    this.read = false,
  }) : timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'type': type,
        'articleUrl': articleUrl,
        'articleTitle': articleTitle,
        'imageUrl': imageUrl,
        'timestamp': timestamp.toIso8601String(),
        'read': read,
      };

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    return NotificationItem(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      type: json['type'] as String?,
      articleUrl: json['articleUrl'] as String?,
      articleTitle: json['articleTitle'] as String?,
      imageUrl: json['imageUrl'] as String?,
      timestamp: tryParseTimestamp(json['timestamp']) ?? DateTime.now(),
      read: json['read'] as bool? ?? false,
    );
  }

  NotificationItem copyWith({bool? read}) =>
      NotificationItem(
        id: id,
        title: title,
        body: body,
        type: type,
        articleUrl: articleUrl,
        articleTitle: articleTitle,
        imageUrl: imageUrl,
        timestamp: timestamp,
        read: read ?? this.read,
      );
}
