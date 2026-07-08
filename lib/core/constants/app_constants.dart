class AppConstants {
  AppConstants._();

  static const String appName = 'NewsFlow';
  static const String appTagline = 'Stay Informed, Stay Ahead';

  static const String usersCollection = 'users';
  static const String bookmarksCollection = 'bookmarks';
  static const String historyCollection = 'history';
  static const String preferencesCollection = 'preferences';

  static const String hiveBoxName = 'newsflow_cache';
  static const String hiveBookmarksBox = 'newsflow_bookmarks';
  static const String hiveHistoryBox = 'newsflow_history';
  static const String hiveSettingsBox = 'newsflow_settings';
  static const String hiveNotificationsBox = 'newsflow_notifications';

  static const List<String> categories = [
    'Technology',
    'Business',
    'Sports',
    'Health',
    'Science',
    'Entertainment',
  ];

  static const List<String> categoryApiValues = [
    'technology',
    'business',
    'sports',
    'health',
    'science',
    'entertainment',
  ];
}
