
import '../models.dart';

/// Abstract adapter for platform-specific playlist operations.
/// Usage: `PlaylistSyncService` selects the appropriate adapter based on `PlatformType`.
abstract class PlatformPlaylistAdapter {
  
  /// Creates a new playlist on the platform.
  /// Returns the external platform-specific ID.
  /// Throws Exception on failure.
  Future<String> createPlaylist(Playlist playlist);

  /// Updates playlist metadata (title, description) on the platform.
  /// [externalId] is the ID returned by `createPlaylist` or stored in `platformBindings`.
  Future<void> updatePlaylist(Playlist playlist, String externalId);

  /// Deletes the playlist from the platform.
  Future<void> deletePlaylist(String externalId);

  /// Reconciles the items in the playlist with the platform.
  /// This typically involves adding missing items, removing extra items, and reordering.
  /// [playlist] contains the source-of-truth items.
  /// [externalId] is the target playlist ID on the platform.
  Future<void> syncItems(Playlist playlist, String externalId);
  
  /// Verifies if a playlist exists and is accessible.
  Future<bool> verifyAccess(String externalId);
}
