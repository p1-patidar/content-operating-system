import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models.dart';
import '../data/mock_repository.dart';
import 'playlist_sync_service.dart'; // NEW

class PlaylistManager {
  static final PlaylistManager _instance = PlaylistManager._internal();
  factory PlaylistManager() => _instance;
  PlaylistManager._internal();

  final Uuid _uuid = const Uuid();
  Timer? _reorderDebounce;

  // --- CRUD ---

  Future<String> createPlaylist({
    required String title,
    required String accountId,
    String description = '',
    String? coverAsset,
    PlaylistIntentType intentType = PlaylistIntentType.series,
  }) async {
    final playlist = Playlist(
      id: _uuid.v4(),
      title: title,
      description: description,
      coverAsset: coverAsset,
      intentType: intentType,
      accountId: accountId,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    await MockRepository.addPlaylist(playlist);
    return playlist.id;
  }

  Future<void> deletePlaylist(String playlistId) async {
    try {
      MockRepository.playlists.firstWhere((p) => p.id == playlistId);
      
      final allContent = MockRepository.items;
      final affectedItems = allContent.where((item) => 
        item.playlistMembership.any((m) => m.playlistId == playlistId)
      ).toList();

      final cleanedItems = affectedItems.map((item) {
        final newMembership = item.playlistMembership
            .where((m) => m.playlistId != playlistId)
            .toList();
        return item.copyWith(
          playlistMembership: newMembership,
          updatedAt: DateTime.now(),
        );
      }).toList();

      await MockRepository.batchDeletePlaylistAndCleanContent(playlistId, cleanedItems);
    } catch (e) {
      debugPrint("PlaylistManager: Error deleting playlist $playlistId: $e");
      rethrow;
    }
  }

  Future<void> updatePlaylist(Playlist playlist) async {
    await MockRepository.updatePlaylist(playlist);
    PlaylistSyncService().syncPlaylist(playlist.id); // Trigger Sync
  }

  // --- MEMBERSHIP MANAGEMENT ---

  Future<void> addItemToPlaylist(String playlistId, String contentId) async {
    try {
      final playlist = MockRepository.playlists.firstWhere((p) => p.id == playlistId);
      final content = MockRepository.items.firstWhere((c) => c.id == contentId);

      if (playlist.items.any((ref) => ref.contentId == contentId)) {
        debugPrint("PlaylistManager: Item $contentId already in playlist $playlistId");
        return;
      }

      final newIndex = playlist.items.length;
      final newRef = PlaylistItemRef(contentId: contentId, sequenceIndex: newIndex);
      
      final updatedItems = List<PlaylistItemRef>.from(playlist.items)..add(newRef);
      final updatedPlaylist = playlist.copyWith(
        items: updatedItems,
        updatedAt: DateTime.now(),
      );

      final newMembership = PlaylistMembership(playlistId: playlistId, sequenceIndex: newIndex);
      final updatedMemberships = List<PlaylistMembership>.from(content.playlistMembership)..add(newMembership);
      final updatedContent = content.copyWith(
        playlistMembership: updatedMemberships,
        updatedAt: DateTime.now(),
      );

      await MockRepository.batchUpdatePlaylistAndContent(
        updatedPlaylist, 
        [updatedContent]
      );
      PlaylistSyncService().syncPlaylist(playlistId); // Trigger Sync
    } catch (e) {
      debugPrint("PlaylistManager: Error adding item to playlist: $e");
    }
  }

  Future<void> removeItem(String playlistId, String contentId) async {
    try {
      final playlist = MockRepository.playlists.firstWhere((p) => p.id == playlistId);
      
      // Remove & Re-index Playlist Items
      final updatedPlaylistItems = <PlaylistItemRef>[];
      int index = 0;
      bool found = false;
      for (var ref in playlist.items) {
        if (ref.contentId == contentId) {
          found = true;
          continue;
        }
        updatedPlaylistItems.add(PlaylistItemRef(contentId: ref.contentId, sequenceIndex: index++));
      }
      
      if (!found) return; // No-op

      final updatedPlaylist = playlist.copyWith(
        items: updatedPlaylistItems,
        updatedAt: DateTime.now(),
      );

      // Remove Membership from REMOVED Content
      final targetContent = MockRepository.items.firstWhere((c) => c.id == contentId);
      final targetMembership = targetContent.playlistMembership
          .where((m) => m.playlistId != playlistId)
          .toList();
      final updatedTargetContent = targetContent.copyWith(
          playlistMembership: targetMembership, 
          updatedAt: DateTime.now()
      );

      // Reconcile Memberships for REMAINING Content
      final List<ContentItem> itemsToUpdate = [updatedTargetContent];
      
      for (var ref in updatedPlaylistItems) {
        try {
          final item = MockRepository.items.firstWhere((c) => c.id == ref.contentId);
          final memIndex = item.playlistMembership.indexWhere((m) => m.playlistId == playlistId);
          
          if (memIndex != -1) {
             final currentMem = item.playlistMembership[memIndex];
             if (currentMem.sequenceIndex != ref.sequenceIndex) {
                final newMemberships = List<PlaylistMembership>.from(item.playlistMembership);
                newMemberships[memIndex] = PlaylistMembership(playlistId: playlistId, sequenceIndex: ref.sequenceIndex);
                itemsToUpdate.add(item.copyWith(playlistMembership: newMemberships, updatedAt: DateTime.now()));
             }
          }
        } catch (e) {
             // Orphan check
        }
      }

      await MockRepository.batchUpdatePlaylistAndContent(updatedPlaylist, itemsToUpdate);
      PlaylistSyncService().syncPlaylist(playlistId); // Trigger Sync

    } catch (e) {
      debugPrint("PlaylistManager: Error removing item: $e");
    }
  }

  // --- REORDERING ---

  void reorderItems(String playlistId, int oldIndex, int newIndex) {
    if (_reorderDebounce?.isActive ?? false) _reorderDebounce!.cancel();

    _reorderDebounce = Timer(const Duration(milliseconds: 300), () async {
       await _executeReorder(playlistId, oldIndex, newIndex);
    });
  }

  Future<void> _executeReorder(String playlistId, int oldIndex, int newIndex) async {
    try {
      final playlist = MockRepository.playlists.firstWhere((p) => p.id == playlistId);
      
      if (oldIndex < newIndex) {
        newIndex -= 1;
      }
      
      final items = List<PlaylistItemRef>.from(playlist.items);
      final item = items.removeAt(oldIndex);
      items.insert(newIndex, item);

      final reindexedItems = <PlaylistItemRef>[];
      for (int i = 0; i < items.length; i++) {
         reindexedItems.add(PlaylistItemRef(contentId: items[i].contentId, sequenceIndex: i));
      }

      final updatedPlaylist = playlist.copyWith(
        items: reindexedItems,
        updatedAt: DateTime.now(),
      );

      final List<ContentItem> affectedContent = [];
      
      for (var ref in reindexedItems) {
         try {
           final content = MockRepository.items.firstWhere((c) => c.id == ref.contentId);
           final memIndex = content.playlistMembership.indexWhere((m) => m.playlistId == playlistId);
           
           if (memIndex != -1) {
              final currentMem = content.playlistMembership[memIndex];
              if (currentMem.sequenceIndex != ref.sequenceIndex) {
                 final newMemberships = List<PlaylistMembership>.from(content.playlistMembership);
                 newMemberships[memIndex] = PlaylistMembership(playlistId: playlistId, sequenceIndex: ref.sequenceIndex);
                 affectedContent.add(content.copyWith(playlistMembership: newMemberships, updatedAt: DateTime.now()));
              }
           }
         } catch (e) {
           // Orphan
         }
      }

      await MockRepository.batchUpdatePlaylistAndContent(updatedPlaylist, affectedContent);
      PlaylistSyncService().syncPlaylist(playlistId); // Trigger Sync
    } catch (e) {
      debugPrint("PlaylistManager: Reorder failed: $e");
    }
  }
}
