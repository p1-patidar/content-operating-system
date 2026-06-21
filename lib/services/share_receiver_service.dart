import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:receive_sharing_intent/receive_sharing_intent.dart';
import '../data/mock_repository.dart';
import '../models.dart';
import '../widgets/glass_dialog.dart';
import 'package:uuid/uuid.dart';

/// Service to handle incoming shared content from other apps.
class ShareReceiverService {
  static StreamSubscription<List<SharedMediaFile>>? _mediaSubscription;
  
  /// Initialize the share receiver. Call this in main.dart.
  /// Only works on Android and iOS - skipped on desktop/web.
  static void init(BuildContext context) {
    // Skip on non-mobile platforms (desktop, web)
    final isMobile = defaultTargetPlatform == TargetPlatform.android || 
                     defaultTargetPlatform == TargetPlatform.iOS;
    if (kIsWeb || !isMobile) {
      debugPrint("ShareReceiverService: Skipping on non-mobile platform");
      return;
    }
    
    // Handle shared media when app is opened from share
    ReceiveSharingIntent.instance.getInitialMedia().then((List<SharedMediaFile> files) {
      _handleSharedFiles(context, files);
    });

    // Handle shared media while app is running
    _mediaSubscription = ReceiveSharingIntent.instance.getMediaStream().listen(
      (List<SharedMediaFile> files) {
        _handleSharedFiles(context, files);
      },
      onError: (err) {
        debugPrint("ShareReceiver Error: $err");
      },
    );
  }

  /// Process shared files (including text)
  static void _handleSharedFiles(BuildContext context, List<SharedMediaFile> files) {
    if (files.isEmpty) return;
    
    // Get shared text from the first item
    // In newer versions, text is shared as a file with path containing the text
    String? sharedText;
    for (final file in files) {
      // Check if it's a text share (message field or path containing URL)
      if (file.message != null && file.message!.isNotEmpty) {
        sharedText = file.message;
        break;
      } else if (file.path.startsWith('http') || file.path.contains('://')) {
        sharedText = file.path;
        break;
      }
    }
    
    if (sharedText != null && sharedText.isNotEmpty) {
      _showShareDialog(context, sharedText);
    }
  }

  /// Clean up subscriptions
  static void dispose() {
    _mediaSubscription?.cancel();
  }

  /// Show a dialog to save the shared content as an Idea
  static void _showShareDialog(BuildContext context, String sharedText) {
    // Extract URL if present
    final urlPattern = RegExp(r'https?://[^\s]+');
    final match = urlPattern.firstMatch(sharedText);
    final url = match?.group(0) ?? sharedText;
    
    // Get accounts
    final accounts = MockRepository.accounts;
    if (accounts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No accounts available')),
      );
      return;
    }

    Account? selectedAccount = accounts.first;
    PlatformType? selectedPlatform = selectedAccount.enabledPlatforms.isNotEmpty 
        ? selectedAccount.enabledPlatforms.first 
        : null;
    final titleController = TextEditingController(text: 'Shared Idea');

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) {
          return GlassDialog(
            title: '📤 Save Shared Content',
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Shared URL/Text Preview
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.link, color: Colors.blueAccent, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          url,
                          style: const TextStyle(color: Colors.white70, fontSize: 13),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                
                // Title Input
                TextField(
                  controller: titleController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Title',
                    labelStyle: const TextStyle(color: Colors.white54),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Colors.white24),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Colors.blueAccent),
                    ),
                    filled: true,
                    fillColor: Colors.white.withOpacity(0.05),
                  ),
                ),
                const SizedBox(height: 16),
                
                // Account Dropdown
                DropdownButtonFormField<Account>(
                  value: selectedAccount,
                  dropdownColor: const Color(0xFF1E1E2E),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Account',
                    labelStyle: const TextStyle(color: Colors.white54),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Colors.white24),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Colors.blueAccent),
                    ),
                    filled: true,
                    fillColor: Colors.white.withOpacity(0.05),
                  ),
                  items: accounts.map((a) => DropdownMenuItem(
                    value: a,
                    child: Text(a.name),
                  )).toList(),
                  onChanged: (val) {
                    setState(() {
                      selectedAccount = val;
                      selectedPlatform = val?.enabledPlatforms.isNotEmpty == true 
                          ? val!.enabledPlatforms.first 
                          : null;
                    });
                  },
                ),
                const SizedBox(height: 12),
                
                // Platform Dropdown
                DropdownButtonFormField<PlatformType>(
                  value: selectedPlatform,
                  dropdownColor: const Color(0xFF1E1E2E),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Platform',
                    labelStyle: const TextStyle(color: Colors.white54),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Colors.white24),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Colors.blueAccent),
                    ),
                    filled: true,
                    fillColor: Colors.white.withOpacity(0.05),
                  ),
                  items: (selectedAccount?.enabledPlatforms ?? []).map((p) => DropdownMenuItem(
                    value: p,
                    child: Text(_platformName(p)),
                  )).toList(),
                  onChanged: (val) => setState(() => selectedPlatform = val),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
              ),
              ElevatedButton.icon(
                icon: const Icon(Icons.save),
                label: const Text('Save as Idea'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueAccent,
                  foregroundColor: Colors.white,
                ),
                onPressed: () async {
                  if (selectedAccount == null || selectedPlatform == null) {
                    return;
                  }
                  
                  // Create new content item
                  final newItem = ContentItem(
                    id: const Uuid().v4(),
                    accountId: selectedAccount!.id,
                    platform: selectedPlatform!,
                    type: ContentType.short,
                    status: ContentStatus.idea,
                    title: titleController.text.isEmpty ? 'Shared Idea' : titleController.text,
                    notes: sharedText,
                    updatedAt: DateTime.now(),
                  );
                  
                  await MockRepository.addContent(newItem);
                  
                  if (context.mounted) {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('✅ Saved "${newItem.title}" as Idea'),
                        backgroundColor: Colors.green.shade700,
                      ),
                    );
                  }
                },
              ),
            ],
          );
        },
      ),
    );
  }
  
  static String _platformName(PlatformType type) {
    switch (type) {
      case PlatformType.youtube: return 'YouTube';
      case PlatformType.instagram: return 'Instagram';
      case PlatformType.x: return 'X';
      case PlatformType.linkedin: return 'LinkedIn';
    }
  }
}
