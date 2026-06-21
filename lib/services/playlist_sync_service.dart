
import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models.dart';
import '../data/mock_repository.dart';
import 'platform_playlist_adapter.dart';
import 'youtube_playlist_adapter.dart'; // NEW

class PlaylistSyncService {
  static final PlaylistSyncService _instance = PlaylistSyncService._internal();
  factory PlaylistSyncService() => _instance;
  PlaylistSyncService._internal() {
    registerAdapter(PlatformType.youtube, YouTubePlaylistAdapter());
  }

  final Map<PlatformType, PlatformPlaylistAdapter> _adapters = {};

  void registerAdapter(PlatformType type, PlatformPlaylistAdapter adapter) {
    _adapters[type] = adapter;
  }

  /// Initiates a sync for a specific playlist across all bound platforms.
  /// If [platformOnly] is specified, syncs only that platform.
  Future<void> syncPlaylist(String playlistId, {PlatformType? platformOnly}) async {
    try {
      final playlist = MockRepository.playlists.firstWhere((p) => p.id == playlistId);
      
      // If no bindings, nothing to sync yet (unless we implement auto-creation here)
      if (playlist.platformBindings.isEmpty) return;

      final futures = <Future<void>>[];

      playlist.platformBindings.forEach((platformKey, externalId) {
        // platformKey follows convention "youtube", "instagram", etc.
        // We need to map string key to PlatformType if possible, or use string keys in adapters map?
        // Models uses `platformBindings: Map<String, String?>`
        // Let's assume keys match PlatformType names (lowercase).
        
        final type = PlatformType.values.firstWhere(
          (e) => e.name == platformKey, 
          orElse: () => PlatformType.youtube // Default or handle error
        );

        if (platformOnly != null && type != platformOnly) return;
        if (externalId == null || externalId.isEmpty) return;

        futures.add(_syncPlatform(playlist, type, externalId));
      });

      await Future.wait(futures);

    } catch (e) {
      debugPrint("PlaylistSyncService: Fatal error syncing playlist $playlistId: $e");
    }
  }

  Future<void> _syncPlatform(Playlist playlist, PlatformType type, String externalId) async {
    final adapter = _adapters[type];
    if (adapter == null) {
      debugPrint("PlaylistSyncService: No adapter registered for $type");
        _updateStatus(playlist.id, type.name, SyncStatus.failed);
      return;
    }

    try {
      // 1. Mark Pending
      await _updateStatus(playlist.id, type.name, SyncStatus.pending);

      // 2. Sync Metadata
      await adapter.updatePlaylist(playlist, externalId);

      // 3. Sync Items
      await adapter.syncItems(playlist, externalId);

      // 4. Mark Success
      await _updateStatus(playlist.id, type.name, SyncStatus.success);

    } catch (e) {
      debugPrint("PlaylistSyncService: Error syncing $type: $e");
      await _updateStatus(playlist.id, type.name, SyncStatus.failed);
    }
  }

  Future<void> _updateStatus(String playlistId, String platformKey, SyncStatus status) async {
    try {
      // Fetch fresh to avoid race conditions (though MockRepository is memory based right now)
      final existing = MockRepository.playlists.firstWhere((p) => p.id == playlistId);
      final newStatuses = Map<String, SyncStatus>.from(existing.syncStatuses);
      newStatuses[platformKey] = status;
      
      await MockRepository.updatePlaylist(existing.copyWith(syncStatuses: newStatuses));
    } catch (e) {
      debugPrint("PlaylistSyncService: Failed to update status: $e");
    }
  }

  /// Creates a remote playlist and binds it to the internal playlist.
  Future<void> publishToPlatform(String playlistId, PlatformType type) async {
    final adapter = _adapters[type];
    if (adapter == null) throw Exception("No adapter for $type");

    final playlist = MockRepository.playlists.firstWhere((p) => p.id == playlistId);
    
    // 1. Create
    final externalId = await adapter.createPlaylist(playlist);

    // 2. Bind
    final newBindings = Map<String, String?>.from(playlist.platformBindings);
    newBindings[type.name] = externalId;
    
    // 3. Update Status map init
    final newStatuses = Map<String, SyncStatus>.from(playlist.syncStatuses);
    newStatuses[type.name] = SyncStatus.success; // Created successfully

    await MockRepository.updatePlaylist(playlist.copyWith(
      platformBindings: newBindings,
      syncStatuses: newStatuses,
      updatedAt: DateTime.now()
    ));

    // 4. Sync Items immediately
    await _syncPlatform(playlist, type, externalId);
  }
}
