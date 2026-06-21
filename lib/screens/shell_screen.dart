import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../core/constants/app_theme.dart';
import '../core/utils/platform_utils.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../core/constants/app_theme.dart';
import '../core/utils/platform_utils.dart';
import '../services/notification_service.dart';
import '../widgets/gradient_snackbar.dart';
import '../widgets/activity_log_panel.dart';
import '../data/mock_repository.dart'; // Source of truth for offline status

class ShellScreen extends StatefulWidget {
  final Widget child;
  const ShellScreen({super.key, required this.child});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    // Global Error Listener
    NotificationService().errorStream.listen((error) {
       if (!mounted) return;
       GradientSnackbar.show(
         context, 
         error.message, 
         isError: true,
         actionLabel: "LOGS",
         onAction: () => _scaffoldKey.currentState?.openEndDrawer(),
       );
    });
  }

  // Helper to calculate index based on route
  int _calculateSelectedIndex(BuildContext context) {
    final String location = GoRouterState.of(context).uri.toString();
    if (location.startsWith('/dashboard')) return 0;
    if (location.startsWith('/content')) return 1;
    if (location.startsWith('/playlists')) return 2;
    if (location.startsWith('/calendar')) return 3;
    if (location.startsWith('/analytics')) return 4;
    if (location.startsWith('/profile')) return 5;
    return 0; // Default
  }

  // Navigation routes for logging
  static const routes = ['/dashboard', '/content', '/playlists', '/calendar', '/analytics', '/profile'];

  void _onItemTapped(int index, BuildContext context) {
    if (index == 6) { // Activity Log Index (Desktop only visual)
       _scaffoldKey.currentState?.openEndDrawer();
       return;
    }
    
    final route = routes[index];
    PlatformUtils.logNavigationStart('Shell→$route');
    
    switch (index) {
      case 0: context.go('/dashboard'); break;
      case 1: context.go('/content'); break;
      case 2: context.go('/playlists'); break;
      case 3: context.go('/calendar'); break;
      case 4: context.go('/analytics'); break;
      case 5: context.go('/profile'); break;
    }
    
    Future.microtask(() => PlatformUtils.logNavigationEnd('Shell→$route'));
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width > 800;
    final selectedIndex = _calculateSelectedIndex(context);

    if (isDesktop) {
      return Scaffold(
        key: _scaffoldKey,
        endDrawer: const ActivityLogPanel(),
        body: Container(
          decoration: AppTheme.backgroundGradient,
          child: Row(
            children: [
              NavigationRail(
                backgroundColor: Colors.black45,
                selectedIndex: selectedIndex,
                onDestinationSelected: (int index) => _onItemTapped(index, context),
                labelType: NavigationRailLabelType.all,
                trailing: Expanded(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 20.0),
                      child: IconButton(
                        icon: const Icon(Icons.history, color: Colors.white54),
                        tooltip: "Activity Log",
                        onPressed: () => _scaffoldKey.currentState?.openEndDrawer(),
                      ),
                    ),
                  ),
                ),
                destinations: const <NavigationRailDestination>[
                   NavigationRailDestination(icon: Icon(LucideIcons.layoutDashboard), label: Text('Dashboard')),
                   NavigationRailDestination(icon: Icon(LucideIcons.files), label: Text('Content')),
                   NavigationRailDestination(icon: Icon(LucideIcons.listMusic), label: Text('Series')),
                   NavigationRailDestination(icon: Icon(LucideIcons.calendar), label: Text('Calendar')),
                   NavigationRailDestination(icon: Icon(LucideIcons.barChart2), label: Text('Analytics')),
                   NavigationRailDestination(icon: Icon(LucideIcons.user), label: Text('Profile')),
                ],
              ),
              const VerticalDivider(thickness: 1, width: 1, color: Colors.white12),
              Expanded(child: widget.child),
            ],
          ),
        ),
      );
    }

    // Mobile Layout
    return Scaffold(
      key: _scaffoldKey,
      endDrawer: const Drawer(width: 300, child: ActivityLogPanel()), 
      body: Column(
        children: [
           // Offline Indicator
           ValueListenableBuilder<bool>(
             valueListenable: MockRepository.isUsingMockData,
             builder: (context, isOffline, _) {
               if (!isOffline) return const SizedBox.shrink();
               return Container(
                 width: double.infinity,
                 color: const Color(0xFFE8A838),
                 padding: const EdgeInsets.symmetric(vertical: 4),
                 alignment: Alignment.center,
                 child: const Text(
                   "OFFLINE PREVIEW (Mock Data)",
                   style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 12),
                 ),
               );
             },
           ),
           Expanded(child: widget.child),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF161820),
        selectedIndex: selectedIndex,
        onDestinationSelected: (int index) => _onItemTapped(index, context),
        destinations: const <Widget>[
          NavigationDestination(icon: Icon(LucideIcons.layoutDashboard), label: 'Home'),
          NavigationDestination(icon: Icon(LucideIcons.files), label: 'Content'),
          NavigationDestination(icon: Icon(LucideIcons.listMusic), label: 'Series'),
          NavigationDestination(icon: Icon(LucideIcons.calendar), label: 'Calendar'),
          NavigationDestination(icon: Icon(LucideIcons.barChart2), label: 'Growth'),
          NavigationDestination(icon: Icon(LucideIcons.user), label: 'Profile'),
        ],
      ),
    );
  }
}
