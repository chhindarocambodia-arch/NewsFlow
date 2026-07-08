import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../presentation/splash/splash_screen.dart';
import '../../presentation/welcome/welcome_screen.dart';
import '../../presentation/auth/login_screen.dart';
import '../../presentation/auth/register_screen.dart';
import '../../presentation/auth/forgot_password_screen.dart';
import '../../presentation/home/home_screen.dart';
import '../../presentation/home/main_shell.dart';
import '../../presentation/search/search_screen.dart';
import '../../presentation/category/category_screen.dart';
import '../../presentation/ai/ai_chat_screen.dart';
import '../../presentation/article/article_detail_screen.dart';
import '../../presentation/bookmark/bookmark_screen.dart';
import '../../presentation/profile/profile_screen.dart';
import '../../presentation/history/history_screen.dart';
import '../../presentation/settings/settings_screen.dart';
import '../../presentation/notifications/notifications_screen.dart';
import '../../domain/entities/article_entity.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey =
    GlobalKey<NavigatorState>(debugLabel: 'root');

Page<dynamic> _slideUpPage(Widget child) {
  return CustomTransitionPage<dynamic>(
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.08),
          end: Offset.zero,
        ).animate(CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        )),
        child: FadeTransition(
          opacity: animation,
          child: child,
        ),
      );
    },
  );
}

final appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/splash',
  routes: [
    GoRoute(
      path: '/splash',
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: '/welcome',
      builder: (context, state) => const WelcomeScreen(),
    ),
    GoRoute(
      path: '/login',
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: '/register',
      builder: (context, state) => const RegisterScreen(),
    ),
    GoRoute(
      path: '/forgot-password',
      builder: (context, state) => const ForgotPasswordScreen(),
    ),
    ShellRoute(
      builder: (context, state, child) => AppShell(child: child),
      routes: [
        GoRoute(
          path: '/home',
          builder: (context, state) => const HomeScreen(),
        ),
        GoRoute(
          path: '/categories',
          builder: (context, state) => const CategoryScreen(),
        ),
        GoRoute(
          path: '/bookmarks',
          builder: (context, state) => const BookmarkScreen(),
        ),
        GoRoute(
          path: '/profile',
          builder: (context, state) => const ProfileScreen(),
        ),
        GoRoute(
          path: '/ai-chat',
          builder: (context, state) => const AiChatScreen(),
        ),
      ],
    ),
    GoRoute(
      path: '/search',
      pageBuilder: (context, state) => _slideUpPage(SearchScreen(initialQuery: state.extra as String?)),
    ),
    GoRoute(
      path: '/article',
      pageBuilder: (context, state) {
        final extra = state.extra;
        ArticleEntity article;
        List<ArticleEntity>? relatedArticles;
        int initialIndex = 0;
        if (extra is ArticleEntity) {
          article = extra;
        } else if (extra is Map<String, dynamic>) {
          if (extra['article'] is ArticleEntity) {
            article = extra['article'] as ArticleEntity;
          } else {
            article = ArticleEntity(
              title: extra['title'] as String? ?? '',
              url: extra['url'] as String? ?? '',
              urlToImage: extra['urlToImage'] as String?,
              sourceName: (extra['source'] as Map<String, dynamic>?)?['name']
                      as String? ??
                  extra['sourceName'] as String? ??
                  '',
              description: extra['description'] as String?,
              content: extra['content'] as String?,
              author: extra['author'] as String?,
              publishedAt: extra['publishedAt'] is DateTime
                  ? extra['publishedAt'] as DateTime
                  : DateTime.now(),
              sourceId: null,
            );
          }
          if (extra['relatedArticles'] is List) {
            relatedArticles = (extra['relatedArticles'] as List)
                .whereType<ArticleEntity>()
                .toList();
          }
          initialIndex = extra['initialIndex'] as int? ?? 0;
        } else {
          return CustomTransitionPage<dynamic>(
            child: const Scaffold(
              body: Center(child: Text('Could not load article')),
            ),
            transitionsBuilder: (context, animation, secondaryAnimation, child) => child,
          );
        }
        return _slideUpPage(ArticleDetailScreen(
          article: article,
          relatedArticles: relatedArticles,
          initialIndex: initialIndex,
        ));
      },
    ),
    GoRoute(
      path: '/history',
      pageBuilder: (context, state) => _slideUpPage(const HistoryScreen()),
    ),
    GoRoute(
      path: '/settings',
      pageBuilder: (context, state) => _slideUpPage(const SettingsScreen()),
    ),
    GoRoute(
      path: '/notifications',
      pageBuilder: (context, state) => _slideUpPage(const NotificationsScreen()),
    ),
  ],
);
