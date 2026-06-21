import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:uuid/uuid.dart';

import '../services/notification_service.dart';

class StorageService {
  static final FirebaseStorage _storage = FirebaseStorage.instance;
  static const _uuid = Uuid();

  /// Uploads a file (bytes or path) to Firebase Storage and returns the download URL.
  /// Uses [bytes] for Web and [path] for Desktop (though bytes work for both if available).
  static Future<String?> uploadReferenceAsset(PlatformFile file) async {
    final activityId = NotificationService().startActivity("Upload: ${file.name}");
    try {
      final String fileName = "${_uuid.v4()}_${file.name}";
      final Reference ref = _storage.ref().child('reference_assets').child(fileName);
      
      UploadTask task;
      
      if (file.bytes != null) {
        // Web or Small Files
        Uint8List uploadingData = file.bytes!;
        
        // COMPRESSION LOGIC
        try {
          final compressed = await FlutterImageCompress.compressWithList(
             uploadingData,
             minHeight: 1200, // Max dimension
             minWidth: 1200,
             quality: 80, 
             format: CompressFormat.jpeg,
          );
          if (compressed.isNotEmpty) { // Safety check
             debugPrint("Storage: Compressed ${file.size} -> ${compressed.length} bytes");
             uploadingData = compressed;
          }
        } catch (e) {
           debugPrint("Storage: Compression warning: $e");
        }
        
        task = ref.putData(uploadingData, SettableMetadata(contentType: 'image/jpeg')); // Assume image
      } else if (file.path != null) {
        // Desktop Upload (Native)
        final javaFile = File(file.path!);
        task = ref.putFile(javaFile, SettableMetadata(contentType: 'image/jpeg'));
      } else {
        NotificationService().notifyError("No file data found.", activityId: activityId);
        return null;
      }

      final snapshot = await task;
      final url = await snapshot.ref.getDownloadURL();
      
      NotificationService().endActivity(activityId, success: true);
      return url;
    } catch (e) {
      debugPrint("StorageService: Error uploading asset: $e");
      NotificationService().notifyError(e, activityId: activityId);
      return null;
    }
  }

  /// Uploads raw data to a specific path
  static Future<String?> uploadData(String path, Uint8List data, {String contentType = 'image/png'}) async {
    final activityId = NotificationService().startActivity("Upload: Data");
    try {
      final Reference ref = _storage.ref().child(path);
      final task = ref.putData(data, SettableMetadata(contentType: contentType));
      
      final snapshot = await task;
      final url = await snapshot.ref.getDownloadURL();
      
      NotificationService().endActivity(activityId, success: true);
      return url;
    } catch (e) {
      debugPrint("StorageService: Error uploading data: $e");
      NotificationService().notifyError(e, activityId: activityId);
      return null; // Don't block, just return null
    }
  }

  /// Uploads base64 string directly (Safer for Web)
  static Future<String?> uploadBase64(String path, String base64String) async {
    final activityId = NotificationService().startActivity("Upload: Base64");
    try {
      final Reference ref = _storage.ref().child(path);
      
      String cleanString = base64String;
      if (base64String.contains(',')) {
        cleanString = base64String.split(',').last;
      }
      
      // Use putString with Base64 format - robust for web
      final task = ref.putString(
        cleanString, 
        format: PutStringFormat.base64, 
        metadata: SettableMetadata(contentType: 'image/png')
      );
      
      final snapshot = await task;
      final url = await snapshot.ref.getDownloadURL();
      
      NotificationService().endActivity(activityId, success: true);
      return url;
    } catch (e) {
      debugPrint("StorageService: Error uploading base64: $e");
      NotificationService().notifyError(e, activityId: activityId);
      return null;
    }
  }
}
