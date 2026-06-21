import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../data/mock_repository.dart';
import '../models.dart';
import '../services/playlist_manager.dart';
import '../core/constants/app_theme.dart';
import '../core/constants/status_colors.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/shimmer_skeleton.dart';

class PlaylistDetailScreen extends StatelessWidget {
  final String playlistId;
  const PlaylistDetailScreen({super.key, required this.playlistId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Playlist>>(
      stream: MockRepository.playlistStream,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        final playlist = snapshot.data!.firstWhere(
          (p) => p.id == playlistId,
          orElse: () => Playlist(
            id: 'missing',
            title: 'Not Found',
            accountId: '',
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
        );

        if (playlist.id == 'missing') {
          return const Scaffold(
            body: Center(child: Text("Playlist not found")),
          );
        }

        return Scaffold(
          backgroundColor: const Color(0xFF151515), // Dark background
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            title: Text(playlist.title),
            actions: [
               IconButton(
                 icon: const Icon(LucideIcons.settings),
                 onPressed: () {
                   // TODO: Edit playlist settings (title, description, platform bindings)
                 },
               )
            ],
          ),
          body: Column(
            children: [
              _PlaylistHeader(playlist: playlist),
              Expanded(
                child: _PlaylistContentList(playlist: playlist),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showAddContentPicker(context, playlist),
            backgroundColor: AppTheme.primaryAccent,
            icon: const Icon(LucideIcons.plus, color: Colors.white),
            label: const Text("Add Content", style: TextStyle(color: Colors.white)),
          ),
        );
      },
    );
  }

  void _showAddContentPicker(BuildContext context, Playlist playlist) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _AddContentPickerSheet(playlist: playlist),
    );
  }
}

class _PlaylistHeader extends StatelessWidget {
  final Playlist playlist;
  const _PlaylistHeader({required this.playlist});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: Colors.blueAccent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  image: playlist.coverAsset != null 
                    ? DecorationImage(image: NetworkImage(playlist.coverAsset!), fit: BoxFit.cover)
                    : null,
                ),
                child: playlist.coverAsset == null 
                  ? const Icon(LucideIcons.listMusic, color: Colors.blueAccent) 
                  : null,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      playlist.description.isNotEmpty ? playlist.description : "No description",
                      style: const TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        _StatusChip(label: playlist.intentType.name.toUpperCase(), color: Colors.purpleAccent),
                        _StatusChip(label: "${playlist.items.length} EPISODES", color: Colors.white54),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Sync Status / Platform Bindings
          if (playlist.platformBindings.isNotEmpty)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: playlist.platformBindings.keys.map((platformKey) {
                  final type = PlatformType.values.firstWhere(
                    (e) => e.name == platformKey, 
                    orElse: () => PlatformType.youtube
                  );
                  final status = playlist.syncStatuses[platformKey] ?? SyncStatus.pending;
                  
                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: _PlatformBindChip(platform: type, status: status),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final Color color;
  const _StatusChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        border: Border.all(color: color.withOpacity(0.3)),
        borderRadius: BorderRadius.circular(4),
        color: color.withOpacity(0.1),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }
}

class _PlatformBindChip extends StatelessWidget {
  final PlatformType platform;
  final SyncStatus status;
  const _PlatformBindChip({required this.platform, required this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    IconData icon;
    switch (status) {
      case SyncStatus.success: color = Colors.greenAccent; icon = LucideIcons.check; break;
      case SyncStatus.pending: color = Colors.orangeAccent; icon = LucideIcons.loader2; break;
      case SyncStatus.failed: color = Colors.redAccent; icon = LucideIcons.alertCircle; break;
      case SyncStatus.stale: color = Colors.grey; icon = LucideIcons.clock; break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 6),
          Text(
            platform.name.toUpperCase(), // Simple name
            style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

class _PlaylistContentList extends StatelessWidget {
  final Playlist playlist;
  const _PlaylistContentList({required this.playlist});

  @override
  Widget build(BuildContext context) {
    if (playlist.items.isEmpty) {
      return const EmptyStateWidget(
        icon: LucideIcons.film,
        message: "This playlist is empty",
        subMessage: "Add content to start sequencing",
      );
    }

    // Resolving items using MockRepository (Synchronous lookup for simplicity in UI)
    // In a real app we might want a StreamBuilder/FutureBuilder here too if items update independently
    // BUT MockRepository.items should be up to date via stream.
    
    // We map sequence index to item detail
    final List<ContentItem?> resolvedItems = playlist.items.map((ref) {
      try {
        return MockRepository.items.firstWhere((item) => item.id == ref.contentId);
      } catch (e) {
        return null;
      }
    }).toList();

    return ReorderableListView.builder(
      padding: const EdgeInsets.only(bottom: 100),
      itemCount: playlist.items.length,
      onReorder: (oldIndex, newIndex) {
        PlaylistManager().reorderItems(playlist.id, oldIndex, newIndex);
      },
      itemBuilder: (context, index) {
        final item = resolvedItems[index]; // Note: order matches playlist.items
        final ref = playlist.items[index];
        
        if (item == null) {
          return ListTile(
            key: ValueKey("missing_${ref.contentId}"),
            title: const Text("Missing Item", style: TextStyle(color: Colors.red)),
          );
        }

        return _ReorderableContentTile(
          key: ValueKey(item.id),
          index: index + 1,
          item: item,
          playlistId: playlist.id,
        );
      },
      proxyDecorator: (child, index, animation) {
         return Material(
           color: Colors.transparent,
           child: Container(
             decoration: BoxDecoration(
               color: const Color(0xFF2C2C2C),
               borderRadius: BorderRadius.circular(8),
               boxShadow: [
                 BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 10, spreadRadius: 2)
               ]
             ),
             child: child,
           ),
         );
      },
    );
  }
}

class _ReorderableContentTile extends StatelessWidget {
  final int index;
  final ContentItem item;
  final String playlistId;

  const _ReorderableContentTile({
    required Key key, 
    required this.index, 
    required this.item,
    required this.playlistId,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey("dismiss_${item.id}"),
      direction: DismissDirection.endToStart,
      background: Container(
        color: Colors.redAccent.withOpacity(0.2),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(LucideIcons.trash2, color: Colors.redAccent),
      ),
      confirmDismiss: (direction) async {
        return await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: const Color(0xFF1E1E1E),
            title: const Text("Remove from Series?", style: TextStyle(color: Colors.white)),
            content: const Text("This will remove the item from this series but keep the content.", style: TextStyle(color: Colors.white70)),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
              TextButton(onPressed: () => Navigator.pop(context, true), child: const Text("Remove", style: TextStyle(color: Colors.redAccent))),
            ],
          ),
        );
      },
      onDismissed: (_) {
        PlaylistManager().removeItem(playlistId, item.id);
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.03),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white.withOpacity(0.06)),
        ),
        child: ListTile(
          leading: Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Text(
              "$index",
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
          title: Text(
            item.title,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.normal),
            maxLines: 1, 
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Row(
            children: [
               Icon(StatusColors.getIcon(item.status), size: 12, color: StatusColors.getTextColor(item.status)),
               const SizedBox(width: 4),
               Text(item.status.name.toUpperCase(), style: TextStyle(color: StatusColors.getTextColor(item.status), fontSize: 10)),
            ],
          ),
          trailing: const Icon(LucideIcons.gripVertical, color: Colors.white24),
          onTap: () {
             // Navigate to PlatformDetailScreen (Editor), but maybe pass playlist context?
             // For now, standard navigation
             // We need to construct the GoRoute properly
             context.push('/platform', extra: {
               'account': MockRepository.allAccounts.firstWhere((a) => a.id == item.accountId, orElse: () => MockRepository.defaultAccount),
               'platform': MockRepository.platforms.firstWhere((p) => p.type == item.platform && p.accountId == item.accountId, orElse: () => MockRepository.platforms.first), 
               // This is tricky because existing route expects Platform/Account objects, NOT Item ID.
               // The Editor usually takes an item ID via query params or similar if we were deep linking.
               // Existing flow: PlatformDetailScreen shows a LIST of items for a platform.
               // Wait, `PlatformDetailScreen` (edit dialog) or the Screen showing list?
               // `PlatformDetailScreen` is the "Column view" or "Board view".
               // The "Edit Dialog" is triggered inside there.
               
               // Ideally we should open the Edit Sheet directly.
               // But that requires refactoring the Edit Sheet to be standalone.
               // Creating a TODO here.
             });
          },
        ),
      ),
    );
  }
}

class _AddContentPickerSheet extends StatefulWidget {
  final Playlist playlist;
  const _AddContentPickerSheet({required this.playlist});

  @override
  State<_AddContentPickerSheet> createState() => _AddContentPickerSheetState();
}

class _AddContentPickerSheetState extends State<_AddContentPickerSheet> {
  String _searchQuery = '';
  List<ContentItem> _filteredItems = [];

  @override
  void initState() {
    super.initState();
    _filteredItems = MockRepository.items;
  }

  void _filter(String query) {
    setState(() {
      _searchQuery = query;
      _filteredItems = MockRepository.items.where((i) => 
        i.title.toLowerCase().contains(query.toLowerCase()) &&
        !widget.playlist.items.any((ref) => ref.contentId == i.id) // Exclude already added
      ).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.8),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              decoration: InputDecoration(
                hintText: "Search content to add...",
                prefixIcon: const Icon(LucideIcons.search, color: Colors.white54),
                filled: true,
                fillColor: Colors.white.withOpacity(0.05),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
              style: const TextStyle(color: Colors.white),
              onChanged: _filter,
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _filteredItems.length,
              itemBuilder: (context, index) {
                final item = _filteredItems[index];
                return ListTile(
                  leading: Icon(StatusColors.getIcon(item.status), color: StatusColors.getTextColor(item.status)),
                  title: Text(item.title, style: const TextStyle(color: Colors.white)),
                  subtitle: Text(item.platform.name, style: const TextStyle(color: Colors.white54)),
                  trailing: IconButton(
                    icon: const Icon(LucideIcons.plusCircle, color: AppTheme.primaryAccent),
                    onPressed: () {
                      PlaylistManager().addItemToPlaylist(widget.playlist.id, item.id);
                      // Don't pop, allow multiple add
                      // Remove from local list
                      setState(() {
                        _filteredItems.removeAt(index);
                      });
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Added '${item.title}'")));
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
