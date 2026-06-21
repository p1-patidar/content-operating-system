import 'package:flutter/material.dart';
import '../models.dart';
import '../data/persistence_service.dart';
import '../data/mock_repository.dart'; // Ideally pass platform in, but for MVP we might need to look it up
import '../logic/transition_guard.dart';
import '../logic/constants.dart'; // Expose BlockReason
import '../services/gemini_service.dart'; // NEW
import 'package:lucide_icons/lucide_icons.dart'; // NEW
import 'consistent_field.dart'; // NEW

class QuickAddSheet extends StatefulWidget {
  final Account preSelectedAccount;

  const QuickAddSheet({super.key, required this.preSelectedAccount});

  @override
  State<QuickAddSheet> createState() => _QuickAddSheetState();
}

class _QuickAddSheetState extends State<QuickAddSheet> {
  late PlatformType _selectedPlatform;
  ContentType _selectedType = ContentType.short;
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  // Removed GlobalKey to prevent Hot Reload duplication issues
  // final _formKey = GlobalKey<FormState>(); 
  // Custom validation error texts
  bool _isSaving = false;
  String? _titleError;

  @override
  void initState() {
    super.initState();
    _selectedPlatform = widget.preSelectedAccount.enabledPlatforms.first;
    _loadDefaults();
  }

  Future<void> _loadDefaults() async {
    final defaults = await PersistenceService.loadQuickAddDefaults();
    if (defaults != null && mounted) {
      setState(() {
         // Verify it is a valid platform for this account, else keep default
         final savedPlatform = PlatformType.values[defaults['platform']!];
         if (widget.preSelectedAccount.enabledPlatforms.contains(savedPlatform)) {
            _selectedPlatform = savedPlatform;
         }
         _selectedType = ContentType.values[defaults['type']!];
      });
    }
  }
  
  bool _isIdeaCreationBlocked() {
    // ... block logic remains same
    final platform = MockRepository.platforms.firstWhere(
      (p) => p.accountId == widget.preSelectedAccount.id && p.type == _selectedPlatform,
      orElse: () => Platform(id: 'temp', accountId: 'temp', type: _selectedPlatform, statusCounts: {}), 
    );
    return TransitionGuard.checkBlockReasonForTarget(ContentStatus.idea, platform.statusCounts) != BlockReason.none;
  }
  
  Future<void> _validateAndSave({bool autoGenerate = false}) async {
      setState(() => _titleError = null);
      
      if (_titleController.text.trim().isEmpty) {
        setState(() => _titleError = "Please enter a title");
        return;
      }

      setState(() => _isSaving = true);
      await Future.delayed(const Duration(milliseconds: 50)); 
      
      String generatedScript = "";
      String generatedType = "";
      
      if (autoGenerate) {
         try {
             // 1. Load Prompt Logic
             String? savedPrompt = await PersistenceService.loadScriptPrompt();
             final defaultPrompt = MockRepository.aiPrompts['script_prompt'] ?? "Write a script for [Title]...";
             final promptTemplate = savedPrompt ?? defaultPrompt;
             
             // 2. Call Gemini
             final result = await GeminiService.generateScript(
                title: _titleController.text, 
                notes: _notesController.text,
                platform: _platformName(_selectedPlatform),
                channelName: widget.preSelectedAccount.name,
                profileContext: widget.preSelectedAccount.description,
                promptTemplate: promptTemplate,
             );
             
             generatedScript = result['script'] ?? "";
             generatedType = result['type'] ?? "AI Generated";
             
         } catch (e) {
            print("Auto-Generate Error: $e");
            // Fail silently on AI error but still save the idea, or notify user?
            // For now, let's proceed with saving but maybe toast an error?
            // Actually, better to just save as Idea and let user try again later if AI fails
         }
      }

      final newItem = ContentItem(
          id: 'c_${DateTime.now().millisecondsSinceEpoch}',
          accountId: widget.preSelectedAccount.id,
          platform: _selectedPlatform,
          type: _selectedType,
          title: _titleController.text,
          notes: _notesController.text,
          status: autoGenerate && generatedScript.isNotEmpty ? ContentStatus.scripted : ContentStatus.idea, // Auto-promote to Scripted if successful
          script: generatedScript.isNotEmpty ? generatedScript : null,
          scriptType: generatedType.isNotEmpty ? generatedType : null,
          updatedAt: DateTime.now(),
      );
      
      // Save Defaults for next time
      PersistenceService.saveQuickAddDefaults(_selectedPlatform, _selectedType);
      
      MockRepository.addContent(newItem);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(autoGenerate && generatedScript.isNotEmpty ? "Created & Scripted! 🪄" : "Idea added to backlog"),
            backgroundColor: autoGenerate && generatedScript.isNotEmpty ? Colors.purple : null,
          ),
        );
      }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      // ... same padding
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 16,
        right: 16,
        top: 16,
      ),
      child: SingleChildScrollView(
        child: Column( 
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
          // ... header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Add Content",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
            ],
          ),
          
          const SizedBox(height: 12),
          // Locked Account
          Text(
            "Account: ${widget.preSelectedAccount.name}",
            style: const TextStyle(color: Colors.grey),
          ),
          
           // ... warning block
           if (_isIdeaCreationBlocked()) ...[
            const SizedBox(height: 16),
             Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.redAccent.withOpacity(0.1),
                border: Border.all(color: Colors.redAccent),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                children: [
                  Icon(Icons.warning, color: Colors.redAccent),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Idea Intake Paused",
                          style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          "Finish existing ideas first.",
                          style: TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),
                  )
                ],
              ),
            ),
          ],

          const SizedBox(height: 12),
          // Platform & Type Row
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<PlatformType>(
                  value: _selectedPlatform,
                  decoration: const InputDecoration(labelText: "Platform", isDense: true),
                  items: widget.preSelectedAccount.enabledPlatforms.map((type) {
                    return DropdownMenuItem(
                      value: type,
                      child: Text(_platformName(type)),
                    );
                  }).toList(),
                  onChanged: (val) => setState(() => _selectedPlatform = val!),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: DropdownButtonFormField<ContentType>(
                  value: _selectedType,
                  decoration: const InputDecoration(labelText: "Type", isDense: true),
                  items: ContentType.values.map((type) {
                    return DropdownMenuItem(
                      value: type,
                      child: Text(_typeName(type)),
                    );
                  }).toList(),
                  onChanged: (val) => setState(() => _selectedType = val!),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ConsistentField( 
            label: "Title / Idea",
            controller: _titleController,
            // autofocus: true, // Not supported
            hintText: "Enter your hook or topic",
            errorText: _titleError,
          ),
          const SizedBox(height: 12),
          // Note chips for quick template insertion
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              _buildNoteChip('Hook', '[Hook]: '),
              _buildNoteChip('CTA', '[CTA]: '),
              _buildNoteChip('Reference', '[Ref]: '),
              _buildNoteChip('Insight', '[Insight]: '),
            ],
          ),
            const SizedBox(height: 12),
            ConsistentField(
              label: "Notes (Optional)",
              controller: _notesController,
              minLines: 3,
              maxLines: 10,
            ),
            const SizedBox(height: 24),
            
            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: (_isIdeaCreationBlocked() || _isSaving) ? null : () => _validateAndSave(autoGenerate: false),
                    style: OutlinedButton.styleFrom(
                       foregroundColor: Colors.white,
                       side: const BorderSide(color: Colors.white24),
                    ),
                    child: Text(_isIdeaCreationBlocked() ? "BLOCKED" : "SAVE IDEA"),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: (_isIdeaCreationBlocked() || _isSaving) ? null : () => _validateAndSave(autoGenerate: true),
                    style: ElevatedButton.styleFrom(
                       backgroundColor: Colors.purpleAccent,
                       foregroundColor: Colors.white,
                    ),
                    icon: _isSaving 
                       ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) 
                       : const Icon(LucideIcons.wand2, size: 18),
                    label: Text(_isSaving ? "WRITING..." : "SAVE & WRITE"),
                  ),
                ),
              ],
            ),
          const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  String _platformName(PlatformType t) => t.toString().split('.').last.toUpperCase();
  String _typeName(ContentType t) => t.toString().split('.').last.toUpperCase();
  
  Widget _buildNoteChip(String label, String template) {
    return ActionChip(
      label: Text(label, style: const TextStyle(fontSize: 11)),
      backgroundColor: Colors.white.withOpacity(0.08),
      side: BorderSide(color: Colors.white.withOpacity(0.1)),
      onPressed: () {
        final currentText = _notesController.text;
        final newText = currentText.isEmpty 
            ? template 
            : '$currentText\n$template';
        _notesController.text = newText;
        _notesController.selection = TextSelection.fromPosition(
          TextPosition(offset: _notesController.text.length),
        );
      },
    );
  }
}
