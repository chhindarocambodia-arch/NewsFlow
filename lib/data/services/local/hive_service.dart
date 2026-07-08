import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../../core/constants/app_constants.dart';
import '../../models/notification_item.dart';

class HiveService {
  static Future<void> init() async {
    await Hive.initFlutter();
    await Hive.openBox(AppConstants.hiveBoxName);
    await Hive.openBox(AppConstants.hiveBookmarksBox);
    await Hive.openBox(AppConstants.hiveHistoryBox);
    await Hive.openBox(AppConstants.hiveSettingsBox);
    await Hive.openBox(AppConstants.hiveNotificationsBox);
  }

  static Box get _cacheBox => Hive.box(AppConstants.hiveBoxName);
  static Box get _bookmarkBox => Hive.box(AppConstants.hiveBookmarksBox);
  static Box get _historyBox => Hive.box(AppConstants.hiveHistoryBox);
  static Box get _settingsBox => Hive.box(AppConstants.hiveSettingsBox);
  static Box get _notifBox => Hive.box(AppConstants.hiveNotificationsBox);

  static Future<void> cacheArticles(String key, List<Map<String, dynamic>> articles) async {
    await _cacheBox.put(key, articles);
    await _cacheBox.put('${key}_timestamp', DateTime.now().toIso8601String());
  }

  static List<Map<String, dynamic>>? getCachedArticles(String key) {
    try {
      final data = _cacheBox.get(key);
      if (data != null) {
        return List<Map<String, dynamic>>.from(data as List);
      }
    } catch (e) {
      debugPrint('HiveService.getCachedArticles: $e');
    }
    return null;
  }

  static bool isCacheValid(String key, {Duration maxAge = const Duration(hours: 1)}) {
    try {
      final timestamp = _cacheBox.get('${key}_timestamp');
      if (timestamp == null) return false;
      final cachedTime = DateTime.parse(timestamp as String);
      return DateTime.now().difference(cachedTime) < maxAge;
    } catch (e) {
      debugPrint('HiveService.isCacheValid: $e');
      return false;
    }
  }

  static Future<void> clearCache() async {
    await _cacheBox.clear();
  }

  static Future<void> addBookmark(Map<String, dynamic> bookmark) async {
    final articleId = bookmark['articleId'];
    if (articleId is String) {
      await _bookmarkBox.put(articleId, bookmark);
    }
  }

  static Future<void> removeBookmark(String articleId) async {
    await _bookmarkBox.delete(articleId);
  }

  static List<Map<String, dynamic>> getBookmarks() {
    final result = <Map<String, dynamic>>[];
    for (final e in _bookmarkBox.values) {
      try {
        result.add(Map<String, dynamic>.from(e as Map));
      } catch (e) {
        debugPrint('HiveService.getBookmarks: skipping corrupted entry: $e');
      }
    }
    return result;
  }

  static bool isBookmarked(String articleId) {
    return _bookmarkBox.containsKey(articleId);
  }

  static Future<void> addToHistory(Map<String, dynamic> item) async {
    final articleId = item['articleId'];
    if (articleId is String) {
      await _historyBox.put(articleId, item);
    }
  }

  static List<Map<String, dynamic>> getHistory() {
    final items = <Map<String, dynamic>>[];
    for (final e in _historyBox.values) {
      try {
        items.add(Map<String, dynamic>.from(e as Map));
      } catch (e) {
        debugPrint('HiveService.getHistory: skipping corrupted entry: $e');
      }
    }
    items.sort((a, b) {
      try {
        final aVal = a['savedAt'];
        final bVal = b['savedAt'];
        if (aVal is String && bVal is String) {
          final aDate = DateTime.parse(aVal);
          final bDate = DateTime.parse(bVal);
          return bDate.compareTo(aDate);
        }
      } catch (e) {
        debugPrint('HiveService.getHistory.sort: $e');
      }
      return 0;
    });
    return items;
  }

  static Future<void> removeFromHistory(String articleId) async {
    await _historyBox.delete(articleId);
  }

  static Future<void> clearHistory() async {
    await _historyBox.clear();
  }

  static Future<void> setThemeMode(String value) async {
    await _settingsBox.put('themeMode', value);
  }

  static String getThemeMode() {
    try {
      return _settingsBox.get('themeMode', defaultValue: 'system') as String;
    } catch (e) {
      debugPrint('HiveService.getThemeMode: $e');
      return 'system';
    }
  }

  static Future<void> setNotificationsEnabled(bool value) async {
    await _settingsBox.put('notificationsEnabled', value);
  }

  static bool getNotificationsEnabled() {
    try {
      return _settingsBox.get('notificationsEnabled', defaultValue: true) as bool;
    } catch (e) {
      debugPrint('HiveService.getNotificationsEnabled: $e');
      return true;
    }
  }

  static Future<void> addNotification(NotificationItem item) async {
    await _notifBox.put(item.id, item.toJson());
  }

  static List<NotificationItem> getNotifications() {
    final items = <NotificationItem>[];
    for (final e in _notifBox.values) {
      try {
        items.add(NotificationItem.fromJson(Map<String, dynamic>.from(e as Map)));
      } catch (e) {
        debugPrint('HiveService.getNotifications: skipping corrupted entry: $e');
      }
    }
    items.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return items;
  }

  static Future<void> markNotificationRead(String id) async {
    try {
      final data = _notifBox.get(id);
      if (data != null) {
        final item = NotificationItem.fromJson(Map<String, dynamic>.from(data as Map));
        await _notifBox.put(id, item.copyWith(read: true).toJson());
      }
    } catch (e) {
      debugPrint('HiveService.markNotificationRead: $e');
    }
  }

  static Future<void> markAllNotificationsRead() async {
    for (final key in _notifBox.keys) {
      try {
        final data = _notifBox.get(key);
        if (data != null) {
          final item =
              NotificationItem.fromJson(Map<String, dynamic>.from(data as Map));
          if (!item.read) {
            await _notifBox.put(key, item.copyWith(read: true).toJson());
          }
        }
      } catch (e) {
        debugPrint('HiveService.markAllNotificationsRead: $e');
      }
    }
  }

  static Future<void> clearNotifications() async {
    await _notifBox.clear();
  }

  static int get unreadNotificationCount {
    return getNotifications().where((n) => !n.read).length;
  }

  static Future<void> setFontSize(double value) async {
    await _settingsBox.put('fontSize', value);
  }

  static double getFontSize() {
    try {
      return _settingsBox.get('fontSize', defaultValue: 16.0) as double;
    } catch (e) {
      debugPrint('HiveService.getFontSize: $e');
      return 16.0;
    }
  }

  static Future<void> setRecentSearches(List<String> searches) async {
    await _settingsBox.put('recentSearches', searches);
  }

  static List<String> getRecentSearches() {
    try {
      final data = _settingsBox.get('recentSearches');
      if (data != null) {
        return List<String>.from(data as List);
      }
    } catch (e) {
      debugPrint('HiveService.getRecentSearches: $e');
    }
    return [];
  }
}
