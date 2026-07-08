import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../../core/services/notification_service.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/notification_item.dart';
import '../../data/services/local/hive_service.dart';
import '../../widgets/common/error_display.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late List<NotificationItem> _notifications;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
    _checkPendingNavigation();
  }

  void _loadNotifications() {
    setState(() {
      _notifications = HiveService.getNotifications();
      _loaded = true;
    });
  }

  void _checkPendingNavigation() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final url = pendingArticleUrl;
      final title = pendingArticleTitle;
      if (url != null && mounted) {
        clearPendingNavigation();
        _navigateToArticle(url, title);
      }
    });
  }

  void _navigateToArticle(String url, String? title) {
    if (!mounted) return;
    context.push('/article', extra: {
      'url': url,
      'title': title ?? 'Article',
      'sourceName': 'NewsFlow',
      'publishedAt': DateTime.now().toIso8601String(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        title: const Text('Notifications'),
        actions: [
          if (_notifications.any((n) => !n.read))
            IconButton(
              icon: const Icon(Icons.done_all_rounded),
              tooltip: 'Mark all read',
              onPressed: () async {
                await HiveService.markAllNotificationsRead();
                _loadNotifications();
              },
            ),
          if (_notifications.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear_all_rounded),
              tooltip: 'Clear all',
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Clear Notifications'),
                    content:
                        const Text('Remove all notifications?'),
                    actions: [
                      TextButton(
                        onPressed: () => ctx.pop(false),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () => ctx.pop(true),
                        child: Text(
                          'Clear',
                          style: TextStyle(color: Colors.red.shade400),
                        ),
                      ),
                    ],
                  ),
                );
                if (confirm == true) {
                  await HiveService.clearNotifications();
                  _loadNotifications();
                }
              },
            ),
        ],
      ),
      body: _loaded
          ? (_notifications.isEmpty
              ? const Center(
                  child: EmptyState(
                    message: 'No notifications yet',
                    subtitle:
                        'Breaking news alerts and updates will appear here',
                    icon: Icons.notifications_none_rounded,
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: _notifications.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final notif = _notifications[index];
                    return _NotificationTile(
                      notification: notif,
                      onTap: () async {
                        if (!notif.read) {
                          await HiveService.markNotificationRead(notif.id);
                          _loadNotifications();
                        }
                        final articleUrl = notif.articleUrl;
                        if (articleUrl != null && articleUrl.isNotEmpty) {
                          if (articleUrl.startsWith('http')) {
                            _navigateToArticle(
                                articleUrl, notif.articleTitle);
                          }
                        }
                      },
                    );
                  },
                ))
          : const Center(child: CircularProgressIndicator()),
    );
  }
}

String _formatTimestamp(DateTime dt) {
  final diff = DateTime.now().difference(dt);
  if (diff.inMinutes < 1) return 'Just now';
  return timeago.format(dt);
}

class _NotificationTile extends StatelessWidget {
  final NotificationItem notification;
  final VoidCallback onTap;

  const _NotificationTile({
    required this.notification,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bgColor = notification.read
        ? Colors.transparent
        : theme.colorScheme.primaryContainer.withValues(alpha: 0.15);

    IconData icon;
    Color iconColor;
    switch (notification.type) {
      case 'breaking_news':
        icon = Icons.bolt_rounded;
        iconColor = Colors.red.shade400;
        break;
      case 'daily_digest':
        icon = Icons.auto_stories_rounded;
        iconColor = Colors.amber.shade600;
        break;
      case 'recommendation':
        icon = Icons.recommend_rounded;
        iconColor = Colors.blue.shade400;
        break;
      default:
        icon = Icons.notifications_rounded;
        iconColor = theme.colorScheme.primary;
    }

    return InkWell(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        color: bgColor,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          notification.title,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight:
                                notification.read ? FontWeight.normal : FontWeight.w600,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _formatTimestamp(notification.timestamp),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    notification.body,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (!notification.read)
              Padding(
                padding: const EdgeInsets.only(left: 8, top: 4),
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
