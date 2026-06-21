
import '../models.dart';
import 'platform_playlist_adapter.dart';
import 'package:flutter/foundation.dart';

class YouTubePlaylistAdapter implements PlatformPlaylistAdapter {
  @override
  Future<String> createPlaylist(Playlist playlist) async {
    // Simulate API call
    await Future.delayed(const Duration(seconds: 1));
    debugPrint("YouTubeAdapter: Created playlist '${playlist.title}'");
    return "YT_${playlist.id}"; // Fake ID
  }

  @override
  Future<void> updatePlaylist(Playlist playlist, String externalId) async {
    await Future.delayed(const Duration(seconds: 1));
    debugPrint("YouTubeAdapter: Updated playlist '$externalId' with title '${playlist.title}'");
  }

  @override
  Future<void> deletePlaylist(String externalId) async {
    await Future.delayed(const Duration(seconds: 1));
    debugPrint("YouTubeAdapter: Deleted playlist '$externalId'");
  }

  @override
  Future<void> syncItems(Playlist playlist, String externalId) async {
    await Future.delayed(const Duration(seconds: 2));
    debugPrint("YouTubeAdapter: Synced ${playlist.items.length} items to '$externalId'");
  }

  @override
  Future<bool> verifyAccess(String externalId) async {
    return true;
  }
}
