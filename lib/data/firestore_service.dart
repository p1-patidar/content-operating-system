import 'package:cloud_firestore/cloud_firestore.dart';
import '../models.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final String userId; 

  FirestoreService({required this.userId});

  // --- COLLECTIONS ---
  CollectionReference get _contentRef => _db
      .collection('users')
      .doc(userId)
      .collection('content');

  CollectionReference get _accountsRef => _db
      .collection('users')
      .doc(userId)
      .collection('accounts');

  // --- CONTENT Operations ---
  Future<void> addContent(ContentItem item) async {
    await _contentRef.doc(item.id).set(item.toJson());
  }

  Stream<List<ContentItem>> streamContent() {
    print("FIRESTORE: Starting streamContent()...");
    return _contentRef.snapshots().map((snapshot) {
      print("FIRESTORE: streamContent event! Docs: ${snapshot.docs.length}");
      return snapshot.docs.map((doc) {
        return ContentItem.fromJson(doc.data() as Map<String, dynamic>);
      }).toList();
    }).handleError((e) {
      print("FIRESTORE ERROR: streamContent failed: $e");
      throw e;
    });
  }

  Future<void> updateContent(ContentItem item) async {
    await _contentRef.doc(item.id).update(item.toJson());
  }

  Future<void> deleteContent(String id) async {
    await _contentRef.doc(id).delete();
  }

  // --- ACCOUNT Operations ---
  Future<void> addAccount(Account account) async {
    await _accountsRef.doc(account.id).set(account.toJson());
  }

  Future<void> updateAccount(Account account) async {
    await _accountsRef.doc(account.id).update(account.toJson());
  }

  Future<void> deleteAccount(String id) async {
    await _accountsRef.doc(id).delete();
  }

  Stream<List<Account>> streamAccounts() {
    print("FIRESTORE: Starting streamAccounts()...");
    return _accountsRef.snapshots().map((snapshot) {
      print("FIRESTORE: streamAccounts event! Docs: ${snapshot.docs.length}");
      if (snapshot.docs.isEmpty) {
        return <Account>[];
      }
      return snapshot.docs.map((doc) {
        return Account.fromJson(doc.data() as Map<String, dynamic>);
      }).toList();
    }).handleError((e) {
      print("FIRESTORE ERROR: streamAccounts failed: $e");
      throw e;
    });
  }

  // --- SETTINGS Operations ---
  DocumentReference get _promptsDoc => _db
      .collection('users')
      .doc(userId)
      .collection('settings')
      .doc('prompts');
  
  DocumentReference get _apiKeyDoc => _db
        .collection('users')
        .doc(userId)
        .collection('settings')
        .doc('api_keys'); // Separate doc for security flexibility

  Future<void> saveApiKey(String apiKey) async {
    // We save it as 'gemini_api_key' field
    await _apiKeyDoc.set({'gemini': apiKey}, SetOptions(merge: true));
  }

  Future<String?> getApiKey() async {
    final doc = await _apiKeyDoc.get();
    if (doc.exists && doc.data() != null) {
      return (doc.data() as Map<String, dynamic>)['gemini'] as String?;
    }
    return null;
  }


  Future<void> savePlatformPrompt(String key, String prompt) async {
    await _promptsDoc.set({key: prompt}, SetOptions(merge: true));
  }

  Stream<Map<String, String>> streamPrompts() {
    return _promptsDoc.snapshots().map((snapshot) {
      if (!snapshot.exists || snapshot.data() == null) {
        return {};
      }
      final data = snapshot.data() as Map<String, dynamic>;
      return data.map((key, value) => MapEntry(key, value.toString()));
    });
  }
  // --- REFERENCE ASSETS Operations ---
  DocumentReference get _referenceAssetsDoc => _db
      .collection('users')
      .doc(userId)
      .collection('settings')
      .doc('reference_assets');

  Future<void> saveReferenceAssets(List<String> assets) async {
    await _referenceAssetsDoc.set({'urls': assets});
  }

  Stream<List<String>> streamReferenceAssets() {
    return _referenceAssetsDoc.snapshots().map((snapshot) {
      if (!snapshot.exists || snapshot.data() == null) return [];
      final data = snapshot.data() as Map<String, dynamic>;
      // Ensure we handle dynamic list correctly
      return List<String>.from(data['urls'] ?? []);
    });
  }

  // --- PLAYLIST Operations ---
  CollectionReference get _playlistsRef => _db
      .collection('users')
      .doc(userId)
      .collection('playlists');

  Future<void> addPlaylist(Playlist playlist) async {
    await _playlistsRef.doc(playlist.id).set(playlist.toJson());
  }

  Future<void> updatePlaylist(Playlist playlist) async {
    await _playlistsRef.doc(playlist.id).update(playlist.toJson());
  }

  Future<void> deletePlaylist(String id) async {
    await _playlistsRef.doc(id).delete();
  }

  Stream<List<Playlist>> streamPlaylists() {
    print("FIRESTORE: Starting streamPlaylists()...");
    return _playlistsRef.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return Playlist.fromJson(doc.data() as Map<String, dynamic>);
      }).toList();
    }).handleError((e) {
      print("FIRESTORE ERROR: streamPlaylists failed: $e");
      throw e;
    });
  }

  // ATOMIC BATCH: Update Playlist + Content Items
  Future<void> batchUpdatePlaylistAndContent(
      Playlist playlist, List<ContentItem> affectedItems) async {
    final batch = _db.batch();
    
    // 1. Update Playlist
    batch.update(_playlistsRef.doc(playlist.id), playlist.toJson());
    
    // 2. Update Affected Content Items
    for (final item in affectedItems) {
      batch.update(_contentRef.doc(item.id), item.toJson());
    }
    
    await batch.commit();
  }

  // ATOMIC BATCH: Delete Playlist + Clean Content
  Future<void> batchDeletePlaylistAndCleanContent(
      String playlistId, List<ContentItem> cleanedItems) async {
    final batch = _db.batch();
    
    // 1. Delete Playlist
    batch.delete(_playlistsRef.doc(playlistId));
    
    // 2. Update Cleaned Content Items
    for (final item in cleanedItems) {
      batch.update(_contentRef.doc(item.id), item.toJson());
    }
    
    await batch.commit();
  }
}
