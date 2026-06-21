import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../data/mock_repository.dart';
import '../models.dart';
import '../services/playlist_manager.dart';
import '../core/constants/app_theme.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/shimmer_skeleton.dart';
import '../widgets/consistent_field.dart';

class PlaylistsScreen extends StatelessWidget {
  const PlaylistsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text("Series & Playlists"),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Container(
        decoration: AppTheme.backgroundGradient,
        child: SafeArea(
          child: StreamBuilder<List<Playlist>>(
            stream: MockRepository.playlistStream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: 3,
                  itemBuilder: (_, __) => const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: ListItemSkeleton(),
                  ),
                );
              }

              final playlists = snapshot.data ?? [];

              if (playlists.isEmpty) {
                return const EmptyStateWidget(
                  icon: LucideIcons.listMusic,
                  message: "No playlists yet",
                  subMessage: "Create a series to organize your content",
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: playlists.length,
                itemBuilder: (context, index) {
                  final playlist = playlists[index];
                  return _PlaylistCard(playlist: playlist);
                },
              );
            },
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateDialog(context),
        backgroundColor: AppTheme.primaryAccent,
        icon: const Icon(LucideIcons.plus, color: Colors.white),
        label: const Text("New Series", style: TextStyle(color: Colors.white)),
      ),
    );
  }

  void _showCreateDialog(BuildContext context) {
    final titleController = TextEditingController();
    PlaylistIntentType selectedIntent = PlaylistIntentType.series;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          backgroundColor: const Color(0xFF1E1E1E),
          title: const Text("Create Series", style: TextStyle(color: Colors.white)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ConsistentField(
                label: "Title",
                controller: titleController,
                hintText: "e.g. Flutter Basics",
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<PlaylistIntentType>(
                value: selectedIntent,
                dropdownColor: const Color(0xFF2C2C2C),
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: "Intent",
                  labelStyle: TextStyle(color: Colors.white54),
                  enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
                  focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: AppTheme.primaryAccent)),
                ),
                items: PlaylistIntentType.values.map((type) {
                  return DropdownMenuItem(
                    value: type,
                    child: Text(type.name.toUpperCase()),
                  );
                }).toList(),
                onChanged: (val) => setState(() => selectedIntent = val!),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryAccent),
              onPressed: () async {
                if (titleController.text.trim().isEmpty) return;
                
                final id = await PlaylistManager().createPlaylist(
                  title: titleController.text.trim(),
                  accountId: MockRepository.defaultAccount.id, // Default for now
                  intentType: selectedIntent,
                );
                
                if (context.mounted) {
                  Navigator.pop(context);
                  context.push('/playlist/$id');
                }
              },
              child: const Text("Create"),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlaylistCard extends StatelessWidget {
  final Playlist playlist;
  const _PlaylistCard({required this.playlist});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white.withOpacity(0.05),
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () => context.push('/playlist/${playlist.id}'),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.blueAccent.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(LucideIcons.listMusic, color: Colors.blueAccent, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          playlist.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "${playlist.intentType.name.toUpperCase()} • ${playlist.items.length} items",
                          style: const TextStyle(color: Colors.white54, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  const Icon(LucideIcons.chevronRight, color: Colors.white24),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
