import 'package:flutter/foundation.dart';
import 'package:file_picker/file_picker.dart';
import '../models.dart';
import 'firestore_service.dart';
import 'persistence_service.dart';
import '../services/storage_service.dart';
import 'dart:async'; // Required for Stream
import '../services/prompt_service.dart'; // NEW

class MockRepository {
  // Use a fixed ID for now since we don't have Auth UI yet
  static final FirestoreService _firestore = FirestoreService(userId: 'pcos_user_v1');
  
  // MODIFIED: Prefer LIVE data, but fallback to cache if offline/error in Debug
  static final ValueNotifier<bool> isUsingMockData = ValueNotifier<bool>(false);

  static Stream<List<ContentItem>> get contentStream {
      return _firestore.streamContent().map((items) {
          // If we get here, live connection is working
          if (isUsingMockData.value) {
             // Defer update to next frame to avoid build conflicts if happening during build
             Future.microtask(() => isUsingMockData.value = false);
          }
          return items;
      }).handleError((e) {
         print("Review: Live stream failed: $e. Falling back to cache.");
         if (kDebugMode && _cachedItems.isNotEmpty) {
            // If live fails (e.g. permission denied on localhost), show cache so app is usable
            if (!isUsingMockData.value) {
                Future.microtask(() => isUsingMockData.value = true);
            }
            // Return cache wrapped in a List
            return _cachedItems;
         }
         throw e;
      });
  }
  
  static Stream<List<Account>> get accountsStream {
      return _firestore.streamAccounts().handleError((e) {
          print("Review: Accounts stream failed: $e. Falling back to cache.");
          if (kDebugMode && _cachedAccounts.isNotEmpty) {
              if (!isUsingMockData.value) {
                  Future.microtask(() => isUsingMockData.value = true);
              }
              return _cachedAccounts;
          }
          throw e;
      });
  }

  // Local cache of accounts for synchronous access (e.g. initial load)
  // Populated by init() or Dashboard
  static List<Account> _cachedAccounts = [defaultAccount];
  static List<Account> get allAccounts => _cachedAccounts;
  static List<Account> get accounts => _cachedAccounts; // Alias for ShareReceiverService

  // Reference Assets (Universal Photos) - Stored as URLs
  static final ValueNotifier<List<String>> referenceAssetsNotifier = ValueNotifier([]);
  static final ValueNotifier<bool> isUploadingNotifier = ValueNotifier(false);

  static final ValueNotifier<String?> lastUploadErrorNotifier = ValueNotifier(null);

  // Playlists
  static Stream<List<Playlist>> get playlistStream {
    return _firestore.streamPlaylists().handleError((e) {
      print("Review: Playlist stream failed: $e. Falling back to cache.");
      if (kDebugMode && _cachedPlaylists.isNotEmpty) {
        return _cachedPlaylists;
      }
      throw e;
    });
  }
  
  static List<Playlist> _cachedPlaylists = [];
  static List<Playlist> get playlists => _cachedPlaylists;
  
  // Getter for easy access
  static List<String> get referenceAssets => referenceAssetsNotifier.value;


  // Local static data for Default Structure
  static final Account defaultAccount = Account(
    id: 'pcos_user_v1',
    name: "Default Account",
    enabledPlatforms: [
      PlatformType.youtube,
      PlatformType.instagram,
      PlatformType.x,
      PlatformType.linkedin,
    ],
  );

  static List<Platform> get platforms {
    return _cachedAccounts.expand((account) => 
      account.enabledPlatforms.map((type) => Platform(
        id: '${account.id}_${type.name}',
        accountId: account.id,
        type: type,
        statusCounts: {}, 
      ))
    ).toList();
  }

  static Future<void> init() async {
    debugPrint("Repository: Initializing...");
    
    // Ensure Default Account Exists in Firestore
    try {
      final accounts = await _firestore.streamAccounts().first.timeout(const Duration(seconds: 3));
      if (accounts.isEmpty) {
         debugPrint("Repository: Creating default account in Firestore.");
         await _firestore.addAccount(defaultAccount);
      }
    } catch (e) {
      debugPrint("Repository: Init timeout or error (offline?): $e");
      if (kDebugMode && _cachedAccounts.isEmpty) {
          debugPrint("Repository: Injecting MOCK ACCOUNTS for local preview.");
          _cachedAccounts = [defaultAccount];
      }
    }

    // --- MOCK DATA INJECTION FOR PREVIEW ---
    // If we are running locally and likely have no data/auth, let's inject some mock items
    // into the cache so the UI isn't blank.
    if (kDebugMode && _cachedItems.isEmpty) {
        debugPrint("Repository: Injecting MOCK DATA for local preview.");
        _cachedItems = [
            ContentItem(
                id: 'mock_1', 
                accountId: 'pcos_user_v1',
                title: 'Flutter Mobile Optimization', 
                status: ContentStatus.idea, 
                platform: PlatformType.youtube,
                type: ContentType.reel,
                updatedAt: DateTime.now().subtract(const Duration(days: 1)),
            ),
             ContentItem(
                id: 'mock_2', 
                accountId: 'pcos_user_v1',
                title: 'State Management Guide', 
                status: ContentStatus.scripted, 
                platform: PlatformType.youtube,
                type: ContentType.longForm,
                updatedAt: DateTime.now().subtract(const Duration(days: 2)),
            ),
        ];
        // We need to notify listeners if we were using a StreamController, but currently
        // the Dashboard might be listening to Firestore directly.
        // We might need to adjust the Dashboard to use a merged stream or listen to a ValueNotifier
        // if we want to support offline/mock mode fully.
        
        // However, looking at DashboardScreen (which I need to check), it likely uses:
        // StreamBuilder(stream: MockRepository.contentStream, ...)
        
        // If contentStream is just _firestore.streamContent(), it won't see this local cache.
        // I need to verify how Dashboard consumes data.
    }

    // Load Reference Assets
    final refs = await PersistenceService.loadReferenceAssets();
    referenceAssetsNotifier.value = refs;
    
    // Start listening to Dynamic Prompts
    _initPromptStream();
    _loadDefaultPrompts(); // Trigger asset load
    _initReferenceStream();
    _initPlaylistStream();
  }

  static void _initPlaylistStream() {
    _firestore.streamPlaylists().listen((playlists) {
      _cachedPlaylists = playlists;
    });
  }


  // CREATE ACCOUNT
  static Future<void> addAccount(Account account) async {
    await _firestore.addAccount(account);
  }

  static Future<void> updateAccount(Account account) async {
    await _firestore.updateAccount(account);
  }

  static Future<void> deleteAccount(String id) async {
    await _firestore.deleteAccount(id);
  }

  // CREATE CONTENT
  static Future<void> addContent(ContentItem item) async {
    await _firestore.addContent(item);
  }

  // UPDATE
  static Future<void> updateContent(ContentItem item) async {
    await _firestore.updateContent(item);
  }

  // DELETE
  static Future<void> deleteContent(String id) async {
    await _firestore.deleteContent(id);
  }

  // PLAYLIST CRUD
  static Future<void> addPlaylist(Playlist playlist) async {
    await _firestore.addPlaylist(playlist);
  }

  static Future<void> updatePlaylist(Playlist playlist) async {
    await _firestore.updatePlaylist(playlist);
  }

  static Future<void> deletePlaylist(String id) async {
    await _firestore.deletePlaylist(id);
  }

  // ATOMIC PLAYLIST OPERATIONS
  static Future<void> batchUpdatePlaylistAndContent(
      Playlist playlist, List<ContentItem> affectedItems) async {
    await _firestore.batchUpdatePlaylistAndContent(playlist, affectedItems);
  }

  static Future<void> batchDeletePlaylistAndCleanContent(
      String playlistId, List<ContentItem> cleanedItems) async {
    await _firestore.batchDeletePlaylistAndCleanContent(playlistId, cleanedItems);
  }



  
  // Legacy Save (No-op)
  static Future<void> save() async {}

  // Helper used by Dashboard to calculate counts from the list
  // Note: This needs the LIST of items. 
  // Since we are now Stream-based, the Dashboard needs to listen to the Stream
  // and calculate counts itself, OR we keep a local cache.
  // We'll keep a local cache updated by the stream for simple synchronous access if needed.
  static List<ContentItem> _cachedItems = [];
  
  static void updateCache(List<ContentItem> newItems) {
    _cachedItems = newItems;
  }
  
  static List<ContentItem> get items => _cachedItems;

  // --- AI PROMPTS ---
  static final ValueNotifier<Map<String, String>> aiPromptsNotifier = ValueNotifier({});
  static Map<String, String> get aiPrompts => aiPromptsNotifier.value;

  static void _initPromptStream() {
    _firestore.streamPrompts().listen((prompts) async {
      debugPrint("Repository: Received ${prompts.length} synced prompts. Enforcing FILE MASTERY.");
      
      // 1. Get Firestore Data
      final merged = Map<String, String>.from(prompts);
      
      // 2. Load File Defaults (The Master Source)
      // We load these every time to ensure we have the latest startup assets
      // (Optimally this could be cached, but loadAllPrompts is fast enough)
      final fileDefaults = await PromptService.loadAllPrompts();
      
      // 3. MERGE File Defaults (Only if missing in Firestore)
      // This ensures user edits (Firestore) take precedence over file defaults.
      fileDefaults.forEach((key, value) {
         merged.putIfAbsent(key, () => value);
      });

      aiPromptsNotifier.value = merged;
    });
  }

  // Called after stream init to populate defaults from assets
  static Future<void> _loadDefaultPrompts() async {
    final fileDefaults = await PromptService.loadAllPrompts();
    final current = Map<String, String>.from(aiPromptsNotifier.value);
    
    // MERGE: Files are defaults, User Edits are overrides.
    // We only add defaults if they don't exist in the current state (which comes from Firestore)
    fileDefaults.forEach((key, value) {
       current.putIfAbsent(key, () => value);
    });
    
    aiPromptsNotifier.value = current;
    debugPrint("Repository: Loaded ${fileDefaults.length} default prompts (preserving user edits).");
  }

  static Future<void> savePlatformPrompt(String key, String prompt) async {
    await _firestore.savePlatformPrompt(key, prompt);
    // Optimistic update
    final current = Map<String, String>.from(aiPromptsNotifier.value);
    current[key] = prompt;
    aiPromptsNotifier.value = current;
  }
  
  // --- REFERENCE ASSETS STREAM ---
  static void _initReferenceStream() {
    _firestore.streamReferenceAssets().listen((assets) async {
       debugPrint("Repository: Received ${assets.length} synced reference assets.");
       
       // Merge with Local (Auto-Migration logic)
       final localAssets = await PersistenceService.loadReferenceAssets();
       final currentCloud = Set<String>.from(assets);
       
       bool needsUpload = false;
       for (var local in localAssets) {
         if (!currentCloud.contains(local)) {
           currentCloud.add(local);
           needsUpload = true;
         }
       }
       
       if (needsUpload) {
         debugPrint("Repository: Syncing ${localAssets.length - assets.length} local legacy assets to cloud...");
         await _firestore.saveReferenceAssets(currentCloud.toList());
         return; // Stream will update again
       }
       
       referenceAssetsNotifier.value = currentCloud.toList();
       
       // Update local cache too for offline
       await PersistenceService.saveReferenceAssets(currentCloud.toList());
    });
  }

  // --- API KEY SYNC ---
  static Future<void> saveSyncedApiKey(String apiKey) async {
    await _firestore.saveApiKey(apiKey);
  }

  // REFERENCE ASSETS
  static Future<void> addReferenceAsset(String url) async {
    // We invoke Firestore save, and wait for stream to update UI
    // But for responsiveness we can optimistically update
    final currentList = List<String>.from(referenceAssetsNotifier.value);
    if (!currentList.contains(url)) {
       currentList.add(url);
       referenceAssetsNotifier.value = currentList; // Optimistic
       await _firestore.saveReferenceAssets(currentList);
    }
  }

  static Future<void> removeReferenceAsset(String url) async {
    final currentList = List<String>.from(referenceAssetsNotifier.value);
    currentList.remove(url);
    referenceAssetsNotifier.value = currentList; // Optimistic
    await _firestore.saveReferenceAssets(currentList);
  }

  // Background Upload
  static Future<void> uploadAndAddAssets(List<PlatformFile> files) async {
    isUploadingNotifier.value = true;
    lastUploadErrorNotifier.value = null; // Clear previous errors
    
    int successCount = 0;
    
    for (var file in files) {
      // Fire and forget individually or sequentially
      try {
        final url = await StorageService.uploadReferenceAsset(file);
        if (url != null) {
          await addReferenceAsset(url);
          successCount++;
          debugPrint("Repository: Background upload complete for ${file.name}");
        } else {
             debugPrint("Repository: Upload returned null for ${file.name}");
             // We don't stop, we try others
        }
      } catch (e) {
         debugPrint("Repository: Upload Error for ${file.name}: $e");
         lastUploadErrorNotifier.value = "Error uploading ${file.name}: $e";
      }
    }
    
    isUploadingNotifier.value = false;
    
    if (successCount == 0 && files.isNotEmpty && lastUploadErrorNotifier.value == null) {
        lastUploadErrorNotifier.value = "Upload failed. Check logs.";
    }
  }
  
  static Future<String?> getSyncedApiKey() async {
    return _firestore.getApiKey();
  }
}
