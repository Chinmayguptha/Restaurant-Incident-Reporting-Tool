import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/responsive.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';

class ResponsiveShell extends ConsumerWidget {
  const ResponsiveShell({super.key, required this.child});

  final Widget child;

  static const _destinations = [
    _NavItem(path: '/', label: 'Home', icon: Icons.home_outlined, selectedIcon: Icons.home),
    _NavItem(path: '/report', label: 'Report', icon: Icons.add_circle_outline, selectedIcon: Icons.add_circle),
    _NavItem(path: '/dashboard', label: 'Dashboard', icon: Icons.dashboard_outlined, selectedIcon: Icons.dashboard),
    _NavItem(path: '/analytics', label: 'Analytics', icon: Icons.bar_chart_outlined, selectedIcon: Icons.bar_chart),
    _NavItem(path: '/notifications', label: 'Alerts', icon: Icons.notifications_outlined, selectedIcon: Icons.notifications),
    _NavItem(path: '/profile', label: 'Profile', icon: Icons.person_outline, selectedIcon: Icons.person),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentAppUserProvider).valueOrNull;
    final unread = ref.watch(unreadCountProvider(user));
    final location = GoRouterState.of(context).uri.path;
    final isMobile = Responsive.isMobile(context);

    if (isMobile) {
      return Scaffold(
        appBar: _buildAppBar(context, ref, user, unread),
        body: child,
        bottomNavigationBar: NavigationBar(
          selectedIndex: _selectedIndex(location),
          onDestinationSelected: (i) => context.go(_destinations[i].path),
          destinations: _destinations
              .map((d) => NavigationDestination(
                    icon: d.path == '/notifications' && unread > 0
                        ? Badge(
                            label: Text('$unread'),
                            child: Icon(d.icon),
                          )
                        : Icon(d.icon),
                    selectedIcon: Icon(d.selectedIcon),
                    label: d.label,
                  ))
              .toList(),
        ),
        floatingActionButton: location != '/report'
            ? FloatingActionButton.extended(
                onPressed: () => context.go('/report'),
                icon: const Icon(Icons.report_problem_outlined),
                label: const Text('Report'),
              )
            : null,
      );
    }

    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            extended: Responsive.isDesktop(context),
            selectedIndex: _selectedIndex(location),
            onDestinationSelected: (i) => context.go(_destinations[i].path),
            labelType: Responsive.isTablet(context)
                ? NavigationRailLabelType.selected
                : NavigationRailLabelType.none,
            leading: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: CircleAvatar(
                backgroundColor: AppTheme.primary.withValues(alpha: 0.15),
                child: const Icon(Icons.restaurant, color: AppTheme.primary),
              ),
            ),
            destinations: _destinations
                .map((d) => NavigationRailDestination(
                      icon: d.path == '/notifications' && unread > 0
                          ? Badge(
                              label: Text('$unread'),
                              child: Icon(d.icon),
                            )
                          : Icon(d.icon),
                      selectedIcon: Icon(d.selectedIcon),
                      label: Text(d.label),
                    ))
                .toList(),
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: Column(
              children: [
                _buildAppBar(context, ref, user, unread),
                Expanded(child: child),
              ],
            ),
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(
    BuildContext context,
    WidgetRef ref,
    dynamic user,
    int unread,
  ) {
    return AppBar(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(AppConstants.appName),
          if (user != null)
            Text(
              '${user.displayName} • ${user.role.toUpperCase()}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey.shade600,
                  ),
            ),
        ],
      ),
      actions: [
        if (user?.isAdmin == true)
          IconButton(
            tooltip: 'Manage Stores',
            icon: const Icon(Icons.store),
            onPressed: () => context.push('/admin/stores'),
          ),
        IconButton(
          tooltip: 'Notifications',
          icon: unread > 0
              ? Badge(label: Text('$unread'), child: const Icon(Icons.notifications_outlined))
              : const Icon(Icons.notifications_outlined),
          onPressed: () => context.go('/notifications'),
        ),
      ],
    );
  }

  int _selectedIndex(String location) {
    if (location.startsWith('/incidents')) return 2;
    if (location.startsWith('/admin')) return 0;
    final index = _destinations.indexWhere((d) => d.path == location);
    return index >= 0 ? index : 0;
  }
}

class _NavItem {
  const _NavItem({
    required this.path,
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String path;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}
