import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../core/constants/app_theme.dart';
import '../data/mock_repository.dart';
import '../data/persistence_service.dart';
import '../services/gemini_service.dart';
import '../widgets/gradient_snackbar.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _apiKeyController = TextEditingController();
  bool _isApiKeyValid = false;
  bool _isVerifying = false;
  bool _isApiKeyObscured = true;

  @override
  void initState() {
    super.initState();
    _loadApiKey();
  }

  Future<void> _loadApiKey() async {
    final savedKey = await PersistenceService.loadApiKey();
    debugPrint("SETTINGS: Loaded API Key: ${savedKey != null ? '***${savedKey.substring(savedKey.length > 4 ? savedKey.length - 4 : 0)}' : 'NULL'}");
    if (savedKey != null && savedKey.isNotEmpty && mounted) {
      _apiKeyController.text = savedKey;
      setState(() {
        _isApiKeyValid = true; // Assume valid if exists (was verified before)
      });
    }
  }

  Future<void> _verifyAndSaveApiKey() async {
    final key = _apiKeyController.text.trim();
    if (key.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        GradientSnackbar.create("Please enter an API key", icon: LucideIcons.alertCircle, isError: true),
      );
      return;
    }

    setState(() => _isVerifying = true);
    
    try {
      final result = await GeminiService.validateApiKey(key);
      if (result == "Success") {
        await PersistenceService.saveApiKey(key);
        await MockRepository.saveSyncedApiKey(key); // Sync to cloud
        setState(() => _isApiKeyValid = true);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            GradientSnackbar.create("API Key verified & saved! ✓", icon: LucideIcons.checkCircle),
          );
        }
      } else {
        setState(() => _isApiKeyValid = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            GradientSnackbar.create("Invalid API Key", icon: LucideIcons.xCircle, isError: true),
          );
        }
      }
    } catch (e) {
      setState(() => _isApiKeyValid = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          GradientSnackbar.create("Verification failed: $e", icon: LucideIcons.xCircle, isError: true),
        );
      }
    } finally {
      setState(() => _isVerifying = false);
    }
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Settings"),
        backgroundColor: Colors.transparent,
      ),
      extendBodyBehindAppBar: true,
      body: Container(
        decoration: AppTheme.backgroundGradient,
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // --- API KEY SECTION ---
              _buildSectionHeader("Gemini API Key"),
              const SizedBox(height: 12),
              _buildApiKeyCard(),
              const SizedBox(height: 24),
              
              // --- PROMPTS SECTION ---
              _buildSectionHeader("AI Personality & Prompts"),
              const SizedBox(height: 16),
              _buildPromptTile(
                context, 
                "Metadata Generation", 
                "Used for 'Auto-Fill All' to generate Title, Caption, Tags.",
                "metadata_prompt",
                defaultText: "Generate optimized metadata for this content..."
              ),
              const SizedBox(height: 12),
              _buildPromptTile(
                context, 
                "Script Writer", 
                "Used when generating scripts from ideas.",
                "script_prompt",
                defaultText: "Write a script for [Platform]..."
              ),
              const SizedBox(height: 12),
              _buildPromptTile(
                context, 
                "Thumbnail Designer", 
                "Used for generating thumbnail descriptions from references.",
                "thumbnail_prompt",
                defaultText: "Describe a thumbnail..."
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildApiKeyCard() {
    return Card(
      color: Colors.white.withOpacity(0.05),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(LucideIcons.shieldCheck, color: Colors.greenAccent, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "API Keys Managed by System",
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "Multi-key architecture active (Image + Text Fallback)",
                        style: TextStyle(color: Colors.greenAccent.withOpacity(0.8), fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black26,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white10),
              ),
              child: const Column(
                children: [
                  _KeyStatusRow(label: "Image Gen Key", status: "Active (Hardcoded)", icon: LucideIcons.image),
                  SizedBox(height: 8),
                  _KeyStatusRow(label: "Text Gen Key", status: "Primary Active", icon: LucideIcons.fileText),
                  SizedBox(height: 8),
                  _KeyStatusRow(label: "Backup Key", status: "Standby", icon: LucideIcons.shield),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
  Widget _buildSectionHeader(String title) {
    return Text(
      title.toUpperCase(),
      style: const TextStyle(
        color: Colors.white54,
        fontSize: 12,
        fontWeight: FontWeight.bold,
        letterSpacing: 1.2,
      ),
    );
  }

  Widget _buildPromptTile(BuildContext context, String title, String subtitle, String promptKey, {required String defaultText}) {
    return ValueListenableBuilder<Map<String, String>>(
      valueListenable: MockRepository.aiPromptsNotifier,
      builder: (context, prompts, _) {
        final currentPrompt = prompts[promptKey] ?? defaultText;
        
        return Card(
          color: Colors.white.withOpacity(0.05),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => _editPrompt(context, title, promptKey, currentPrompt),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(LucideIcons.bot, color: Colors.purpleAccent, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                      const Icon(LucideIcons.chevronRight, color: Colors.white24, size: 16),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(subtitle, style: const TextStyle(color: Colors.white54, fontSize: 12)),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.black26,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: Text(
                      currentPrompt,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white70, fontFamily: 'monospace', fontSize: 11),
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

  void _editPrompt(BuildContext context, String title, String key, String currentValue) {
    final controller = TextEditingController(text: currentValue);
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E1E1E),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom,
          left: 16, right: 16, top: 16
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Edit $title", style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              maxLines: 8,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.black26,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                hintText: "Enter system instructions...",
                hintStyle: const TextStyle(color: Colors.white24),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text("Cancel"),
                ),
                ElevatedButton.icon(
                  onPressed: () async {
                    final newVal = controller.text.trim();
                    if (newVal.isNotEmpty) {
                      await MockRepository.savePlatformPrompt(key, newVal);
                      if (ctx.mounted) {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                           GradientSnackbar.create("Prompt updated!", icon: LucideIcons.checkCircle)
                        );
                      }
                    }
                  },
                  icon: const Icon(LucideIcons.save),
                  label: const Text("Save Prompt"),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.purpleAccent),
                ),
              ],
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class _KeyStatusRow extends StatelessWidget {
  final String label;
  final String status;
  final IconData icon;

  const _KeyStatusRow({required this.label, required this.status, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 14, color: Colors.white54),
        const SizedBox(width: 8),
        Expanded(child: Text(label, style: const TextStyle(color: Colors.white70, fontSize: 13))),
        Text(status, style: const TextStyle(color: Colors.greenAccent, fontSize: 12, fontWeight: FontWeight.w600)),
        const SizedBox(width: 4),
        const Icon(LucideIcons.check, size: 12, color: Colors.greenAccent),
      ],
    );
  }
}
