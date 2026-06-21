import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'core/constants/app_theme.dart';
import 'data/mock_repository.dart';
import 'services/share_receiver_service.dart';
import 'router/app_router.dart';
import 'widgets/global_notification_overlay.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase with explicit options for all platforms
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    print("Firebase Initialized Successfully! 🔥");
  } catch (e) {
    print("Firebase Initialization Failed: $e");
  }
  
  // Initialize Mock Repository (Depends on Firebase)
  await MockRepository.init();

  runApp(const PCOSApp());
}

class PCOSApp extends StatefulWidget {
  const PCOSApp({super.key});

  @override
  State<PCOSApp> createState() => _PCOSAppState();
}

class _PCOSAppState extends State<PCOSApp> {
  @override
  void initState() {
    super.initState();
    // Initialize share receiver after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Use the router's navigator key context
      final ctx = rootNavigatorKey.currentContext;
      if (ctx != null) {
        ShareReceiverService.init(ctx);
      }
    });
  }

  @override
  void dispose() {
    ShareReceiverService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      routerConfig: appRouter,
      title: 'ContentOS',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      builder: (context, child) {
        return GlobalNotificationOverlay(child: child!);
      },
    );
  }
}
