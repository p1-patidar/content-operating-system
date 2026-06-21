import 'package:lucide_icons/lucide_icons.dart'; // NEW
import 'package:intl/intl.dart';
import 'dart:convert'; // For base64Decode
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // For Clipboard
import 'package:universal_html/html.dart' as html; // For web download
import 'package:flutter_svg/flutter_svg.dart';
import '../services/gemini_service.dart';
import '../services/storage_service.dart'; // NEW
import '../data/persistence_service.dart';
import '../services/csv_export_service.dart';
import '../core/constants/app_theme.dart';
import '../models.dart';
import '../services/playlist_manager.dart'; // NEW
import '../data/mock_repository.dart';

import '../data/persistence_service.dart'; // For prompt persistence
import '../logic/transition_guard.dart';
import '../widgets/glass_dialog.dart';
import '../widgets/reference_assets_dialog.dart';
import '../widgets/gradient_snackbar.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/consistent_section.dart'; // NEW
import '../widgets/primary_action_button.dart'; // NEW
import '../widgets/content_list_item.dart'; // NEW
import '../widgets/section_header.dart'; // NEW
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:file_picker/file_picker.dart';
import '../widgets/consistent_field.dart';
// import '../widgets/pcos_text_field.dart';

class PlatformDetailScreen extends StatefulWidget {
  final Account? account;
  final Platform? platform;
  final ContentStatus? initialFilter;
  
  const PlatformDetailScreen({
    super.key,
    this.account,
    this.platform,
    this.initialFilter,
  });

  @override
  State<PlatformDetailScreen> createState() => _PlatformDetailScreenState();
}

class _PlatformDetailScreenState extends State<PlatformDetailScreen> {
  ContentStatus? _filterStatus;
  final Set<String> _selectedIds = {};
  bool _isSelectionMode = false;
  bool _showMoreFilters = false; // For two-tier filtering
  
  // Primary filters (always visible)
  static const List<ContentStatus?> _primaryFilters = [null, ContentStatus.idea, ContentStatus.editing, ContentStatus.scheduled];
  // Secondary filters (hidden under "More")
  static const List<ContentStatus> _secondaryFilters = [ContentStatus.scripted, ContentStatus.shot, ContentStatus.edited, ContentStatus.live, ContentStatus.completed, ContentStatus.onHold];
  
  ContentStatus? _getNextStatus(ContentStatus current) {
    if (current == ContentStatus.live) return null;
    if (current == ContentStatus.onHold) return ContentStatus.idea;
    return ContentStatus.values[current.index + 1];
  }
  
  ContentStatus? _getPrevStatus(ContentStatus current) {
    if (current == ContentStatus.idea) return null;
    return ContentStatus.values[current.index - 1];
  }
  
  // Controllers
  late TextEditingController _titleController;
  late TextEditingController _notesController;
  late TextEditingController _scriptController;
  late TextEditingController _scriptTypeController;
  late TextEditingController _scriptPromptController; // For AI Prompt
  late TextEditingController _closingRemarksController;
  
  @override
  void initState() {
    super.initState();
    // Set initial filter from constructor if provided
    if (widget.initialFilter != null) {
      _filterStatus = widget.initialFilter;
    }
    
    // Initialize Controllers
    _titleController = TextEditingController();
    _notesController = TextEditingController();
    _scriptController = TextEditingController();
    _scriptTypeController = TextEditingController();
    _scriptPromptController = TextEditingController();
    _closingRemarksController = TextEditingController();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    _scriptController.dispose();
    _scriptTypeController.dispose();
    _scriptPromptController.dispose();
    _closingRemarksController.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    // First try to use constructor params, then fall back to route args
    Account? account = widget.account;
    Platform? platform = widget.platform;
    
    // Calculate layout metrics early for closures
    final screenWidth = MediaQuery.of(context).size.width;
    final isWide = screenWidth >= 400; // Adjusted for dialog insets (approx 380px internal)
    final isMedium = screenWidth >= 340 && screenWidth < 400;
    
    if (account == null || platform == null) {
      // Extract arguments with safety check (for Web Refresh/Hot Restart)
      final settings = ModalRoute.of(context)?.settings;
      final args = settings?.arguments;

      if (args == null || args is! Map) {
         return Scaffold(
           body: Center(
             child: Column(
               mainAxisAlignment: MainAxisAlignment.center,
               children: [
                 const Text("Navigation Lost", style: TextStyle(fontSize: 20)),
                 const SizedBox(height: 16),
                 ElevatedButton(
                   onPressed: () => Navigator.pushReplacementNamed(context, '/'),
                   child: const Text("Return to Dashboard"),
                 ),
               ],
             ),
           ),
         );
      }
      account = args['account'] as Account;
      platform = args['platform'] as Platform;
    }
    
    // At this point account and platform are definitely not null
    final Account acc = account!;
    final Platform plat = platform!;
    
    return StreamBuilder<List<ContentItem>>(
      stream: MockRepository.contentStream,
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Scaffold(body: Center(child: CircularProgressIndicator()));
        
        // Filter items for this account/platform
        final allContent = snapshot.data!
            .where((c) => c.accountId == acc.id && c.platform == plat.type)
            .toList();
            
        // Calculate Dynamic Counts
        final Map<ContentStatus, int> dynamicCounts = {};
        for (var s in ContentStatus.values) {
           dynamicCounts[s] = allContent.where((c) => c.status == s).length;
        }
            
        var displayContent = allContent;
        if (_filterStatus != null) {
          displayContent = displayContent.where((c) => c.status == _filterStatus).toList();
        }

        return Scaffold(
          extendBodyBehindAppBar: true,
          backgroundColor: Colors.transparent,
          appBar: _isSelectionMode
            ? AppBar(
                backgroundColor: Colors.blueGrey.shade900,
                leading: IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    setState(() {
                      _isSelectionMode = false;
                      _selectedIds.clear();
                    });
                  },
                ),
                title: Text("${_selectedIds.length} Selected"),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.download),
                    tooltip: "Export Selected",
                    onPressed: _selectedIds.isEmpty ? null : () {
                      final selectedItems = allContent.where((c) => _selectedIds.contains(c.id)).toList();
                      final csvService = CsvExportService();
                      final csvData = csvService.generateCsv(selectedItems);
                      csvService.downloadCsv(csvData, "bulk_export_${DateTime.now().millisecondsSinceEpoch}.csv");
                      
                      setState(() {
                        _isSelectionMode = false;
                        _selectedIds.clear();
                      });
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Exported ${selectedItems.length} items! 📥")));
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete, color: Colors.redAccent),
                    tooltip: "Delete Selected",
                    onPressed: _selectedIds.isEmpty ? null : () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (context) => GlassDialog(
                          title: "Delete ${_selectedIds.length} Items?",
                          content: const Text("This cannot be undone.", style: TextStyle(color: Colors.white70)),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel", style: TextStyle(color: Colors.white70))),
                            TextButton(
                              onPressed: () => Navigator.pop(context, true),
                              child: const Text("Delete", style: TextStyle(color: Colors.redAccent)),
                            ),
                          ],
                        ),
                      );

                      if (confirm == true) {
                        for (var id in _selectedIds) {
                          await MockRepository.deleteContent(id);
                        }
                        if (context.mounted) {
                          setState(() {
                            _isSelectionMode = false;
                            _selectedIds.clear();
                          });
                          GradientSnackbar.show(context, "Items Deleted 🗑️", isError: true);
                        }
                      }
                    },
                  ),
                ],
              )
            : AppBar(
             backgroundColor: Colors.transparent,
             elevation: 0,
             iconTheme: const IconThemeData(color: Colors.white),
             title: Row(
               children: [
                 Hero(
                   tag: 'platform_icon_${plat.type.name}',
                   child: SvgPicture.asset(
                      plat.type == PlatformType.youtube ? 'assets/icons/youtube.svg' : 
                      plat.type == PlatformType.instagram ? 'assets/icons/instagram.svg' :
                      plat.type == PlatformType.x ? 'assets/icons/x.svg' : 'assets/icons/linkedin.svg',
                      width: 24,
                      height: 24,
                      colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn), // Ensure it fits the dark theme
                   ),
                 ),
                 const SizedBox(width: 8),
                 Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(acc.name, style: const TextStyle(fontSize: 12, color: Colors.white70)),
                    Text(plat.displayName, style: const TextStyle(fontSize: 18, color: Colors.white)),
                  ],
                 ),
               ],
             ),
          ),
          body: Container(
            decoration: AppTheme.backgroundGradient,
            child: SafeArea(
              child: Column(
                children: [
                  _buildFilters(allContent),
                  Expanded(
                    child: displayContent.isEmpty 
                      ? EmptyStateWidget(
                          svgAsset: 'assets/icons/empty_content.svg',
                          message: "No content here yet",
                          subMessage: "Tap the + button to start creating.",
                        )
                      : AnimationLimiter(
                          child: ListView.separated(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            itemCount: displayContent.length,
                            separatorBuilder: (_, __) => const Divider(height: 1, color: Colors.white10),
                            itemBuilder: (context, index) {
                              final item = displayContent[index];
                              // ... existing logic ...
                              final nextStatus = _getNextStatus(item.status);
                              final prevStatus = _getPrevStatus(item.status);

                              final isSelected = _selectedIds.contains(item.id);

                              return AnimationConfiguration.staggeredList(
                                position: index,
                                duration: const Duration(milliseconds: 375),
                                child: SlideAnimation(
                                  verticalOffset: 50.0,
                                  child: FadeInAnimation(
                                    child: Dismissible(
                                        key: ValueKey(item.id),
                                        direction: _isSelectionMode ? DismissDirection.none : DismissDirection.horizontal, // Disable swipe in selection mode
                                        background: Container(
                                          margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 16),
                                          decoration: BoxDecoration(color: Colors.green.withOpacity(0.8), borderRadius: BorderRadius.circular(16)),
                                          alignment: Alignment.centerLeft,
                                          padding: const EdgeInsets.only(left: 24),
                                          child: const Icon(Icons.arrow_forward, color: Colors.white),
                                        ),
                                        secondaryBackground: Container(
                                          margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 16),
                                          decoration: BoxDecoration(color: Colors.orange.withOpacity(0.8), borderRadius: BorderRadius.circular(16)),
                                          alignment: Alignment.centerRight,
                                          padding: const EdgeInsets.only(right: 24),
                                          child: const Icon(Icons.arrow_back, color: Colors.white),
                                        ),
                                        confirmDismiss: (direction) async {
                                          final isForward = direction == DismissDirection.startToEnd;
                                          final target = isForward ? nextStatus : prevStatus;
                                          if (target == null) return false;

                                          if (isForward) {
                                            final allowed = TransitionGuard.canTransition(item.status, target, dynamicCounts);
                                            if (!allowed) {
                                              final reason = TransitionGuard.checkBlockReasonForTarget(target, dynamicCounts);
                                              final feedback = FeedbackDispatcher.getFeedbackForBlock(reason);
                                              GradientSnackbar.show(context, feedback.message, isError: true);
                                              return false;
                                            }
                                          }
                                          
                                          // Update Status via Repository
                                          final updatedItem = item.copyWith(status: target);
                                          await MockRepository.updateContent(updatedItem);
                                          return false; 
                                        },
                                        child: ContentListItem(
                                          item: item,
                                          isSelected: _isSelectionMode ? isSelected : null,
                                          onLongPress: () {
                                            setState(() {
                                              _isSelectionMode = true;
                                              _selectedIds.add(item.id);
                                            });
                                          },
                                          onSelectToggle: (val) {
                                              setState(() {
                                                if (val == true) {
                                                  _selectedIds.add(item.id);
                                                } else {
                                                  _selectedIds.remove(item.id);
                                                  if (_selectedIds.isEmpty) _isSelectionMode = false;
                                                }
                                              });
                                          },
                                          onTap: _isSelectionMode 
                                            ? () {
                                                setState(() {
                                                  if (isSelected) {
                                                    _selectedIds.remove(item.id);
                                                    if (_selectedIds.isEmpty) _isSelectionMode = false;
                                                  } else {
                                                    _selectedIds.add(item.id);
                                                  }
                                                });
                                              }
                                            : () => _showEditDialog(item, plat, dynamicCounts),
                                        ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Downloads a base64 image data URL as a file
  void _downloadImage(String dataUrl, String title) {
    try {
      // Use universal_html for web download
      final anchor = html.AnchorElement(href: dataUrl)
        ..setAttribute('download', '${title.replaceAll(' ', '_')}_thumbnail.png')
        ..style.display = 'none';
      html.document.body?.children.add(anchor);
      anchor.click();
      anchor.remove();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Image downloaded! 📥'), duration: Duration(seconds: 1)),
        );
      }
    } catch (e) {
      debugPrint('Download error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Download failed: $e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  Future<void> _showEditDialog(ContentItem item, Platform platform, Map<ContentStatus, int> statusCounts) async {
    final _scriptController = TextEditingController(text: item.script);
    final _notesController = TextEditingController(text: item.notes);
    final _closingRemarksController = TextEditingController(text: item.closingRemarks); // NEW: Closing Remarks
    final _scriptTypeController = TextEditingController(text: item.scriptType);
    final _titleController = TextEditingController(text: item.title); // NEW: Editable Title
    
    // Layout Metrics (Local scope for dialog)
    final screenWidth = MediaQuery.of(context).size.width;
    final isWide = screenWidth >= 400; 

    // Checklist Logic (Lifted to top scope)
    Map<String, bool> localChecklist = Map<String, bool>.from(item.shootingChecklist ?? {});
    Map<String, bool> localEditingChecklist = Map<String, bool>.from(item.editingChecklist ?? {});
    Map<String, bool> localLiveChecklist = Map<String, bool>.from(item.liveChecklist ?? {});
    Map<String, String> localLiveRemarks = Map<String, String>.from(item.liveRemarks ?? {});

    // Default Keys
    final checklistKeys = [
      "Script finished", "Props/Outfits ready", "Lighting setup", "Camera/Mic ready", "Memory card clear"
    ];
    if (localChecklist.isEmpty) for (var k in checklistKeys) localChecklist[k] = false;

    final editingKeys = [
      "Footage imported", "Rough cut done", "Captions added", "Music/SFX added", "Thumbnail created"
    ];
    if (localEditingChecklist.isEmpty) for (var k in editingKeys) localEditingChecklist[k] = false;

    final liveKeys = [
      "Uploaded to Platform", "Thumbnail set", "Caption/Title pasted", "Tags added", "Published/Scheduled"
    ];
    if (localLiveChecklist.isEmpty) for (var k in liveKeys) localLiveChecklist[k] = false;
    
    // Custom Script Type persistence loading is no longer needed for text input
    
    bool _isEditingComplete = false;
    // Loading states for AI generation [field_key] -> bool
    Map<String, bool> _aiLoading = {};
    // Manually unlocked stages (for editing future stages)
    Set<int> _unlockedStages = {};
    // Collapsed section indices for collapsible panels (past sections default collapsed)
    Set<int> _collapsedSections = {};

    /// Isolated background upload to prevent web crashes
    Future<void> _uploadThumbnailInBackground({
      required String base64Image,
      required String userId,
      required String itemId,
      required TextEditingController controller,
      required String platformName,
      required ContentItem item,
    }) async {
      try {
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final path = 'generated_thumbnails/$userId/${itemId}_$timestamp.png';
        
        debugPrint("_uploadThumbnailInBackground: Starting upload to $path...");
        
        final url = await StorageService.uploadBase64(path, base64Image);
        
        if (url != null && mounted) {
          debugPrint("✅ _uploadThumbnailInBackground: Success: $url");
          controller.text = url;
          
          // Persist to Firestore
          try {
            PlatformType pType = PlatformType.youtube;
            if (platformName.contains('YouTube')) pType = PlatformType.youtube;
            else if (platformName.contains('Instagram')) pType = PlatformType.instagram;
            else if (platformName.contains('X') || platformName.contains('Twitter')) pType = PlatformType.x;
            else if (platformName.contains('LinkedIn')) pType = PlatformType.linkedin;
            
            final meta = item.getMetadata(pType);
            meta.thumbnailLocation = url;
            await MockRepository.updateContent(item);
            debugPrint("✅ Auto-persisted thumbnail URL to Firestore");
          } catch (e) {
            debugPrint("❌ Background Firestore save failed: $e");
          }
        } else {
          debugPrint("⚠️ _uploadThumbnailInBackground: Upload returned null or widget unmounted.");
        }
      } catch (e, stack) {
        debugPrint("❌ _uploadThumbnailInBackground: Failed: $e");
        debugPrint("Stack: $stack");
      }
    }
    /// Injects dynamic context into raw prompts (Channel Name, Title, etc.)
    String _injectPromptContext(String rawPrompt, String platformName) {
      if (rawPrompt.isEmpty) return rawPrompt;
      
      String processed = rawPrompt;
      
      // 1. Channel Name
      final channelName = widget.account?.name ?? 'My Channel';
      processed = processed.replaceAll('[Channel Name]', channelName);
      
      // 2. Profile Context
      final profileContext = widget.account?.description ?? '';
      processed = processed.replaceAll('[Profile Context]', profileContext);
      
      // 3. Title
      processed = processed.replaceAll('[Title]', item.title);
      
      // 4. Notes/Script
      final script = item.script ?? '';
      processed = processed.replaceAll('[Notes]', script);
      processed = processed.replaceAll('[Script]', script);
      
      // 5. Platform
      processed = processed.replaceAll('[Platform]', platformName);
      
      return processed;
    }

    Future<void> _generateAIField(
      TextEditingController controller, 
      String platformName, 
      String fieldLabel, 
      String promptKey,

      void Function(VoidCallback) setStateDialog, 
      Map<PlatformType, Map<String, TextEditingController>> strategies, {
      Function(String result)? onSuccess,
    }) async {
       // Entry point logging
       debugPrint("_generateAIField: CALLED for $platformName / $fieldLabel / $promptKey");
       
       // API keys are now hardcoded in GeminiService - no need to check here

       setStateDialog(() => _aiLoading[fieldLabel] = true);

       try {
         // 2. Get User's Prompt or Default
         // Resolve specific key: e.g. "YouTube_thumbnail" derived from "thumbnail_prompt"
         final type = promptKey.replaceAll('_prompt', '');
         final specificKey = "${platformName}_${type}"; 
         
         // Try specific -> generic -> fallback
         String rawPrompt = MockRepository.aiPrompts[specificKey] ?? MockRepository.aiPrompts[promptKey] ?? "";
         
         // Apply Context Injection
         String userPrompt = _injectPromptContext(rawPrompt, platformName);
         
         if (userPrompt.isEmpty) {
             // Fallback defaults
         if (userPrompt.isEmpty) {
             // Fallback to Generic Defaults (loaded from assets)
             if (promptKey == 'metadata_prompt') userPrompt = MockRepository.aiPrompts['metadata_prompt'] ?? "Generate optimized metadata...";
             if (promptKey == 'script_prompt') userPrompt = MockRepository.aiPrompts['script_prompt'] ?? "Write a script...";
             if (promptKey == 'thumbnail_prompt') userPrompt = MockRepository.aiPrompts['thumbnail_prompt'] ?? "Describe a thumbnail...";
             if (promptKey == 'caption_prompt') userPrompt = MockRepository.aiPrompts['caption_prompt'] ?? "Write an engaging caption...";
             if (promptKey == 'tags_prompt') userPrompt = MockRepository.aiPrompts['tags_prompt'] ?? "Generate relevant hashtags...";
             if (promptKey == 'pinned_prompt') userPrompt = MockRepository.aiPrompts['pinned_prompt'] ?? "Write a pinned comment...";
             
             if (promptKey == 'pinned_prompt') userPrompt = MockRepository.aiPrompts['pinned_prompt'] ?? "Write a pinned comment...";
             if (promptKey == 'thumbnail_prompt_shorts') userPrompt = MockRepository.aiPrompts['thumbnail_prompt_shorts'] ?? "Vertical thumbnail...";
             if (promptKey == 'thumbnail_prompt_long') userPrompt = MockRepository.aiPrompts['thumbnail_prompt_long'] ?? "Horizontal thumbnail...";
             
             // Absolute safety fallback if assets missing
             if (userPrompt.isEmpty) userPrompt = "Generate content for $fieldLabel";
         }
         }

         String result;

          // BRANCH: THUMBNAIL (MULTIMODAL)
          if (promptKey.startsWith('thumbnail_prompt')) {
             final refs = MockRepository.referenceAssets;
             
             // Resolve Platform Title
             String platformTitle = "";
             PlatformType? pType;
             // Naive matching or helper. We can use logic from switch cases elsewhere but here simpler:
             if (platformName.contains("YouTube")) pType = PlatformType.youtube;
             else if (platformName.contains("Instagram")) pType = PlatformType.instagram;
             else if (platformName.contains("X") || platformName.contains("Twitter")) pType = PlatformType.x;
             else if (platformName.contains("LinkedIn")) pType = PlatformType.linkedin;
             
             if (pType != null && strategies.containsKey(pType)) {
                platformTitle = strategies[pType]!['title']?.text ?? "";
             }
             if (platformTitle.isEmpty) platformTitle = item.title; // Fallback to main title

             final profileContext = widget.account?.description ?? "";
             
             String specializedPrompt = """
$userPrompt

--- CONTEXT ---
Platform: $platformName
Video Title: $platformTitle
Creator Profile: $profileContext
Script/Topic: ${item.script ?? 'Content about ${item.title}'}
""";
             
             
             // 1. Generate Description (Prompt) using Gemini 1.5 Flash (Multimodal)
             result = await GeminiService.generateThumbnailDescription(
               promptTemplate: specializedPrompt,
               referenceImageUrls: refs, // Uses ALL uploaded references
             );
             
             // 2. Generate Actual Image using Imagen 3 (Text-to-Image)
             // We use the detailed description from step 1 as the prompt for step 2.
             // Prefixing to ensure high quality
             final imagePrompt = "High quality, 8k, cinematic lighting. $result";
             
             final base64Image = await GeminiService.generateImage(prompt: imagePrompt); // Returns data:image/png;base64,...
             
              // 3. INSTANT PREVIEW: Show base64 image immediately (no upload wait)
              debugPrint("_generateAIField: Setting base64 preview immediately...");
              controller.text = base64Image;
              setStateDialog(() {}); // Trigger UI rebuild to show preview
              
              // 4. BACKGROUND UPLOAD: Queue upload without blocking UI
              if (base64Image.startsWith("data:image")) {
                 // Fire-and-forget upload with silent UI update on completion
                 // Using delayed + full error isolation to prevent web crashes
                 Future.delayed(const Duration(milliseconds: 100), () {
                   _uploadThumbnailInBackground(
                     base64Image: base64Image,
                     userId: widget.account?.id ?? 'anon',
                     itemId: item.id,
                     controller: controller,
                     platformName: platformName,
                     item: item,
                   );
                 });
              }
              
              result = base64Image; // Return base64 for immediate display
          } 
         // BRANCH: TEXT METADATA
         else {
            String basePrompt = "$userPrompt\n\nSpecific Task: Generate a ${fieldLabel} for ${platformName}. Return only the ${fieldLabel}.";
            if (fieldLabel == 'Tags') basePrompt += " Return as comma-separated values.";

            result = await GeminiService.generateMetadata(
              script: item.script ?? "",
              promptTemplate: basePrompt,
              contentType: item.type.name,
              platformName: platformName,
            );
         }

             debugPrint("_generateAIField: Result (or URL) received: ${result.substring(0, result.length > 50 ? 50 : result.length)}...");
             
             // Note: Thumbnail auto-save now happens in background upload task above

             // Set result to controller (UI Update) - skip for thumbnails as already set above
          if (fieldLabel != 'Thumbnail') {
            controller.text = result;
          }
          debugPrint("_generateAIField: Controller text set. Current value starts with: ${controller.text.substring(0, controller.text.length > 50 ? 50 : controller.text.length)}...");
         
         if (onSuccess != null) {
            onSuccess(result);
         }
         debugPrint("_generateAIField: Completed $fieldLabel generation.");
       } catch (e) {
          debugPrint("❌ _generateAIField Final Catch: $e");
       } finally {
         if (mounted) {
            setStateDialog(() => _aiLoading[fieldLabel] = false);
         }
       }
    }
    

    
    
    // --- Data Initialization ---
    // Checklist variables and keys moved to top of method (lines 416+)
    int _selectedPlatformIndex = PlatformType.values.indexOf(platform.type);


    Map<PlatformType, Map<String, TextEditingController>> strategies = {};
    Map<PlatformType, DateTime?> scheduleDates = {};

    for (var type in PlatformType.values) {
       final meta = item.getMetadata(type);
       strategies[type] = {
          'title': TextEditingController(text: meta.title),
          'caption': TextEditingController(text: meta.caption),
          'tags': TextEditingController(text: meta.tags),
          'pinned': TextEditingController(text: meta.pinnedComment),
          'thumbnail': TextEditingController(text: meta.thumbnailLocation),
       };
       scheduleDates[type] = meta.scheduledDate;
    }
    
    // Tag Tokenization
    List<String> localTags = item.tags.isEmpty ? [] : item.tags.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    final _tagInputController = TextEditingController();

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder( 
          builder: (context, setStateDialog) {

            // --- Bulk AI Generation (Scoped to Dialog) ---
            TextEditingController? _bulkPromptController; // Scoped to dialog
            TextEditingController _scriptPromptController = TextEditingController(); 
            bool _scriptPromptLoaded = false;
            bool _showBulkPrompt = false;

            // --- Playlist Membership State ---
            List<PlaylistMembership> _liveMemberships = item.playlistMembership != null ? List.from(item.playlistMembership!) : [];

            void _togglePlaylistMembership(String playlistId, bool isSelected) async {
               try {
                 if (isSelected) {
                   await PlaylistManager().addItemToPlaylist(playlistId, item.id);
                 } else {
                   await PlaylistManager().removeItem(playlistId, item.id);
                 }
                 // Refresh local state from Source of Truth
                 final freshItem = MockRepository.items.firstWhere((i) => i.id == item.id);
                 setStateDialog(() {
                   _liveMemberships = freshItem.playlistMembership != null ? List.from(freshItem.playlistMembership!) : [];
                 });
               } catch (e) {
                 debugPrint("Playlist toggle failed: $e");
               }
            }

            Widget _buildPlaylistSection() {
               return ConsistentSection(
                 title: "Series & Playlists",
                 accentColor: Colors.blueAccent,
                 child: Column(
                   crossAxisAlignment: CrossAxisAlignment.start,
                   children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ..._liveMemberships.map((m) {
                             final playlist = MockRepository.playlists.firstWhere((p) => p.id == m.playlistId, orElse: () => Playlist(id: '?', title: 'Unknown', accountId: '', createdAt: DateTime.now(), updatedAt: DateTime.now()));
                             return Chip(
                               label: Text(playlist.title, style: const TextStyle(fontSize: 12)),
                               backgroundColor: Colors.blueAccent.withOpacity(0.1),
                               labelStyle: const TextStyle(color: Colors.blueAccent),
                               deleteIcon: const Icon(Icons.close, size: 14, color: Colors.blueAccent),
                               onDeleted: () => _togglePlaylistMembership(m.playlistId, false),
                               side: BorderSide.none,
                             );
                          }),
                          ActionChip(
                            label: const Text("Add to Series", style: TextStyle(fontSize: 12)),
                            avatar: const Icon(Icons.add, size: 14),
                            onPressed: () {
                               showDialog(
                                 context: context,
                                 builder: (ctx) => AlertDialog(
                                   title: const Text("Add to Series"),
                                   content: SizedBox(
                                     width: double.maxFinite,
                                     child: ListView(
                                       shrinkWrap: true,
                                       children: MockRepository.playlists.map((p) {
                                          final isMember = _liveMemberships.any((m) => m.playlistId == p.id);
                                          return CheckboxListTile(
                                            title: Text(p.title),
                                            value: isMember,
                                            onChanged: (val) {
                                              _togglePlaylistMembership(p.id, val == true);
                                              // Close dialog or keep open? Keep open for multi-select.
                                              // But we need to update THIS dialog state (isMember).
                                              // Simply pop and let user re-open is annoying.
                                              // We'll rely on the background update and parent rebuild?
                                              // No, this dialog needs its own state or reconstruction.
                                              // For MVP, just toggle and close.
                                              Navigator.pop(ctx); 
                                            },
                                          );
                                       }).toList(),
                                     ),
                                   ),
                                   actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Done"))]
                                 ),
                               );
                            },
                          ),
                        ],
                      ),
                   ],
                 ),
               );
            }

            if (!_scriptPromptLoaded) {
               PersistenceService.loadScriptPrompt().then((val) {
                  if (val != null && val.isNotEmpty) {
                    _scriptPromptController.text = val;
                  } else {
                    _scriptPromptController.text = MockRepository.aiPrompts['script_prompt'] ?? "Write a script for [Title]...";
                  }
                  _scriptPromptLoaded = true;
               });
            }

            Future<void> _loadBulkPrompt(String platformName) async {
               if (_bulkPromptController != null) return;
               
               // First check if there is a specific saved prompt for this *content item* (local override)
               // If not, use the System Prompt from Settings
               // If that's empty, use hardcoded default.
               
               // We actually want the System Prompt to be the default base.
               // Try Platform-Specific first, then Generic
               String systemPrompt = MockRepository.aiPrompts['${platformName}_metadata'] ?? MockRepository.aiPrompts['metadata_prompt'] ?? "Generate metadata for [Platform].";
               
               // If we have a per-item override (which we haven't fully implemented persistence for yet beyond 'metadataPrompt'), 
               // we could load it here. But for now, let's load the System Prompt.
               _bulkPromptController = TextEditingController(text: systemPrompt);
            }

            Future<void> _generateBulkAI(String platformName, {String? promptTemplate}) async {
               // API keys are now hardcoded in GeminiService - no need to check here

               // 2. Resolve Logic Controllers (based on currently selected tab)
               final currentType = PlatformType.values[_selectedPlatformIndex];
               final logic = strategies[currentType]!;

               await _loadBulkPrompt(platformName);
               
               setStateDialog(() => _aiLoading["ALL"] = true);

               try {
                 // Save the prompt first if it was edited via the old bulk controller
                 if (promptTemplate == null && _bulkPromptController != null) {
                    await PersistenceService.saveBulkPrompt(_bulkPromptController!.text);
                 }

                 // Apply Context Injection to Bulk Prompt
                 String processedPrompt = _injectPromptContext(
                    promptTemplate ?? _bulkPromptController?.text ?? "", 
                    platformName
                 );

                 final result = await GeminiService.generateBulkMetadata(
                   script: item.script ?? "", 
                   contentType: item.type.name, 
                   platformName: platformName,
                   promptTemplate: processedPrompt,
                 );


                 // Update UI
                 if (result.containsKey("title")) logic['title']!.text = result["title"]!;
                 if (result.containsKey("caption")) logic['caption']!.text = result["caption"]!;
                 if (result.containsKey("tags")) {
                     logic['tags']!.text = result["tags"]!;
                 }
                 if (result.containsKey("pinned")) logic['pinned']!.text = result["pinned"]!;

                 // SAVE PROMPT TO METADATA
                 final meta = item.getMetadata(currentType);
                 meta.metadataPrompt = promptTemplate ?? _bulkPromptController?.text ?? "";
                 // Note: Actual persistence happens when user clicks "Save Changes" or we trigger updateItem below

                 
                 if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      GradientSnackbar.create("All Metadata Generated!", icon: LucideIcons.sparkles),
                    );
                 }
               } catch (e) {
                 if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
                 }
               } finally {
                 if (mounted) setStateDialog(() => _aiLoading["ALL"] = false);
               }
            }

            Future<void> _performAutoGeneration() async {
              setStateDialog(() => _aiLoading["ALL"] = true);
              
              try {
                // 1. GENERATE IDEAS & SCRIPT (If empty)
                if (_scriptController.text.trim().isEmpty) {
                   debugPrint("Auto-Gen: Generating Script...");
                   
                   // Fetch Saved Prompt
                   final savedScriptPrompt = MockRepository.aiPrompts['script_prompt'] ?? "Generate a rich script for this content.";
                   
                   try {
                      final result = await GeminiService.generateScript(
                        title: _titleController.text,
                        notes: _notesController.text,
                        promptTemplate: savedScriptPrompt,
                      );
                      _scriptController.text = result['script'] ?? "";
                      _scriptTypeController.text = result['type'] ?? "AI Generated";
                      
                      // Update item for context in next steps
                      item.script = _scriptController.text;
                   } catch (e) {
                      debugPrint("Auto-Gen: Script generation failed: $e");
                      throw Exception("Script generation failed: $e");
                   }
                }

                // 2. GENERATE METADATA FOR ALL PLATFORMS (Sequential)
                for (var platformType in strategies.keys) {
                   // Map Enum to Display Name for Prompt Lookup (e.g. 'YouTube', 'Instagram')
                   String pName;
                   switch (platformType) {
                     case PlatformType.youtube: pName = 'YouTube'; break;
                     case PlatformType.instagram: pName = 'Instagram'; break;
                     case PlatformType.linkedin: pName = 'LinkedIn'; break;
                     case PlatformType.x: pName = 'X'; break;
                     default: pName = platformType.name;
                   }

                   debugPrint("Auto-Gen: Generating Metadata for $pName...");
                   
                   // Set loading for specific fields so UI updates if user is watching
                   setStateDialog(() {
                       _aiLoading['title_$pName'] = true; // Hypothetical key, but safe to set
                   });
                   
                   final logic = strategies[platformType]!;
                   
                   // REMOVED SKIP LOGIC: User clicked "Save & Write", assume they want to generate/update.
                   // If they want to protect existing data, they shouldn't click this or we need a specific "Overwrite" toggle.
                   // Current requirement: "Auto-Generating Content Metadata".
                   
                   try {
                     // Fetch Saved Prompt for this Platform
                     // Key format from _getPromptKey: "${platform}_${type}" -> "YouTube_metadata"
                     final promptKey = "${pName}_metadata";
                     final savedToPrompt = MockRepository.aiPrompts[promptKey]; // Nullable

                     final result = await GeminiService.generateBulkMetadata(
                       script: item.script ?? _scriptController.text,
                       contentType: item.type.name,
                       platformName: pName,
                       promptTemplate: savedToPrompt, // Pass custom prompt if exists
                     );

                     // Populate Fields
                     if (result.containsKey("title")) logic['title']!.text = result["title"]!;
                     if (result.containsKey("caption")) logic['caption']!.text = result["caption"]!;
                     if (result.containsKey("tags")) logic['tags']!.text = result["tags"]!;
                     if (result.containsKey("pinned")) logic['pinned']!.text = result["pinned"]!;
                     
                   } catch (e) {
                      debugPrint("Auto-Gen: Metadata failed for $pName: $e");
                      // Halt on failure to prevent partial state confusion
                      throw Exception("Metadata generation failed for $pName: $e");
                   } finally {
                     // Clear individual loading
                      if (mounted) setStateDialog(() => _aiLoading['title_$pName'] = false);
                   }
                }
                
                // 3. SUCCESS & SAVE
                if (mounted) {
                   ScaffoldMessenger.of(context).showSnackBar(
                      GradientSnackbar.create("Auto-Generation Complete! ✍️", icon: LucideIcons.checkCircle),
                   );
                }
                
                // Persist to item model
                item.script = _scriptController.text;
                strategies.forEach((type, controllers) {
                   final meta = item.getMetadata(type);
                   meta.title = controllers['title']!.text;
                   meta.caption = controllers['caption']!.text;
                   meta.tags = controllers['tags']!.text;
                   meta.pinnedComment = controllers['pinned']!.text;
                   // Thumbnail preserved
                });
                
                await MockRepository.updateContent(item.copyWith(playlistMembership: _liveMemberships));
                debugPrint("Auto-Gen: Data persisted.");

              } catch (e) {
                if (mounted) {
                   ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Auto-Gen Halted: $e")));
                }
              } finally {
                if (mounted) setStateDialog(() => _aiLoading["ALL"] = false);
              }
            }

            // 2. METADATA Section


            // 1. IDEA & SCRIPT Section
            Widget buildIdeaSection() {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Fullscreen script button
                  Align(
                    alignment: Alignment.centerRight,
                    child: IconButton(
                      icon: const Icon(Icons.fullscreen, color: Colors.tealAccent, size: 20),
                      tooltip: "Full Screen Script",
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      onPressed: () {
                         _openFocusMode(context, "Script Editor",
                           Padding(
                             padding: const EdgeInsets.all(16.0),
                             child: TextField(
                               controller: _scriptController,
                               maxLines: null,
                               expands: true,
                               style: const TextStyle(fontSize: 18),
                               decoration: const InputDecoration(
                                 hintText: "Write your masterpiece...",
                                 border: InputBorder.none,
                               ),
                             ),
                           )
                         );
                      },
                    ),
                  ),
                  
                  // SCRIPT TYPE FIELD
                  // SCRIPT TYPE FIELD
                  ConsistentField(
                    label: "Script Type",
                    controller: _scriptTypeController,
                    style: const TextStyle(fontSize: 13, color: EditorColors.primaryText),
                    hintText: "e.g. Talking Head, Story, Tutorial",
                  ),
                  const SizedBox(height: 16),

                  // --- PROMPT REFINEMENT ---
                  // --- PROMPT REFINEMENT ---
                  ConsistentField(
                    label: "AI Prompt (Notes / Brainstorming)",
                    controller: _scriptPromptController,
                    maxLines: 3, 
                    minLines: 2,
                    style: const TextStyle(fontFamily: 'Courier', fontSize: 13, color: Colors.white70),
                    hintText: "Drafting concepts for new series...",
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.help_outline, size: 16, color: EditorColors.interactiveAccent),
                      tooltip: "Prompt Variables",
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text("Prompt Variables"),
                            content: const Text(
                              "Use these placeholders to inject data:\n\n"
                              "• [Title] - Content Title\n"
                              "• [Notes] - Your Notes/Ideas\n"
                              "• [Platform] - Current Platform\n"
                              "• [Channel Name] - Your Account Name\n"
                              "• [Profile Context] - Brand Voice/Bio\n\n"
                              "Example:\n'Write a script for [Channel Name] on [Platform]...'"
                            ),
                            actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Got it"))],
                          ),
                        );
                      },
                    ),
                  ),
                  
                  // Prompt Actions Row
                  const SizedBox(height: 8),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                       isWide 
                         ? TextButton.icon(
                              icon: const Icon(Icons.save, size: 14, color: Colors.white38),
                              label: const Text("Save Template", style: TextStyle(color: Colors.white38, fontSize: 11)),
                              style: TextButton.styleFrom(
                                 minimumSize: Size.zero, 
                                 padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                 tapTargetSize: MaterialTapTargetSize.shrinkWrap
                              ),
                              onPressed: () async {
                                 await PersistenceService.saveScriptPrompt(_scriptPromptController.text);
                                 if (context.mounted) {
                                   ScaffoldMessenger.of(context).showSnackBar(GradientSnackbar.create("Prompt Template Saved!", icon: LucideIcons.save));
                                 }
                              },
                           )
                         : IconButton(
                              icon: const Icon(Icons.save, size: 16, color: Colors.white38),
                              tooltip: "Save Template",
                              constraints: const BoxConstraints(), 
                              padding: const EdgeInsets.all(4),
                              onPressed: () async {
                                 await PersistenceService.saveScriptPrompt(_scriptPromptController.text);
                                 if (context.mounted) {
                                   ScaffoldMessenger.of(context).showSnackBar(GradientSnackbar.create("Prompt Template Saved!", icon: LucideIcons.save));
                                 }
                              },
                           ),

                        ElevatedButton.icon(
                          icon: const Icon(Icons.bolt, size: 16, color: Colors.white),
                          label: const Text("Generate Script", style: TextStyle(fontWeight: FontWeight.bold)),
                          style: ElevatedButton.styleFrom(
                             backgroundColor: Colors.teal, 
                             foregroundColor: Colors.white,
                             shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                             padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                             elevation: 0,
                          ),
                          onPressed: () async {
                             final promptTemplate = _scriptPromptController.text;
                             await PersistenceService.saveScriptPrompt(promptTemplate);
                          
                             ScaffoldMessenger.of(context).showSnackBar(GradientSnackbar.create("Analyzing & Writing...", icon: LucideIcons.bot));
                             try {
                               final meta = item.getMetadata(widget.platform?.type ?? PlatformType.youtube); 
                               final result = await GeminiService.generateScript(
                                 title: item.title,
                                 notes: _notesController.text, 
                                 platform: widget.platform?.displayName,
                                 channelName: widget.account?.name ?? "My Channel", 
                                 profileContext: widget.account?.description ?? "", 
                                 promptTemplate: promptTemplate,
                               );
                               
                               final script = result['script'] ?? "";
                               final type = result['type'] ?? "AI Generated";
                               
                               setStateDialog(() {
                                 _scriptController.text = script;
                                 _scriptTypeController.text = type; 
                               });
                               
                               if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(GradientSnackbar.create("Generated '$type' Script!", icon: LucideIcons.penTool));
                               }
                             } catch (e) {
                               if (mounted) {
                                 ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red));
                               }
                             }
                          },
                        ),
                    ],
                  ),

                  const SizedBox(height: 24),
                  
                  // --- SCRIPT INPUT ---
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                       const Text("Script / Caption", style: TextStyle(fontSize: 12, color: Colors.white54, fontWeight: FontWeight.w500)),
                       // Copy Button (Small)
                       InkWell(
                         onTap: () {
                           Clipboard.setData(ClipboardData(text: _scriptController.text));
                           ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Script copied! 📋'), duration: Duration(seconds: 1)));
                         },
                         borderRadius: BorderRadius.circular(4),
                         child: Padding(
                           padding: const EdgeInsets.all(4.0),
                           child: Row(children: [const Icon(Icons.copy, size: 12, color: Colors.white38), const SizedBox(width: 4), const Text("Copy", style: TextStyle(fontSize: 10, color: Colors.white38))]),
                         ),
                       ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ConsistentField(
                    label: "Script Content",
                    controller: _scriptController,
                    minLines: 8,
                    maxLines: 12,
                    style: const TextStyle(fontSize: 15, height: 1.6, color: EditorColors.primaryText),
                    hintText: "Write your script here...",
                  ),
                ],
              );
            }

            // 2. SCRIPTED Section
            Widget buildScriptedSection() {
               final completedCount = localChecklist.values.where((v) => v == true).length;
               final totalCount = checklistKeys.length;
               return Column(
                 crossAxisAlignment: CrossAxisAlignment.start,
                 children: [
                   // Progress header
                   Padding(
                     padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          '$completedCount / $totalCount completed',
                          style: TextStyle(
                            fontSize: 12,
                            color: completedCount == totalCount 
                                ? Colors.greenAccent 
                                : Colors.white54,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: totalCount > 0 ? completedCount / totalCount : 0,
                            backgroundColor: Colors.white.withOpacity(0.1),
                            valueColor: AlwaysStoppedAnimation(
                              completedCount == totalCount 
                                  ? Colors.greenAccent 
                                  : Colors.tealAccent.withOpacity(0.7),
                            ),
                            minHeight: 4,
                          ),
                        ),
                      ],
                    ),
                   ),
                   // Chips
                   Wrap(
                     spacing: 8.0,
                     runSpacing: 8.0,
                     children: checklistKeys.map((key) {
                        final isSelected = localChecklist[key] == true;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.easeOutCubic,
                          transform: Matrix4.identity()..scale(isSelected ? 1.02 : 1.0),
                          child: FilterChip(
                           label: ConstrainedBox(
                             constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.45),
                             child: Row(
                               mainAxisSize: MainAxisSize.min,
                               children: [
                                 if (isSelected)
                                   const Padding(
                                     padding: EdgeInsets.only(right: 4),
                                     child: Icon(Icons.check, size: 14, color: Colors.greenAccent),
                                   ),
                                 Flexible(
                                   child: Text(
                                     key,
                                     softWrap: true,
                                     maxLines: 2,
                                     overflow: TextOverflow.ellipsis,
                                   ),
                                 ),
                               ],
                             ),
                           ),
                           selected: isSelected,
                           onSelected: (val) {
                             HapticFeedback.lightImpact();
                             setStateDialog(() => localChecklist[key] = val);
                           },
                           backgroundColor: Colors.white.withOpacity(0.05),
                           selectedColor: Colors.greenAccent.withOpacity(0.15),
                           checkmarkColor: Colors.greenAccent,
                             labelStyle: TextStyle(
                             color: isSelected ? Colors.greenAccent : Colors.white70,
                             fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                             fontSize: 12,
                           ),
                           elevation: isSelected ? 4 : 0,
                           pressElevation: 2,
                           shape: RoundedRectangleBorder(
                             borderRadius: BorderRadius.circular(8),
                             side: BorderSide(
                               color: isSelected ? Colors.greenAccent.withOpacity(0.5) : Colors.white24,
                               width: isSelected ? 1.5 : 1,
                             ),
                           ),
                         ),
                        );
                     }).toList(),
                   ),
                 ],
               );
            }

            // 3. SHOT Section
            Widget buildShotSection() {
               final completedCount = localEditingChecklist.values.where((v) => v == true).length;
               final totalCount = editingKeys.length;
               return Column(
                 crossAxisAlignment: CrossAxisAlignment.start,
                 children: [
                   // Progress header
                   Padding(
                     padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          '$completedCount / $totalCount completed',
                          style: TextStyle(
                            fontSize: 12,
                            color: completedCount == totalCount 
                                ? Colors.greenAccent 
                                : Colors.white54,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: totalCount > 0 ? completedCount / totalCount : 0,
                            backgroundColor: Colors.white.withOpacity(0.1),
                            valueColor: AlwaysStoppedAnimation(
                              completedCount == totalCount 
                                  ? Colors.greenAccent 
                                  : Colors.tealAccent.withOpacity(0.7),
                            ),
                            minHeight: 4,
                          ),
                        ),
                      ],
                    ),
                   ),
                   // Chips
                   Wrap(
                     spacing: 8.0,
                     runSpacing: 8.0,
                     children: editingKeys.map((key) {
                        final isSelected = localEditingChecklist[key] == true;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.easeOutCubic,
                          transform: Matrix4.identity()..scale(isSelected ? 1.02 : 1.0),
                          child: FilterChip(
                           label: ConstrainedBox(
                             constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.45),
                             child: Row(
                               mainAxisSize: MainAxisSize.min,
                               children: [
                                 if (isSelected)
                                   const Padding(
                                     padding: EdgeInsets.only(right: 4),
                                     child: Icon(Icons.check, size: 14, color: Colors.greenAccent),
                                   ),
                                 Flexible(
                                   child: Text(
                                     key,
                                     softWrap: true,
                                     maxLines: 2,
                                     overflow: TextOverflow.ellipsis,
                                   ),
                                 ),
                               ],
                             ),
                           ),
                           selected: isSelected,
                           onSelected: (val) {
                             HapticFeedback.lightImpact();
                             setStateDialog(() => localEditingChecklist[key] = val);
                           },
                           backgroundColor: Colors.white.withOpacity(0.05),
                           selectedColor: Colors.greenAccent.withOpacity(0.15),
                           checkmarkColor: Colors.greenAccent,
                             labelStyle: TextStyle(
                             color: isSelected ? Colors.greenAccent : Colors.white70,
                             fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                             fontSize: 12,
                           ),
                           elevation: isSelected ? 4 : 0,
                           pressElevation: 2,
                           shape: RoundedRectangleBorder(
                             borderRadius: BorderRadius.circular(8),
                             side: BorderSide(
                               color: isSelected ? Colors.greenAccent.withOpacity(0.5) : Colors.white24,
                               width: isSelected ? 1.5 : 1,
                             ),
                           ),
                         ),
                        );
                     }).toList(),
                   ),
                 ],
               );
            }

            // 4. EDITING Section
            Widget buildEditingSection() {
               return Wrap(
                 alignment: WrapAlignment.spaceBetween,
                 crossAxisAlignment: WrapCrossAlignment.center,
                 children: [
                    const Text("Is editing complete and ready for metadata?", style: TextStyle(color: Colors.white70)),
                    FilterChip(
                      label: const Text("Editing Complete"),
                      selected: _isEditingComplete,
                      onSelected: (val) => setStateDialog(() => _isEditingComplete = val),
                      selectedColor: Colors.green.withOpacity(0.2),
                      checkmarkColor: Colors.green,
                      labelStyle: TextStyle(color: _isEditingComplete ? Colors.green : Colors.grey),
                      shape: StadiumBorder(side: BorderSide(color: _isEditingComplete ? Colors.green : Colors.grey)),
                    ),
                 ],
               );
            }

            // 6. LIVE Section
            Widget buildLiveSection() {
               return Column(
                 crossAxisAlignment: CrossAxisAlignment.stretch,
                 children: [
                   Wrap(
                     spacing: 8.0,
                     runSpacing: 8.0,
                     children: liveKeys.map((key) {
                        final isSelected = localLiveChecklist[key] == true;
                        return FilterChip(
                         label: ConstrainedBox(
                           constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.45),
                           child: Text(
                             key,
                             softWrap: true,
                             maxLines: 3,
                             overflow: TextOverflow.ellipsis,
                             textAlign: TextAlign.center,
                           ),
                         ),
                         selected: isSelected,
                         onSelected: (val) => setStateDialog(() => localLiveChecklist[key] = val),
                         selectedColor: Colors.green.withOpacity(0.2),
                         checkmarkColor: Colors.green,
                           labelStyle: TextStyle(
                           color: isSelected ? Colors.green : Colors.grey,
                           fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                           fontSize: 12,
                         ),
                         shape: StadiumBorder(side: BorderSide(color: isSelected ? Colors.green : Colors.grey)),
                       );
                     }).toList(),
                   ),
                   if (localLiveChecklist.values.any((v) => v == true)) ...[
                     const SizedBox(height: 16),
                     const Text("Remarks", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                     const SizedBox(height: 8),
                     ...liveKeys.where((k) => localLiveChecklist[k] == true).map((key) {
                       return Padding(
                         padding: const EdgeInsets.only(bottom: 8.0),
                         child: ConsistentField(
                           label: key,
                           initialValue: localLiveRemarks[key],
                           style: const TextStyle(fontSize: 13, color: EditorColors.primaryText),
                           prefixIcon: const Icon(Icons.comment, size: 16, color: Colors.green),
                           onChanged: (val) => localLiveRemarks[key] = val,
                         ),
                       );
                     }),
                   ]
                 ],
               );
            }

            // 5. EDITED Section (Metadata)
            Widget buildEditedSection() {
               final currentType = PlatformType.values[_selectedPlatformIndex];
               final logic = strategies[currentType]!;
               
               // Platform-specific styling
               String platformName = '';
               Color color = Colors.white;
               switch(currentType) {
                 case PlatformType.youtube: platformName='YouTube'; color=Colors.red; break;
                 case PlatformType.instagram: platformName='Instagram'; color=Colors.pink; break;
                 case PlatformType.x: platformName='X'; color=Colors.white; break;
                 case PlatformType.linkedin: platformName='LinkedIn'; color=Colors.blue; break;
               }

               return Column(
                 crossAxisAlignment: CrossAxisAlignment.stretch,
                 children: [
                      // Header with Platform Icon
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Icon(LucideIcons.share2, size: 16, color: color),
                          const SizedBox(width: 8),
                          Text("$platformName Metadata", style: TextStyle(color: color, fontWeight: FontWeight.bold)),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(Icons.fullscreen, size: 18),
                            tooltip: "Focus Mode: Metadata",
                            color: Colors.white54,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: () {
                               // We need to rebuild the fields inside the dialog. 
                               // Since logic is available in buildEditedSection scope, we can wrap it.
                               // However, controllers are bound to `logic` map which is accessible.
                               _openFocusMode(context, "$platformName Metadata", 
                                 SingleChildScrollView(
                                   padding: const EdgeInsets.all(24),
                                   child: Column(
                                     crossAxisAlignment: CrossAxisAlignment.start,
                                     children: [
                                       if (_aiLoading["ALL"] == true)
                                          const Center(child: CircularProgressIndicator())
                                       else
                                          Align(
                                            alignment: Alignment.centerRight,
                                            child: TextButton.icon(
                                              icon: const Icon(Icons.auto_awesome, size: 14, color: Colors.purpleAccent),
                                              label: const Text("Auto-Generate All", style: TextStyle(color: Colors.purpleAccent)),
                                              onPressed: () => _generateBulkAI(platformName),
                                            ),
                                          ),
                                       const SizedBox(height: 24),
                                       // Cloned UI for Focus Mode (Simplified)
                                       TextFormField(
                                          controller: logic['title'],
                                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                          decoration: InputDecoration(
                                            labelText: "Video Title / Headline", 
                                            prefixIcon: Icon(Icons.title, color: color),
                                            border: const OutlineInputBorder(),
                                          ),
                                          maxLines: 2,
                                       ),
                                       const SizedBox(height: 16),
                                       TextFormField(
                                          controller: logic['caption'],
                                          minLines: 8,
                                          maxLines: null,
                                          decoration: InputDecoration(
                                            labelText: "Caption / Description",
                                            alignLabelWithHint: true,
                                            prefixIcon: Icon(Icons.description, color: color),
                                            border: const OutlineInputBorder(),
                                          ),
                                       ),
                                       const SizedBox(height: 16),
                                       TextFormField(
                                          controller: logic['tags'],
                                          decoration: InputDecoration(
                                            labelText: "Tags / Hashtags",
                                            prefixIcon: Icon(Icons.tag, color: color),
                                            border: const OutlineInputBorder(),
                                            helperText: "Comma separated",
                                          ),
                                       ),
                                     ],
                                   ),
                                 )
                               );
                            },
                          ),

                          // Date Picker
                          TextButton.icon(
                            icon: const Icon(Icons.calendar_today, size: 14, color: Colors.white70),
                            label: Text(
                              scheduleDates[currentType] == null 
                                ? "Schedule Date" 
                                : DateFormat('MMM dd, yyyy').format(scheduleDates[currentType]!),
                              style: const TextStyle(color: Colors.white70, fontSize: 13),
                            ),
                            style: TextButton.styleFrom(
                              backgroundColor: Colors.white.withOpacity(0.05),
                              minimumSize: const Size(0, 32),
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                            ),
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: scheduleDates[currentType] ?? DateTime.now(),
                                firstDate: DateTime.now(),
                                lastDate: DateTime.now().add(const Duration(days: 365)),
                              );
                              if (picked != null) {
                                setStateDialog(() => scheduleDates[currentType] = picked);
                              }
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      
                      // Auto-Fill Button (if not loading)
                      if (_aiLoading["ALL"] == true)
                         const Center(child: Padding(padding: EdgeInsets.all(8.0), child: CircularProgressIndicator()))
                      else
                         Align(
                           alignment: Alignment.centerRight,
                           child: TextButton.icon(
                             icon: const Icon(Icons.auto_awesome, size: 14, color: Colors.purpleAccent),
                             label: const Text("Auto-Generate All", style: TextStyle(color: Colors.purpleAccent)),
                             onPressed: () => _generateBulkAI(platformName),
                           ),
                         ),
                         
                      const SizedBox(height: 12),
                      
                      // PROMPT ACTIONS FOR CURRENT PLATFORM
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '✨ Prompts',
                              style: TextStyle(fontSize: 11, color: color.withOpacity(0.7), fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                _buildPromptButton(
                                  context, 
                                  platformName, 
                                  'metadata', 
                                  'Metadata', 
                                  color, 
                                  _scriptController,
                                  onGenerate: (type) => _generateBulkAI(platformName),
                                ),
                                _buildPromptButton(context, platformName, 'longform', 'Long Form', color, _scriptController),
                                // Dual Thumbnail Selector
                                Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text('Thumbnail', style: TextStyle(fontSize: 10, color: color.withOpacity(0.7))),
                                    const SizedBox(height: 4),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        // Generator with Selection Logic
                                        InkWell(
                                          onTap: () {
                                            if (!context.mounted) return;
                                            showDialog(
                                              context: context,
                                              builder: (ctx) => SimpleDialog(
                                                title: const Text('Select Format'),
                                                children: [
                                                  SimpleDialogOption(
                                                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                                    onPressed: () {
                                                      Navigator.pop(ctx);
                                                      _generateAIField(logic['thumbnail']!, platformName, 'Thumbnail', 'thumbnail_prompt_shorts', setStateDialog, strategies);
                                                    },
                                                    child: const Row(children: [Icon(Icons.crop_portrait), SizedBox(width: 8), Text("Shorts (9:16)")]),
                                                  ),
                                                  SimpleDialogOption(
                                                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                                    onPressed: () {
                                                      Navigator.pop(ctx);
                                                      _generateAIField(logic['thumbnail']!, platformName, 'Thumbnail', 'thumbnail_prompt_long', setStateDialog, strategies);
                                                    },
                                                    child: const Row(children: [Icon(Icons.crop_landscape), SizedBox(width: 8), Text("Long Form (16:9)")]),
                                                  ),
                                                ],
                                              ),
                                            );
                                          },
                                          borderRadius: BorderRadius.circular(4),
                                          child: Container(
                                            padding: const EdgeInsets.all(5),
                                            decoration: BoxDecoration(
                                              color: Colors.purpleAccent.withOpacity(0.1),
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: const Icon(Icons.auto_awesome, size: 12, color: Colors.purpleAccent),
                                          ),
                                        ),
                                        const SizedBox(width: 3),
                                        // Edit Button - Shows selector for WHICH prompt to edit
                                        InkWell(
                                          onTap: () {
                                            if (!context.mounted) return;
                                            final iconPath = 'assets/icons/${platformName.toLowerCase()}.svg';
                                            showDialog(
                                              context: context,
                                              builder: (ctx) => SimpleDialog(
                                                title: const Text('Edit Prompt For...'),
                                                children: [
                                                  SimpleDialogOption(
                                                    onPressed: () {
                                                      Navigator.pop(ctx);
                                                      _showPromptEditDialogNew(context, platformName, 'thumbnail_shorts', iconPath, color, MockRepository.aiPrompts['${platformName}_thumbnail_shorts'] ?? '');
                                                    },
                                                    child: const Text("Shorts (9:16)"),
                                                  ),
                                                  SimpleDialogOption(
                                                    onPressed: () {
                                                      Navigator.pop(ctx);
                                                      _showPromptEditDialogNew(context, platformName, 'thumbnail_long', iconPath, color, MockRepository.aiPrompts['${platformName}_thumbnail_long'] ?? '');
                                                    },
                                                    child: const Text("Long Form (16:9)"),
                                                  ),
                                                ],
                                              ),
                                            );
                                          },
                                          borderRadius: BorderRadius.circular(4),
                                          child: Container(
                                            padding: const EdgeInsets.all(5),
                                            decoration: BoxDecoration(
                                              color: Colors.white.withOpacity(0.05),
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: const Icon(Icons.edit, size: 12, color: Colors.white70),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                         
                      const SizedBox(height: 16),

                      // Fields for current platform
                  // Fields for current platform
                  ConsistentField(
                    label: "Video Title / Headline",
                    controller: logic['title']!,
                    prefixIcon: Icon(Icons.title, size: 16, color: color),
                    suffixIcon: _aiLoading['Title'] == true 
                        ? Transform.scale(scale: 0.5, child: const CircularProgressIndicator()) 
                        : IconButton(
                            icon: Icon(Icons.auto_awesome, size: 16, color: color.withOpacity(0.5)), 
                            tooltip: 'Generate Title',
                            onPressed: () => _generateAIField(logic['title']!, platformName, 'Title', 'title_prompt', setStateDialog, strategies),
                          ),
                  ),
                  const SizedBox(height: 12),
                  ConsistentField(
                    label: "Caption / Description",
                    controller: logic['caption']!,
                    prefixIcon: Icon(Icons.description, size: 16, color: color),
                    minLines: 4,
                    maxLines: 8,
                    suffixIcon: _aiLoading['Caption'] == true 
                        ? Transform.scale(scale: 0.5, child: const CircularProgressIndicator()) 
                        : IconButton(
                            icon: Icon(Icons.auto_awesome, size: 16, color: color.withOpacity(0.5)), 
                            tooltip: 'Generate Caption',
                            onPressed: () => _generateAIField(logic['caption']!, platformName, 'Caption', 'caption_prompt', setStateDialog, strategies),
                          ),
                  ),
                  const SizedBox(height: 12),
                  ConsistentField(
                    label: "Hashtags (comma separated)",
                    controller: logic['tags']!,
                    prefixIcon: Icon(Icons.tag, size: 16, color: color),
                    minLines: 1,
                    maxLines: 3,
                    suffixIcon: _aiLoading['Tags'] == true 
                        ? Transform.scale(scale: 0.5, child: const CircularProgressIndicator()) 
                        : IconButton(
                            icon: Icon(Icons.auto_awesome, size: 16, color: color.withOpacity(0.5)), 
                            tooltip: 'Generate Hashtags',
                            onPressed: () => _generateAIField(logic['tags']!, platformName, 'Tags', 'tags_prompt', setStateDialog, strategies),
                          ),
                  ),
                  const SizedBox(height: 12),
                  ConsistentField(
                    label: "Pinned Comment / First Tweet",
                    controller: logic['pinned']!,
                    prefixIcon: Icon(Icons.comment, size: 16, color: color),
                    minLines: 2,
                    maxLines: 5,
                    suffixIcon: _aiLoading['Pinned'] == true 
                        ? Transform.scale(scale: 0.5, child: const CircularProgressIndicator()) 
                        : IconButton(
                            icon: Icon(Icons.auto_awesome, size: 16, color: color.withOpacity(0.5)), 
                            tooltip: 'Generate Pinned Comment',
                            onPressed: () => _generateAIField(logic['pinned']!, platformName, 'Pinned', 'pinned_prompt', setStateDialog, strategies),
                          ),
                  ),
                      const SizedBox(height: 12),
                       ValueListenableBuilder<TextEditingValue>(
                        valueListenable: logic['thumbnail']!,
                        builder: (context, value, _) {
                          final text = value.text.trim();
                          final isDataUrl = text.startsWith('data:image');
                          final isHttpUrl = text.startsWith('http');
                          
                          if (isDataUrl || isHttpUrl) {
                             Uint8List? bytes;
                             if (isDataUrl) {
                                final base64String = text.contains(',') ? text.split(',').last : text;
                                try {
                                  bytes = base64Decode(base64String);
                                } catch (e) {
                                  bytes = null;
                                }
                             }
                             // For HTTP URLs, bytes detects null, we use Image.network below
                             // Construct the appropriate image widget
                             Widget? imageWidget;
                             if (isHttpUrl) {
                               imageWidget = Image.network(
                                 text,
                                 height: 200,
                                 width: double.infinity,
                                 fit: BoxFit.cover,
                                 errorBuilder: (c, e, s) => Container(
                                   height: 200, 
                                   color: Colors.grey[900], 
                                   child: const Center(child: Icon(Icons.broken_image, color: Colors.white54)),
                                 ),
                               );
                             } else if (bytes != null) {
                               imageWidget = Image.memory(
                                 bytes,
                                 height: 200,
                                 width: double.infinity,
                                 fit: BoxFit.cover,
                               );
                             }

                             if (imageWidget != null) {
                               return Column(
                                 children: [
                                   Stack(
                                     children: [
                                       ClipRRect(
                                          borderRadius: BorderRadius.circular(12),
                                          child: imageWidget,
                                       ),
                                       // Top-right action buttons
                                       Positioned(
                                         top: 8,
                                         right: 8,
                                         child: Row(
                                           mainAxisSize: MainAxisSize.min,
                                           children: [
                                             // Download button
                                             Container(
                                               decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                                               child: IconButton(
                                                 icon: const Icon(Icons.download, color: Colors.white, size: 20),
                                                 tooltip: "Download Image",
                                                 onPressed: () => _downloadImage(value.text, item.title),
                                               ),
                                             ),
                                             const SizedBox(width: 4),
                                             // Clear button
                                             Container(
                                               decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                                               child: IconButton(
                                                 icon: const Icon(Icons.close, color: Colors.white, size: 20),
                                                 tooltip: "Clear Image",
                                                 onPressed: () => logic['thumbnail']!.clear(),
                                               ),
                                             ),
                                           ],
                                         ),
                                       ),
                                     ],
                                   ),
                                   const SizedBox(height: 4),
                                   Row(
                                     mainAxisAlignment: MainAxisAlignment.center,
                                     children: [
                                       const Icon(Icons.check_circle, size: 12, color: Colors.greenAccent),
                                       const SizedBox(width: 4),
                                       const Text("AI Image Generated", style: TextStyle(color: Colors.greenAccent, fontSize: 12)),
                                     ],
                                   )
                                 ],
                               );
                             }
                          }
                          
                          return ConsistentField(
                            label: "Thumbnail URL / Path",
                            controller: logic['thumbnail'],
                            style: const TextStyle(fontSize: 13, color: EditorColors.primaryText),
                            prefixIcon: IconButton(
                                icon: Icon(Icons.image_search, size: 16, color: color),
                                tooltip: 'Manage Reference Photos',
                                onPressed: () => showDialog(context: context, builder: (c) => const ReferenceAssetsDialog()),
                              ),
                            suffixIcon: _aiLoading['Thumbnail'] == true 
                                  ? Transform.scale(scale: 0.5, child: const CircularProgressIndicator()) 
                                  : IconButton(
                                      icon: Icon(Icons.auto_awesome, size: 16, color: color.withOpacity(0.5)), 
                                      tooltip: 'Generate Thumbnail Ideas',
                                      onPressed: () => _generateAIField(logic['thumbnail']!, platformName, 'Thumbnail', 'thumbnail_prompt', setStateDialog, strategies),
                                    ),
                          );
                        }
                       ),
                      
                      const SizedBox(height: 24),
                      const Divider(color: Colors.white24),
                      const SizedBox(height: 8),
                      
                      // OTHER PLATFORMS SECTION
                      Text(
                        "📱 Other Platforms",
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      
                      // Build expansion tiles for other platforms
                      ...PlatformType.values.where((p) => p != currentType).map((platformType) {
                        final otherLogic = strategies[platformType]!;
                        String otherName = '';
                        Color otherColor = Colors.white;
                        IconData otherIcon = Icons.share;
                        
                        switch(platformType) {
                          case PlatformType.youtube: 
                            otherName = 'YouTube'; 
                            otherColor = Colors.red; 
                            otherIcon = LucideIcons.youtube;
                            break;
                          case PlatformType.instagram: 
                            otherName = 'Instagram'; 
                            otherColor = Colors.pink; 
                            otherIcon = LucideIcons.instagram;
                            break;
                          case PlatformType.x: 
                            otherName = 'X (Twitter)'; 
                            otherColor = Colors.white70; 
                            otherIcon = LucideIcons.twitter;
                            break;
                          case PlatformType.linkedin: 
                            otherName = 'LinkedIn'; 
                            otherColor = Colors.blue; 
                            otherIcon = LucideIcons.linkedin;
                            break;
                        }
                        
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.03),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: otherColor.withOpacity(0.2)),
                          ),
                          child: ExpansionTile(
                            tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                            childrenPadding: const EdgeInsets.all(12),
                            leading: Icon(otherIcon, size: 18, color: otherColor),
                            title: Text(otherName, style: TextStyle(color: otherColor, fontSize: 14)),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Auto-generate button
                                IconButton(
                                  icon: Icon(Icons.auto_awesome, size: 16, color: Colors.purpleAccent.withOpacity(0.7)),
                                  tooltip: 'Auto-Generate $otherName Metadata',
                                  onPressed: () => _generateBulkAI(otherName),
                                ),
                                const Icon(Icons.expand_more, size: 18),
                              ],
                            ),
                            children: [
                              // PROMPT ACTIONS ROW
                              Container(
                                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                                margin: const EdgeInsets.only(bottom: 12),
                                decoration: BoxDecoration(
                                  color: otherColor.withOpacity(0.05),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '✨ Prompts',
                                      style: TextStyle(fontSize: 11, color: otherColor.withOpacity(0.7), fontWeight: FontWeight.bold),
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                      children: [
                                        // Metadata Prompt Actions
                                        // Metadata prompt removed (Redundant)

                                        // Long Form Prompt Actions
                                        _buildPromptButton(context, otherName, 'longform', 'Long Form', otherColor, _scriptController),
                                        // Thumbnail Prompt Actions
                                        // Dual Thumbnail Selector (Cross-Platform)
                                        Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text('Thumbnail', style: TextStyle(fontSize: 10, color: otherColor.withOpacity(0.7))),
                                            const SizedBox(height: 4),
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                // Generator with Selection Logic
                                                InkWell(
                                                  onTap: () {
                                                    if (!context.mounted) return;
                                                    showDialog(
                                                      context: context,
                                                      builder: (ctx) => SimpleDialog(
                                                        title: const Text('Select Format'),
                                                        children: [
                                                          SimpleDialogOption(
                                                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                                            onPressed: () {
                                                              Navigator.pop(ctx);
                                                              _generateAIField(otherLogic['thumbnail']!, otherName, 'Thumbnail', 'thumbnail_prompt_shorts', setStateDialog, strategies);
                                                            },
                                                            child: const Row(children: [Icon(Icons.crop_portrait), SizedBox(width: 8), Text("Shorts (9:16)")]),
                                                          ),
                                                          SimpleDialogOption(
                                                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                                            onPressed: () {
                                                              Navigator.pop(ctx);
                                                              _generateAIField(otherLogic['thumbnail']!, otherName, 'Thumbnail', 'thumbnail_prompt_long', setStateDialog, strategies);
                                                            },
                                                            child: const Row(children: [Icon(Icons.crop_landscape), SizedBox(width: 8), Text("Long Form (16:9)")]),
                                                          ),
                                                        ],
                                                      ),
                                                    );
                                                  },
                                                  borderRadius: BorderRadius.circular(4),
                                                  child: Container(
                                                    padding: const EdgeInsets.all(5),
                                                    decoration: BoxDecoration(
                                                      color: Colors.purpleAccent.withOpacity(0.1),
                                                      borderRadius: BorderRadius.circular(4),
                                                    ),
                                                    child: const Icon(Icons.auto_awesome, size: 12, color: Colors.purpleAccent),
                                                  ),
                                                ),
                                                const SizedBox(width: 3),
                                                // Edit Button - Shows selector for WHICH prompt to edit
                                                InkWell(
                                                  onTap: () {
                                                    if (!context.mounted) return;
                                                    final iconPath = 'assets/icons/${otherName.toLowerCase()}.svg';
                                                    showDialog(
                                                      context: context,
                                                      builder: (ctx) => SimpleDialog(
                                                        title: const Text('Edit Prompt For...'),
                                                        children: [
                                                          SimpleDialogOption(
                                                            onPressed: () {
                                                              final freshPrompt = MockRepository.aiPrompts['${otherName}_thumbnail_shorts'] ?? '';
                                                              Navigator.pop(ctx);
                                                              _showPromptEditDialogNew(context, otherName, 'thumbnail_shorts', iconPath, otherColor, freshPrompt);
                                                            },
                                                            child: const Text("Shorts (9:16)"),
                                                          ),
                                                          SimpleDialogOption(
                                                            onPressed: () {
                                                              final freshPrompt = MockRepository.aiPrompts['${otherName}_thumbnail_long'] ?? '';
                                                              Navigator.pop(ctx);
                                                              _showPromptEditDialogNew(context, otherName, 'thumbnail_long', iconPath, otherColor, freshPrompt);
                                                            },
                                                            child: const Text("Long Form (16:9)"),
                                                          ),
                                                        ],
                                                      ),
                                                    );
                                                  },
                                                  borderRadius: BorderRadius.circular(4),
                                                  child: Container(
                                                    padding: const EdgeInsets.all(5),
                                                    decoration: BoxDecoration(
                                                      color: Colors.white.withOpacity(0.05),
                                                      borderRadius: BorderRadius.circular(4),
                                                    ),
                                                    child: const Icon(Icons.edit, size: 12, color: Colors.white70),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              // FIELDS
                              ConsistentField(
                                label: "Title / Headline",
                                controller: otherLogic['title'],
                                suffixIcon: _aiLoading['$otherName Title'] == true 
                                    ? Transform.scale(scale: 0.5, child: const CircularProgressIndicator()) 
                                    : IconButton(
                                        icon: Icon(Icons.auto_awesome, size: 14, color: otherColor.withOpacity(0.5)), 
                                        tooltip: 'Generate $otherName Title',
                                        constraints: const BoxConstraints(),
                                        padding: EdgeInsets.zero,
                                        onPressed: () => _generateAIField(otherLogic['title']!, otherName, '$otherName Title', 'title_prompt', setStateDialog, strategies),
                                      ),
                              ),
                              const SizedBox(height: 8),
                              ConsistentField(
                                label: "Caption / Description",
                                controller: otherLogic['caption'],
                                maxLines: 3,
                                minLines: 2,
                                suffixIcon: _aiLoading['$otherName Caption'] == true 
                                    ? Transform.scale(scale: 0.5, child: const CircularProgressIndicator()) 
                                    : IconButton(
                                        icon: Icon(Icons.auto_awesome, size: 14, color: otherColor.withOpacity(0.5)), 
                                        tooltip: 'Generate $otherName Caption',
                                        constraints: const BoxConstraints(),
                                        padding: EdgeInsets.zero,
                                        onPressed: () => _generateAIField(otherLogic['caption']!, otherName, '$otherName Caption', 'caption_prompt', setStateDialog, strategies),
                                      ),
                              ),
                              const SizedBox(height: 8),
                              ConsistentField(
                                label: "Hashtags",
                                controller: otherLogic['tags'],
                                suffixIcon: _aiLoading['$otherName Tags'] == true 
                                    ? Transform.scale(scale: 0.5, child: const CircularProgressIndicator()) 
                                    : IconButton(
                                        icon: Icon(Icons.auto_awesome, size: 14, color: otherColor.withOpacity(0.5)), 
                                        tooltip: 'Generate $otherName Hashtags',
                                        constraints: const BoxConstraints(),
                                        padding: EdgeInsets.zero,
                                        onPressed: () => _generateAIField(otherLogic['tags']!, otherName, '$otherName Tags', 'tags_prompt', setStateDialog, strategies),
                                      ),
                              ),
                              const SizedBox(height: 8),
                              ConsistentField(
                                label: "Pinned Comment",
                                controller: otherLogic['pinned'],
                                suffixIcon: _aiLoading['$otherName Pinned'] == true 
                                    ? Transform.scale(scale: 0.5, child: const CircularProgressIndicator()) 
                                    : IconButton(
                                        icon: Icon(Icons.auto_awesome, size: 14, color: otherColor.withOpacity(0.5)), 
                                        tooltip: 'Generate $otherName Pinned',
                                        constraints: const BoxConstraints(),
                                        padding: EdgeInsets.zero,
                                        onPressed: () => _generateAIField(otherLogic['pinned']!, otherName, '$otherName Pinned', 'pinned_prompt', setStateDialog, strategies),
                                      ),
                              ),
                              const SizedBox(height: 8),
                              // THUMBNAIL FIELD
                              ValueListenableBuilder<TextEditingValue>(
                                valueListenable: otherLogic['thumbnail']!,
                                builder: (context, value, _) {
                                  if (value.text.trim().startsWith('data:image')) {
                                     final base64String = value.text.contains(',') ? value.text.split(',').last : value.text;
                                     Uint8List? bytes;
                                     try {
                                       bytes = base64Decode(base64String);
                                     } catch (e) {
                                       bytes = null;
                                     }
                                     
                                     if (bytes != null) {
                                       return Column(
                                         children: [
                                           Stack(
                                             children: [
                                               ClipRRect(
                                                  borderRadius: BorderRadius.circular(8),
                                                  child: Image.memory(
                                                    bytes,
                                                    height: 150,
                                                    width: double.infinity,
                                                    fit: BoxFit.cover,
                                                  ),
                                               ),
                                               Positioned(
                                                 top: 4,
                                                 right: 4,
                                                 child: Container(
                                                   decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                                                   child: IconButton(
                                                     icon: const Icon(Icons.close, color: Colors.white, size: 16),
                                                     padding: EdgeInsets.zero,
                                                     constraints: const BoxConstraints(),
                                                     tooltip: "Clear Image",
                                                     onPressed: () => otherLogic['thumbnail']!.clear(),
                                                   ),
                                                 ),
                                               ),
                                             ],
                                           ),
                                         ],
                                       );
                                     }
                                  }
                                  return ConsistentField(
                                      label: "Thumbnail URL",
                                      controller: otherLogic['thumbnail'],
                                      prefixIcon: IconButton(
                                        icon: Icon(Icons.image_search, size: 14, color: otherColor.withOpacity(0.5)),
                                        tooltip: 'Manage References',
                                        constraints: const BoxConstraints(),
                                        padding: EdgeInsets.zero,
                                        onPressed: () => showDialog(context: context, builder: (c) => const ReferenceAssetsDialog()),
                                      ),
                                      suffixIcon: _aiLoading['$otherName Thumbnail'] == true 
                                          ? Transform.scale(scale: 0.5, child: const CircularProgressIndicator()) 
                                          : IconButton(
                                              icon: Icon(Icons.auto_awesome, size: 14, color: otherColor.withOpacity(0.5)), 
                                              tooltip: 'Generate $otherName Thumbnail',
                                              constraints: const BoxConstraints(),
                                              padding: EdgeInsets.zero,
                                              onPressed: () => _generateAIField(otherLogic['thumbnail']!, otherName, '$otherName Thumbnail', 'thumbnail_prompt', setStateDialog, strategies),
                                            ),
                                    );
                            }
                          ),
                            ],
                          ),
                        );
                      }).toList(),
                   ],
         );
            }

            // Metrics calculated at top of build
            // Checklist Logic lifted to top of _showEditDialog


            return AlertDialog(
              insetPadding: const EdgeInsets.all(16),
              // TITLE REMOVED - Moved to "0. Idea Name & Brainstorming" card below
              // title: Row(...), 

              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // PLAYLIST SECTION
                    _buildPlaylistSection(),
                    const SizedBox(height: 16),
                    
                    // 0. NOTES SECTION (Moved to top by user request)
                    // 0. NOTES SECTION
                    // 0. NOTES SECTION
                    ConsistentSection(
                      title: "0. Idea Name & Brainstorming",
                      accentColor: Colors.orangeAccent,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ConsistentField(
                            label: "Idea Name",
                            controller: _titleController,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: EditorColors.primaryText),
                            hintText: "Enter a catchy title...",
                            prefixIcon: const Icon(Icons.lightbulb_outline, color: EditorColors.sectionAccent),
                            onChanged: (val) {
                               // No immediate save needed, handled by main Save button
                            },
                          ),
                          const SizedBox(height: 16),
                          
                          // NOTES FIELD
                          ConsistentField(
                            label: "Notes / Brainstorming",
                            controller: _notesController,
                            minLines: 6, 
                            maxLines: 10,
                            style: const TextStyle(fontSize: 14, height: 1.4, color: EditorColors.primaryText),
                            suffixIcon: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.save_outlined, size: 18, color: EditorColors.interactiveAccent),
                                  tooltip: 'Save Notes',
                                  onPressed: () async {
                                    await MockRepository.updateContent(item.copyWith(notes: _notesController.text));
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('Notes saved! ✅'), duration: Duration(seconds: 1)),
                                      );
                                    }
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(Icons.copy, size: 16, color: EditorColors.secondaryText),
                                  tooltip: 'Copy Notes',
                                  onPressed: () {
                                    Clipboard.setData(ClipboardData(text: _notesController.text));
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Notes copied! 📋'), duration: Duration(seconds: 1)),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Stage-based sections with emphasis
                    ..._buildStageSections(item, buildIdeaSection, buildScriptedSection, buildShotSection, buildEditingSection, buildEditedSection, buildLiveSection, _unlockedStages, _collapsedSections, setStateDialog),
                    
                    const SizedBox(height: 24),
                    const Divider(),
                    const SizedBox(height: 8),

                    // Last Section: Closing Remarks
                    if (item.status.index >= ContentStatus.live.index) ...[
                       ConsistentSection(
                          title: "4. Results & Closing",
                          accentColor: Colors.indigoAccent,
                          child: ConsistentField(
                            label: "Results / Learnings",
                            controller: _closingRemarksController,
                            maxLines: 6,
                            minLines: 3,
                            hintText: "What worked? What didn't?",
                          ),
                       ),
                    ],
                    

                  ],
                ),
              ),

              actionsPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              actions: [
                Row(
                  children: [
                    // --- Secondary icon buttons (left) ---
                    if (item.status.index > ContentStatus.idea.index)
                      SizedBox(
                        width: 32, height: 32,
                        child: IconButton(
                          onPressed: () {
                            final prev = ContentStatus.values[item.status.index - 1];
                            setState(() { item.status = prev; });
                            MockRepository.updateContent(item.copyWith(status: prev));
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Moved Backwards ⏪")));
                          },
                          icon: const Icon(Icons.undo, size: 18, color: Colors.orange),
                          tooltip: 'Revert',
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      ),
                    const SizedBox(width: 4),
                    SizedBox(
                      width: 32, height: 32,
                      child: IconButton(
                        onPressed: () async {
                          final csvService = CsvExportService();
                          final csvData = csvService.generateCsv([item]);
                          final success = await csvService.downloadCsv(csvData, "${item.title.replaceAll(' ', '_')}_${DateTime.now().millisecondsSinceEpoch}.csv");
                          if (context.mounted && success) {
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Exported Item to CSV! 📊")));
                          }
                        },
                        icon: const Icon(Icons.download, size: 18, color: Colors.blueGrey),
                        tooltip: 'Export',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ),
                    const SizedBox(width: 4),
                    SizedBox(
                      width: 32, height: 32,
                      child: IconButton(
                        onPressed: () async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (context) => GlassDialog(
                              title: "Delete Content?",
                              content: const Text("Are you sure you want to delete this content? This cannot be undone.", style: TextStyle(color: Colors.white70)),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel", style: TextStyle(color: Colors.white70))),
                                TextButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  child: const Text("Delete", style: TextStyle(color: Colors.redAccent)),
                                ),
                              ],
                            ),
                          );
                          if (confirm == true) {
                            await MockRepository.deleteContent(item.id);
                            if (context.mounted) {
                              Navigator.pop(context);
                              GradientSnackbar.show(context, "Item Deleted 🗑️", isError: true);
                            }
                          }
                        },
                        icon: const Icon(Icons.delete, size: 18, color: Colors.redAccent),
                        tooltip: 'Delete',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ),

                    const Spacer(),

                    // --- Save & Write (conditional, adaptive) ---
                    if (item.status == ContentStatus.idea || item.status == ContentStatus.scripted)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: SizedBox(
                          height: 36,
                          child: isWide
                              ? TextButton.icon(
                                  onPressed: () async {
                                    await _performAutoGeneration();
                                    if (context.mounted) Navigator.pop(context);
                                  },
                                  icon: const Icon(LucideIcons.sparkles, size: 14, color: Colors.amberAccent),
                                  label: const Text("Save & Write", style: TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.bold, fontSize: 12)),
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 10),
                                    minimumSize: Size.zero,
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  ),
                                )
                              : IconButton(
                                  onPressed: () async {
                                    await _performAutoGeneration();
                                    if (context.mounted) Navigator.pop(context);
                                  },
                                  icon: const Icon(LucideIcons.sparkles, size: 18, color: Colors.amberAccent),
                                  tooltip: 'Save & Write',
                                  padding: EdgeInsets.zero,
                                    style: IconButton.styleFrom(
                                       backgroundColor: Colors.amberAccent.withOpacity(0.1),
                                    ),
                                    constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                                  ),
                        ),
                      ),

                    // --- Primary CTA (right, adaptive) ---
                    Flexible(
                      child: SizedBox(
                        height: 44,
                        child: !isWide 
                          ? IconButton.filled(
                              onPressed: () => _handleStatusTransition(
                                item.copyWith(playlistMembership: _liveMemberships), platform, strategies, scheduleDates,
                                localChecklist, localEditingChecklist, localLiveChecklist, localLiveRemarks,
                                checklistKeys, editingKeys, liveKeys, _isEditingComplete
                              ),
                              icon: const Icon(Icons.arrow_forward, size: 20),
                              tooltip: "Move to Next Stage",
                              style: IconButton.styleFrom(
                                backgroundColor: Colors.tealAccent,
                                foregroundColor: Colors.black,
                              ),
                            )
                          : ElevatedButton.icon(
                              onPressed: () => _handleStatusTransition(
                                item.copyWith(playlistMembership: _liveMemberships), platform, strategies, scheduleDates,
                                localChecklist, localEditingChecklist, localLiveChecklist, localLiveRemarks,
                                checklistKeys, editingKeys, liveKeys, _isEditingComplete
                              ),
                              icon: const Icon(Icons.arrow_forward, size: 16),
                              label: Text(
                                isWide ? _getTransitionLabel(item.status) : _getTransitionLabel(item.status).replaceAll('Move to ', ''),
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                                overflow: TextOverflow.ellipsis,
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.tealAccent,
                                foregroundColor: Colors.black,
                                padding: EdgeInsets.symmetric(horizontal: isWide ? 14 : 10),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                              ),
                            ),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }


  

  
  /// Builds a compact button group for a prompt type with Edit, Copy, Generate actions
  Widget _buildPromptButton(
    BuildContext context,
    String platformName,
    String promptType,
    String label,
    Color color,

    TextEditingController scriptController, {
    Future<void> Function(String type)? onGenerate,
  }) {
    final promptKey = _getPromptKey(platformName, promptType);
    // Use saved user prompt (synced from assets or edited)
    final currentPrompt = MockRepository.aiPrompts[promptKey] ?? 'Generate $promptType for $platformName';
    
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: TextStyle(fontSize: 10, color: color.withOpacity(0.7))),
        const SizedBox(height: 4),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Generate (wand)
            InkWell(
              onTap: () async {
                if (onGenerate != null) {
                   await onGenerate(promptType);
                } else {
                   // Default Copy Behavior if no generation logic provided
                   final combinedPrompt = '$currentPrompt\n\nScript:\n${scriptController.text}';
                   Clipboard.setData(ClipboardData(text: combinedPrompt));
                   ScaffoldMessenger.of(context).showSnackBar(
                     SnackBar(content: Text('$platformName $label prompt copied! 📋'), duration: const Duration(seconds: 1)),
                   );
                }
              },
              borderRadius: BorderRadius.circular(4),
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: Colors.purpleAccent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Icon(Icons.auto_awesome, size: 12, color: Colors.purpleAccent),
              ),
            ),
            const SizedBox(width: 3),
            // Edit
            InkWell(
              onTap: () {
                 // Fetch fresh prompt at click time to ensure file defaults are loaded
                 final freshPrompt = MockRepository.aiPrompts[promptKey] ?? 'Generate $promptType for $platformName';
                 _showPromptEditDialogNew(
                   context, platformName, promptType, 
                   'assets/icons/${platformName.toLowerCase()}.svg', 
                   color, freshPrompt,
                 );
              },
              borderRadius: BorderRadius.circular(4),
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Icon(Icons.edit, size: 12, color: Colors.white60),
              ),
            ),
            const SizedBox(width: 3),
            // Copy
            InkWell(
              onTap: () {
                Clipboard.setData(ClipboardData(text: '$currentPrompt\n\nScript:\n${scriptController.text}'));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('$platformName $label copied! 📋'), backgroundColor: color.withOpacity(0.8), duration: const Duration(seconds: 1)),
                );
              },
              borderRadius: BorderRadius.circular(4),
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Icon(Icons.copy, size: 12, color: color),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Gets the storage key for a prompt
  String _getPromptKey(String platform, String promptType) => '${platform}_$promptType';
  
  /// Gets prompt type display label
  String _getPromptTypeLabel(String promptType) {
    switch (promptType) {
      case 'metadata': return 'Metadata';
      case 'longform': return 'Long Form';
      case 'thumbnail': return 'Thumbnail';
      default: return promptType;
    }
  }
  


  /// Builds a compact cell with Edit and Copy buttons
  Widget _buildCompactPromptActions(
    BuildContext context,
    String platformName,
    String promptType,
    String assetPath,
    Color color,
    TextEditingController scriptController,
    Map<String, String> prompts,
    Function(String type, String prompt) onRunAI,
    Map<String, bool> loadingStates,
  ) {
    final promptKey = _getPromptKey(platformName, promptType);
    final currentPrompt = prompts[promptKey] ?? '';
    final isLoading = loadingStates[promptType] == true;
    
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Wand Button (Run AI)
          if (isLoading)
             const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
          else
             InkWell(
                onTap: () => onRunAI(promptType, currentPrompt),
                borderRadius: BorderRadius.circular(4),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: EditorColors.surfaceSecondary,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Icon(Icons.auto_awesome, size: 14, color: EditorColors.interactiveAccent),
                ),
             ),
          const SizedBox(width: 4),

          // NEW: Reference Manager Button (Thumbnail Only)
          if (promptType == 'thumbnail') ...[
             InkWell(
                onTap: () => showDialog(context: context, builder: (c) => const ReferenceAssetsDialog()),
                borderRadius: BorderRadius.circular(4),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: EditorColors.surfaceSecondary,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Icon(Icons.image_search, size: 14, color: Colors.tealAccent),
                ),
             ),
             const SizedBox(width: 4),
          ],

          // Edit Button
          InkWell(
            onTap: () => _showPromptEditDialogNew(context, platformName, promptType, assetPath, color, currentPrompt),
            borderRadius: BorderRadius.circular(4),
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: EditorColors.surfaceSecondary,
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Icon(Icons.edit, size: 14, color: EditorColors.secondaryText),
            ),
          ),
          const SizedBox(width: 8),
          // Copy Button
          InkWell(
            onTap: () async {
              // Copy synchronously since we have the data
              final combinedText = '$currentPrompt\n\nHere is the script:\n${scriptController.text}';
              Clipboard.setData(ClipboardData(text: combinedText));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('$platformName ${_getPromptTypeLabel(promptType)} copied! 📋'),
                    backgroundColor: color.withOpacity(0.8),
                    duration: const Duration(seconds: 1),
                  ),
                );
              }
            },
            borderRadius: BorderRadius.circular(4),
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                 color: EditorColors.surfaceSecondary,
                 borderRadius: BorderRadius.circular(4),
              ),
              child: Icon(Icons.copy, size: 14, color: color),
            ),
          ),
        ],
      ),
    );
  }
  
  /// Shows the prompt edit dialog for any prompt type
  void _showPromptEditDialogNew(
    BuildContext context,
    String platformName,
    String promptType,
    String assetPath,
    Color color,
    String initialPrompt,
  ) async {
    final promptKey = _getPromptKey(platformName, promptType);
    final promptController = TextEditingController(text: initialPrompt);
    
    if (!context.mounted) return;
    
    showDialog(
      context: context,
      builder: (dialogContext) => ScaffoldMessenger(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
          backgroundColor: EditorColors.surfacePrimary,
          title: Row(
            children: [
              SvgPicture.asset(assetPath, width: 24, height: 24),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(platformName, style: const TextStyle(fontSize: 16)),
                    Text(_getPromptTypeLabel(promptType), style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.6))),
                  ],
                ),
              ),
                  // IconButton removed as _defaultPrompts is deprecated. 
                  // Reset logic would need async file load.
            ],
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ConsistentField(
                  label: 'Your Prompt',
                  controller: promptController,
                  maxLines: 5,
                  hintText: 'Enter instructions for AI...',
                  helperText: 'Edit and save for future use',
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'Output: "{prompt}\\n\\nHere is the script:\\n{script}"',
                    style: TextStyle(fontSize: 10, color: Colors.tealAccent.withOpacity(0.7), fontStyle: FontStyle.italic),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: EditorColors.interactiveAccent,
                foregroundColor: Colors.black,
              ),
              icon: const Icon(Icons.save, size: 18),
              label: const Text('Save Prompt'),
              onPressed: () async {
                await MockRepository.savePlatformPrompt(promptKey, promptController.text);
                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('$platformName prompt saved to Cloud! ☁️'), duration: const Duration(seconds: 1)),
                  );
                }
              },
            ),
          ],
          ),
        ),
      ),
      ),
    );
  }
  
  
  /// Builds stage sections with emphasis on current stage
  /// Future sections are locked, past sections are collapsed but viewable
  List<Widget> _buildStageSections(
    ContentItem item,
    Widget Function() buildIdea,
    Widget Function() buildScripted,
    Widget Function() buildShot,
    Widget Function() buildEditing,
    Widget Function() buildEdited,
    Widget Function() buildLive,
    Set<int> unlockedStages,
    Set<int> collapsedSections,
    void Function(VoidCallback) setStateDialog,
  ) {
    // Define stage order for comparison
    final stageOrder = [
      ContentStatus.idea,
      ContentStatus.scripted,
      ContentStatus.shot,
      ContentStatus.editing,
      ContentStatus.edited,
      ContentStatus.scheduled,
      ContentStatus.live,
      ContentStatus.completed,
    ];
    
    int currentIndex = stageOrder.indexOf(item.status);
    if (currentIndex == -1) currentIndex = 0; // Fallback for onHold
    
    bool isPast(int sectionIndex) => sectionIndex < currentIndex;
    bool isCurrent(int sectionIndex) => sectionIndex == currentIndex;
    bool isFuture(int sectionIndex) => sectionIndex > currentIndex;
    
    Widget buildSection(String title, Widget child, int sectionIndex, {Color accentColor = Colors.tealAccent}) {
      final past = isPast(sectionIndex);
      final current = isCurrent(sectionIndex);
      final future = isFuture(sectionIndex);
      
      // Future sections show a locked placeholder with unlock button
      if (future && !unlockedStages.contains(sectionIndex)) {
        // Determine what needs to be completed to unlock this section
        String unlockHint = '';
        if (sectionIndex == 1) unlockHint = 'Complete Idea to unlock';
        else if (sectionIndex == 2) unlockHint = 'Complete Script to unlock';
        else if (sectionIndex == 3) unlockHint = 'Mark as Shot to unlock';
        else if (sectionIndex == 4) unlockHint = 'Complete Editing to unlock';
        else if (sectionIndex == 5) unlockHint = 'Schedule to unlock';
        else unlockHint = 'Complete previous stage to unlock';
        
        return Container(
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.only(bottom: 4),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.03),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.white.withOpacity(0.05)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                visualDensity: VisualDensity.compact,
                leading: InkWell(
                  onTap: () => setStateDialog(() => unlockedStages.add(sectionIndex)),
                  borderRadius: BorderRadius.circular(4),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(Icons.lock_outline, color: Colors.white.withOpacity(0.3), size: 18),
                  ),
                ),
                horizontalTitleGap: 0,
                title: Text(title, style: TextStyle(color: Colors.white.withOpacity(0.25), fontSize: 13)),
              ),
              const SizedBox(height: 4),
              Text(
                unlockHint,
                style: TextStyle(
                  color: Colors.tealAccent.withOpacity(0.4),
                  fontSize: 11,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        );
      }
      
      // Current and past sections - Collapsible Card Mode
      // Past sections default to collapsed to reduce vertical density.
      // Current section defaults to expanded.
      // Initialize: past sections start collapsed, current starts expanded
      if (!collapsedSections.contains(-1)) {
        // One-time init flag using sentinel -1
        collapsedSections.add(-1);
        for (int i = 0; i < currentIndex; i++) {
          collapsedSections.add(i);
        }
      }
      final collapsed = collapsedSections.contains(sectionIndex);
      
      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: EditorColors.surfacePrimary,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(color: Colors.white.withOpacity(0.08)),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 12, offset: const Offset(0, 4)),
          ],
        ),
        child: Opacity(
          opacity: current ? 1.0 : 0.6,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Tappable collapse/expand header
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                dense: true,
                visualDensity: VisualDensity.compact,
                tileColor: accentColor.withOpacity(0.08),
                shape: collapsed
                    ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusMd))
                    : const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppTheme.radiusMd))),
                onTap: () {
                  setStateDialog(() {
                    if (collapsed) {
                      collapsedSections.remove(sectionIndex);
                    } else {
                      collapsedSections.add(sectionIndex);
                    }
                  });
                },
                leading: Container(
                  width: 8, height: 8,
                  decoration: BoxDecoration(color: accentColor, shape: BoxShape.circle),
                ),
                title: Text(
                  title,
                  style: EditorTypography.editorSectionHeader.copyWith(
                    color: current ? accentColor : Colors.white54,
                    fontSize: 16,
                  ),
                ),
                trailing: AnimatedRotation(
                  turns: collapsed ? 0 : 0.5,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(
                    Icons.expand_more,
                    color: current ? accentColor : Colors.white38,
                    size: 20,
                  ),
                ),
              ),
              // Animated content panel
              // Content panel (Using Visibility to prevent layout crash while maintaining state)
              Visibility(
                visible: !collapsed,
                maintainState: true,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: child,
                ),
              ),
            ],
          ),
        ),
      );
    }
    
    // Map section indices to status indices
    // Section 0 = idea (index 0)
    // Section 1 = scripted (index 1) 
    // Section 2 = shot (index 2)
    // Section 3 = editing (index 3)
    // Section 4 = edited/scheduled (index 4-5)
    // Section 5 = live (index 6)
    
    int sectionIndexForStatus(ContentStatus status) {
      switch (status) {
        case ContentStatus.idea: return 0;
        case ContentStatus.scripted: return 1;
        case ContentStatus.shot: return 2;
        case ContentStatus.editing: return 3;
        case ContentStatus.edited: 
        case ContentStatus.scheduled: return 4;
        case ContentStatus.live: 
        case ContentStatus.published:
        case ContentStatus.completed: return 5;
        case ContentStatus.onHold: return 0; // Fallback
      }
    }
    
    final currentSecIdx = sectionIndexForStatus(item.status);
    
    return [
      // Vertically stacked sections (mobile-safe: avoids Row height conflicts)
      buildSection("1. Idea & Script", buildIdea(), 0, accentColor: Colors.tealAccent),
      buildSection("2. Metadata & Publishing", buildEdited(), 4, accentColor: Colors.tealAccent),
      buildSection("3. Pre-Shoot Checklist", buildScripted(), 1, accentColor: Colors.amber),
      buildSection("4. Post-Production Checklist", buildShot(), 2, accentColor: Colors.greenAccent),
      buildSection("5. Editing Review", buildEditing(), 3, accentColor: Colors.blueAccent),
      buildSection("6. Live Engagement", buildLive(), 5, accentColor: Colors.purpleAccent),
    ];
  }
  
  /// Returns a dynamic button label showing the next status transition
  String _getTransitionLabel(ContentStatus status) {
    switch (status) {
      case ContentStatus.idea: return "Move to Scripted →";
      case ContentStatus.scripted: return "Move to Shot →";
      case ContentStatus.shot: return "Move to Editing →";
      case ContentStatus.editing: return "Move to Edited →";
      case ContentStatus.edited: return "Move to Scheduled →";
      case ContentStatus.scheduled: return "Go Live →";
      case ContentStatus.live: return "Complete →";
      case ContentStatus.published: return "Complete →";
      case ContentStatus.completed: return "Save";
      case ContentStatus.onHold: return "Resume →";
    }
  }

  Widget _buildFilters(List<ContentItem> allContent) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [

        // Primary filters (always visible)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              // "All" chip
              _filterChip("All (${allContent.length})", null, allContent),
              // Primary status filters
              ..._primaryFilters.skip(1).map((status) {
                final count = allContent.where((c) => c.status == status).length;
                return _filterChip("${status!.name.toUpperCase()} ($count)", status, allContent);
              }),
              // "More" toggle
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: ActionChip(
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_showMoreFilters ? 'Less' : 'More', style: TextStyle(fontSize: 12, color: Colors.white60)),
                      Icon(_showMoreFilters ? Icons.expand_less : Icons.expand_more, size: 16, color: Colors.white60),
                    ],
                  ),
                  backgroundColor: Colors.transparent,
                  side: BorderSide(color: Colors.white.withOpacity(0.2)),
                  onPressed: () => setState(() => _showMoreFilters = !_showMoreFilters),
                ),
              ),
            ],
          ),
        ),
        // Secondary filters (expandable)
        if (_showMoreFilters)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
            child: Row(
              children: _secondaryFilters.map((status) {
                final count = allContent.where((c) => c.status == status).length;
                return _filterChip("${status.name.toUpperCase()} ($count)", status, allContent);
              }).toList(),
            ),
          ),
      ],
    );
  }

  Widget _filterChip(String label, ContentStatus? status, List<ContentItem> allContent) {
    final isSelected = _filterStatus == status;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (_) {
          setState(() {
            _filterStatus = status;
          });
        },
        backgroundColor: Colors.transparent,
        shape: StadiumBorder(side: BorderSide(color: isSelected ? Colors.white : Colors.grey)),
        labelStyle: TextStyle(color: isSelected ? Colors.black : Colors.grey),
        selectedColor: Colors.white,
        showCheckmark: false,
      ),
    );
  }

  Widget _buildStatusChip(ContentStatus status) {
    Color color = Colors.grey;
    if (status == ContentStatus.editing || status == ContentStatus.scripted) color = Colors.amber;
    if (status == ContentStatus.live) color = Colors.green;
    if (status == ContentStatus.idea) color = Colors.blueGrey;
    if (status == ContentStatus.completed) color = Colors.purple;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Text(
        status.name.toUpperCase(),
        style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }

  // --- FOCUS MODE HELPER ---
  Future<void> _handleStatusTransition(
      ContentItem item, 
      Platform platform, 
      Map<PlatformType, Map<String, TextEditingController>> strategies, 
      Map<PlatformType, DateTime?> scheduleDates,
      Map<String, bool> localChecklist,
      Map<String, bool> localEditingChecklist,
      Map<String, bool> localLiveChecklist,
      Map<String, String> localLiveRemarks, // Added for completeness
      List<String> checklistKeys,
      List<String> editingKeys,
      List<String> liveKeys,
      bool _isEditingComplete
  ) async {
    // Warning for incomplete checklists
    bool isComplete = true;
    String warningMsg = "";
    if (item.status == ContentStatus.scripted) {
      if (localChecklist.values.any((v) => !v)) {
        isComplete = false;
        warningMsg = "Pre-Shoot Checklist incomplete.";
      }
    } else if (item.status == ContentStatus.shot) {
      if (localEditingChecklist.values.any((v) => !v)) {
        isComplete = false;
        warningMsg = "Post-Production Checklist incomplete.";
      }
    }

    if (!isComplete && item.status.index < ContentStatus.completed.index) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text("Incomplete Tasks ⚠️"),
          content: Text("$warningMsg Proceed anyway?"),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
            TextButton(onPressed: () => Navigator.pop(context, true), child: const Text("Proceed", style: TextStyle(color: Colors.redAccent))),
          ]
        )
      );
      if (proceed != true) return;
    }

    bool statusChanged = false;
    String feedbackMessage = "Saved!";

    if (item.status == ContentStatus.idea && _scriptController.text.trim().isNotEmpty) {
      if (TransitionGuard.canTransition(ContentStatus.idea, ContentStatus.scripted, platform.statusCounts)) {
        item.status = ContentStatus.scripted;
        statusChanged = true;
        feedbackMessage = "Promoted to Scripted! 🚀";
      }
    }
    else if (item.status == ContentStatus.scripted && checklistKeys.every((k) => localChecklist[k] == true)) {
      if (TransitionGuard.canTransition(ContentStatus.scripted, ContentStatus.shot, platform.statusCounts)) {
        item.status = ContentStatus.shot;
        statusChanged = true;
        feedbackMessage = "Promoted to Shot! 🎬";
      }
    }
    else if (item.status == ContentStatus.shot && editingKeys.every((k) => localEditingChecklist[k] == true)) {
      if (TransitionGuard.canTransition(ContentStatus.shot, ContentStatus.editing, platform.statusCounts)) {
        item.status = ContentStatus.editing;
        statusChanged = true;
        feedbackMessage = "Promoted to Editing! ✂️";
      }
    }
    else if (item.status == ContentStatus.editing && _isEditingComplete) {
      if (TransitionGuard.canTransition(ContentStatus.editing, ContentStatus.edited, platform.statusCounts)) {
        item.status = ContentStatus.edited;
        statusChanged = true;
        feedbackMessage = "Promoted to Edited! ✅";
      }
    }
    else if (item.status == ContentStatus.edited) {
      final currentStrategy = strategies[platform.type]!;
      bool ready = false;
      if (platform.type == PlatformType.youtube) {
        if (currentStrategy['title']!.text.isNotEmpty == true && currentStrategy['caption']!.text.isNotEmpty == true) ready = true;
      } else {
        if (currentStrategy['caption']!.text.isNotEmpty == true) ready = true;
      }
      if (ready) {
        if (TransitionGuard.canTransition(ContentStatus.edited, ContentStatus.scheduled, platform.statusCounts)) {
          item.status = ContentStatus.scheduled;
          statusChanged = true;
          feedbackMessage = "Promoted to Scheduled! 🗓️";
        }
      }
    }
    else if (item.status == ContentStatus.scheduled) {
      if (TransitionGuard.canTransition(ContentStatus.scheduled, ContentStatus.live, platform.statusCounts)) {
        item.status = ContentStatus.live;
        statusChanged = true;
        feedbackMessage = "Content is LIVE! 🔴";
      }
    }
    else if (item.status == ContentStatus.live && liveKeys.every((k) => localLiveChecklist[k] == true)) {
      item.status = ContentStatus.completed;
      statusChanged = true;
      feedbackMessage = "Engagement Done! Completed! 🎉";
    }

    item.script = _scriptController.text;
    item.notes = _notesController.text;
    item.closingRemarks = _closingRemarksController.text;
    item.scriptType = _scriptTypeController.text;
    item.shootingChecklist = localChecklist;
    item.editingChecklist = localEditingChecklist;
    item.liveChecklist = localLiveChecklist;
    item.liveRemarks = localLiveRemarks;

    strategies.forEach((type, controllers) {
      final meta = item.getMetadata(type);
      meta.title = controllers['title']!.text;
      meta.caption = controllers['caption']!.text;
      meta.tags = controllers['tags']!.text;
      meta.pinnedComment = controllers['pinned']!.text;
      meta.thumbnailLocation = controllers['thumbnail']!.text;
      meta.scheduledDate = scheduleDates[type];
    });

    await MockRepository.updateContent(item.copyWith(title: _titleController.text));

    if (context.mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(feedbackMessage), backgroundColor: statusChanged ? Colors.green : null));
    }
  }

  Future<void> _openFocusMode(BuildContext context, String title, Widget content) async {
    await showDialog(
      context: context,
      builder: (context) => Dialog.fullscreen(
        child: Scaffold(
          appBar: AppBar(
            title: Text(title),
            centerTitle: true,
            leading: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              TextButton.icon(
                icon: const Icon(Icons.check),
                label: const Text("Done"),
                onPressed: () => Navigator.pop(context),
              )
            ],
          ),
          body: content,
        ),
      ),
    );
  }
}
