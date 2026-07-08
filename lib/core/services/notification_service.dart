import 'dart:convert';
import 'dart:math';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../../data/models/notification_item.dart';
import '../../data/services/local/hive_service.dart';
import '../../core/utils/date_utils.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await HiveService.init();
    if (!HiveService.getNotificationsEnabled()) return;
    final notification = NotificationService.parseRemoteMessage(message);
    if (notification != null) {
      await HiveService.addNotification(notification);
    }
  } catch (e) {
    debugPrint('Background handler error: $e');
  }
}

String? _pendingArticleUrl;
String? _pendingArticleTitle;

String? get pendingArticleUrl => _pendingArticleUrl;
String? get pendingArticleTitle => _pendingArticleTitle;
void clearPendingNavigation() {
  _pendingArticleUrl = null;
  _pendingArticleTitle = null;
}

class NotificationService {
  static final NotificationService _instance = NotificationService._();
  static NotificationService get instance => _instance;
  NotificationService._();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  String? _fcmToken;
  int _localNotificationId = 0;

  String? get fcmToken => _fcmToken;

  static Future<void> initialize() async {
    await instance._initLocalNotifications();
    await instance._initFCM();
  }

  Future<void> _initLocalNotifications() async {
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );
  }

  Future<void> _initFCM() async {
    try {
      if (!kIsWeb) {
        final settings = await _messaging.requestPermission(
          alert: true,
          badge: true,
          sound: true,
          provisional: false,
        );
        debugPrint('FCM permission: ${settings.authorizationStatus}');
      }

      _fcmToken = await _messaging.getToken();
      debugPrint('FCM token: $_fcmToken');

      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
      FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationOpened);

      final initialMessage = await _messaging.getInitialMessage();
      if (initialMessage != null) {
        final notification = parseRemoteMessage(initialMessage);
        if (notification != null) {
          await HiveService.addNotification(notification);
        }
        _handleNotificationData(initialMessage.data);
      }
    } catch (e) {
      debugPrint('FCM init error: $e');
    }
  }

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    if (!HiveService.getNotificationsEnabled()) return;
    final notification = parseRemoteMessage(message);
    if (notification != null) {
      await HiveService.addNotification(notification);
    }
    _showLocalNotification(message);
  }

  Future<void> _showLocalNotification(RemoteMessage message) async {
    final androidDetails = AndroidNotificationDetails(
      'newsflow_channel',
      'NewsFlow Notifications',
      channelDescription: 'Breaking news and personalized alerts',
      importance: Importance.high,
      priority: Priority.high,
      showWhen: true,
    );
    const iosDetails = DarwinNotificationDetails();
    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    if (message.notification != null) {
      await _localNotifications.show(
        _localNotificationId++,
        message.notification!.title ?? 'NewsFlow',
        message.notification!.body ?? '',
        details,
        payload: jsonEncode(message.data),
      );
    }
  }

  void _onNotificationTap(NotificationResponse response) {
    if (response.payload != null && response.payload!.isNotEmpty) {
      try {
        final data = jsonDecode(response.payload!) as Map<String, dynamic>;
        _handleNotificationData(data);
      } catch (e) {
        debugPrint('Notification tap parse error: $e');
      }
    }
  }

  void _handleNotificationOpened(RemoteMessage message) {
    _handleNotificationData(message.data);
  }

  void _handleNotificationData(Map<String, dynamic> data) {
    final articleUrl = data['articleUrl'] as String?;
    if (articleUrl != null && articleUrl.isNotEmpty) {
      _pendingArticleUrl = articleUrl;
      _pendingArticleTitle = data['articleTitle'] as String?;
    }
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    await HiveService.setNotificationsEnabled(enabled);
    try {
      if (enabled) {
        _fcmToken = await _messaging.getToken();
      } else {
        await _messaging.deleteToken();
        _fcmToken = null;
      }
    } catch (e) {
      debugPrint('setNotificationsEnabled error: $e');
    }
  }

  static NotificationItem? parseRemoteMessage(RemoteMessage message) {
    final notification = message.notification;
    final data = message.data;

    if (notification == null &&
        (data['title'] == null || data['body'] == null)) {
      return null;
    }

    final id = (message.messageId != null && message.messageId!.isNotEmpty)
        ? message.messageId!
        : 'notif_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(9999)}';

    return NotificationItem(
      id: id,
      title: notification?.title ?? data['title'] ?? '',
      body: notification?.body ?? data['body'] ?? '',
      type: data['type'] as String?,
      articleUrl: data['articleUrl'] as String?,
      articleTitle: data['articleTitle'] as String?,
      imageUrl: data['imageUrl'] as String?,
      timestamp: tryParseTimestamp(data['timestamp']),
    );
  }
}
