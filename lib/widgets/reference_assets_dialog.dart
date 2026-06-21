import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../data/mock_repository.dart';

class ReferenceAssetsDialog extends StatefulWidget {
  const ReferenceAssetsDialog({super.key});

  @override
  State<ReferenceAssetsDialog> createState() => _ReferenceAssetsDialogState();
}

class _ReferenceAssetsDialogState extends State<ReferenceAssetsDialog> {
  final GlobalKey<ScaffoldMessengerState> _scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    // Listen for errors
    MockRepository.lastUploadErrorNotifier.addListener(_onError);
  }

  @override
  void dispose() {
    MockRepository.lastUploadErrorNotifier.removeListener(_onError);
    super.dispose();
  }

  void _onError() {
    final error = MockRepository.lastUploadErrorNotifier.value;
    if (error != null && mounted) {
       _scaffoldMessengerKey.currentState?.showSnackBar(
         SnackBar(content: Text(error), backgroundColor: Colors.redAccent),
       );
    }
  }

  Future<void> _pickFiles() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: true,
      withData: true, // Needed for Web bytes
    );

    if (result != null) {
      // Start Background Upload
      // Notify immediately via UI
      if (mounted) {
         _scaffoldMessengerKey.currentState?.showSnackBar(
           const SnackBar(content: Text('Starting background upload... ☁️'), duration: Duration(seconds: 2)),
         );
      }
      
      // Fire and forget logic in Repository
      MockRepository.uploadAndAddAssets(result.files);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ScaffoldMessenger(
      key: _scaffoldMessengerKey,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            width: 500,
            height: 600,
            decoration: BoxDecoration(
              color: const Color(0xFF1E1E1E).withOpacity(0.95),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withOpacity(0.1)),
              boxShadow: [
                 BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 20, offset: const Offset(0, 10)),
              ],
            ),
            child: Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                       Container(
                         padding: const EdgeInsets.all(8),
                         decoration: BoxDecoration(color: Colors.purpleAccent.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                         child: const Icon(LucideIcons.image, color: Colors.purpleAccent),
                       ),
                       const SizedBox(width: 12),
                       const Expanded(
                         child: Column(
                           crossAxisAlignment: CrossAxisAlignment.start,
                           children: [
                             Text("Reference Photos", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                             Text("Universal visual references for AI generation", style: TextStyle(fontSize: 12, color: Colors.white54)),
                           ],
                         ),
                       ),
                       IconButton(
                         icon: const Icon(Icons.close, color: Colors.white54),
                         onPressed: () => Navigator.pop(context),
                       ),
                    ],
                  ),
                ),
                
                // Progress Bar
                ValueListenableBuilder<bool>(
                   valueListenable: MockRepository.isUploadingNotifier,
                   builder: (context, isUploading, child) {
                      if (!isUploading) return const Divider(height: 1, color: Colors.white10);
                      return const LinearProgressIndicator(minHeight: 2, backgroundColor: Colors.transparent, color: Colors.purpleAccent);
                   },
                ),
                
                // Grid
                Expanded(
                  child: ValueListenableBuilder<List<String>>(
                    valueListenable: MockRepository.referenceAssetsNotifier,
                    builder: (context, assets, child) {
                      return assets.isEmpty 
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(LucideIcons.imagePlus, size: 48, color: Colors.white.withOpacity(0.1)),
                              const SizedBox(height: 16),
                              const Text("No reference photos yet", style: TextStyle(color: Colors.white30)),
                              const SizedBox(height: 8),
                              OutlinedButton.icon(
                                icon: const Icon(Icons.add_photo_alternate),
                                label: const Text("Add Photos"),
                                onPressed: _pickFiles,
                              )
                            ],
                          ),
                        )
                      : GridView.builder(
                          padding: const EdgeInsets.all(20),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 1,
                          ),
                          itemCount: assets.length + 1,
                          itemBuilder: (context, index) {
                            if (index == assets.length) {
                              // Add Button
                              return InkWell(
                                onTap: _pickFiles,
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  decoration: BoxDecoration(
                                    border: Border.all(color: Colors.white10, style: BorderStyle.solid),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(Icons.add, color: Colors.white54),
                                ),
                              );
                            }
                            
                            // Image Item
                            final url = assets[index];
                            return Stack(
                              fit: StackFit.expand,
                              children: [
                                InkWell(
                                  onTap: () {
                                    Clipboard.setData(ClipboardData(text: url));
                                    _scaffoldMessengerKey.currentState?.showSnackBar(
                                      const SnackBar(content: Text('Reference URL copied to clipboard! 📋'), duration: Duration(seconds: 1)),
                                    );
                                  },
                                  borderRadius: BorderRadius.circular(12),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Image.network(
                                      url, 
                                      fit: BoxFit.cover,
                                      loadingBuilder: (ctx, child, progress) {
                                        if (progress == null) return child;
                                        return Container(color: Colors.white10, child: const Center(child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))));
                                      },
                                      errorBuilder: (ctx, err, _) => const Center(child: Icon(Icons.broken_image, size: 16, color: Colors.white24)),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  top: 4,
                                  right: 4,
                                  child: InkWell(
                                    onTap: () async {
                                      await MockRepository.removeReferenceAsset(url);
                                      // No setState needed as ValueNotifier handles rebuild
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                                      child: const Icon(Icons.close, size: 12, color: Colors.white),
                                    ),
                                  ),
                                )
                              ],
                            );
                          },
                        );
                    }
                  ),
                ),
                
                // Footer info
                Container(
                  padding: const EdgeInsets.all(16),
                  color: Colors.black12,
                  child: Row(
                    children: [
                       const Icon(Icons.cloud_done, size: 16, color: Colors.tealAccent),
                       const SizedBox(width: 8),
                       Expanded(child: Text("Photos are synced to Cloud Storage & ${kIsWeb ? 'available everywhere' : 'persisted'}.", style: const TextStyle(fontSize: 12, color: Colors.white30))),
                       ElevatedButton(
                         onPressed: () => Navigator.pop(context),
                         style: ElevatedButton.styleFrom(backgroundColor: Colors.white24),
                         child: const Text("Done"),
                       )
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
