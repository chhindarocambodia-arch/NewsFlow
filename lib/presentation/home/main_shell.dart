import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../widgets/common/offline_indicator.dart';

class AppShell extends StatefulWidget {
  final Widget child;

  const AppShell({super.key, required this.child});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final _destinations = const [
    '/home',
    '/categories',
    '/ai-chat',
    '/bookmarks',
    '/profile',
  ];

  int _indexForRoute(String path) {
    for (int i = 0; i < _destinations.length; i++) {
      if (path.startsWith(_destinations[i])) return i;
    }
    return 0;
  }

  void _onDestinationSelected(int index) {
    switch (index) {
      case 0: context.go('/home'); break;
      case 1: context.go('/categories'); break;
      case 2: context.go('/ai-chat'); break;
      case 3: context.go('/bookmarks'); break;
      case 4: context.go('/profile'); break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final location = GoRouterState.of(context).uri.toString();
    final selectedIndex = _indexForRoute(location);
    return Scaffold(
      body: OfflineIndicator(child: widget.child),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: isDark ? AppColors.darkDivider : AppColors.lightDivider, width: 0.5)),
        ),
        child: BottomNavigationBar(
          currentIndex: selectedIndex,
          onTap: _onDestinationSelected,
          type: BottomNavigationBarType.fixed,
          backgroundColor: isDark ? AppColors.darkNavBar : Colors.white,
          selectedItemColor: AppColors.primary,
          unselectedItemColor: isDark ? AppColors.textTertiary : AppColors.textTertiary,
          selectedFontSize: 11,
          unselectedFontSize: 11,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
          items: _destinations.map((d) {
            final icons = [
              Icons.home_rounded,
              Icons.explore_rounded,
              Icons.auto_awesome_rounded,
              Icons.bookmark_rounded,
              Icons.person_rounded,
            ];
            final labels = ['Home', 'Explore', 'AI', 'Saved', 'Profile'];
            final i = _destinations.indexOf(d);
            return BottomNavigationBarItem(
              icon: Icon(icons[i], size: 22),
              activeIcon: Icon(icons[i], size: 22),
              label: labels[i],
            );
          }).toList(),
        ),
      ),
    );
  }
}
