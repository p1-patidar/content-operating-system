// Re-export AllContentScreen as ContentScreen for backward compatibility
export 'all_content_screen.dart' show AllContentScreen;

import 'package:flutter/material.dart';
import 'all_content_screen.dart';

/// Wrapper for backward compatibility with router
class ContentScreen extends StatelessWidget {
  const ContentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const AllContentScreen();
  }
}
