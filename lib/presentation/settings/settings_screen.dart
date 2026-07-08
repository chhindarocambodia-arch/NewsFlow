import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../data/services/local/hive_service.dart';
import '../../core/services/notification_service.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/auth/auth_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _pushEnabled = true;

  @override
  void initState() {
    super.initState();
    _pushEnabled = HiveService.getNotificationsEnabled();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SwitchListTile.adaptive(
            title: const Text('Push Notifications'),
            subtitle: const Text('Receive breaking news alerts'),
            value: _pushEnabled,
            onChanged: (value) async {
              setState(() => _pushEnabled = value);
              try {
                await HiveService.setNotificationsEnabled(value);
                await NotificationService.instance.setNotificationsEnabled(value);
              } catch (e) {
                debugPrint('Failed to update notification settings: $e');
              }
              try {
                final uid = ref.read(authProvider).user?.uid;
                if (uid != null) {
                  if (value) {
                    final token = NotificationService.instance.fcmToken;
                    if (token != null) {
                      await ref.read(firestoreServiceProvider).saveFcmToken(uid, token);
                    }
                  } else {
                    await ref.read(firestoreServiceProvider).removeFcmToken(uid);
                  }
                }
              } catch (e) {
                debugPrint('Failed to sync FCM token: $e');
              }
            },
          ),
          const Divider(),
          const ListTile(
            leading: Icon(Icons.info_outline, color: AppColors.textSecondary),
            title: Text('About NewsFlow'),
            subtitle: Text('Version 1.0.0'),
          ),
        ],
      ),
    );
  }
}
