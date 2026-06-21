import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../screens/shell_screen.dart';
import '../screens/dashboard_screen.dart';
import '../screens/content_screen.dart';
import '../screens/calendar_screen.dart';
import '../screens/analytics_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/platform_detail_screen.dart';
import '../screens/playlists_screen.dart';
import '../screens/playlist_detail_screen.dart';
import '../models.dart';


final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<NavigatorState> _shellNavigatorKey = GlobalKey<NavigatorState>();

final appRouter = GoRouter(
  navigatorKey: rootNavigatorKey,
  initialLocation: '/dashboard',
  routes: [
    ShellRoute(
      navigatorKey: _shellNavigatorKey,
      builder: (context, state, child) {
        return ShellScreen(child: child);
      },
      routes: [
        GoRoute(
          path: '/dashboard',
          builder: (context, state) => const DashboardScreen(),
        ),
        GoRoute(
          path: '/content',
          builder: (context, state) => const ContentScreen(),
        ),
        GoRoute(
          path: '/playlists',
          builder: (context, state) => const PlaylistsScreen(),
        ),
        GoRoute(
          path: '/calendar',
          builder: (context, state) => const CalendarScreen(),
        ),

        GoRoute(
          path: '/analytics',
          builder: (context, state) => const AnalyticsScreen(),
        ),
        GoRoute(
          path: '/profile',
          builder: (context, state) => const ProfileScreen(),
        ),
      ],
    ),
    GoRoute(
      path: '/settings',
      parentNavigatorKey: rootNavigatorKey, // Fullscreen
      builder: (context, state) => const SettingsScreen(),
    ),
    GoRoute(
      path: '/platform',
      parentNavigatorKey: rootNavigatorKey, // Fullscreen details
      builder: (context, state) {
        final extras = state.extra as Map<String, dynamic>?;
        if (extras == null) return const Scaffold(body: Center(child: Text("Missing args")));
        return PlatformDetailScreen(
          account: extras['account'] as Account?,
          platform: extras['platform'] as Platform?,
        );
      },
    ),
    GoRoute(
      path: '/playlist/:id',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) {
        final playlistId = state.pathParameters['id']!;
        return PlaylistDetailScreen(playlistId: playlistId);
      },
    ),
  ],
);

