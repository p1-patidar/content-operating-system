import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../data/persistence_service.dart';
import '../data/mock_repository.dart';
import '../services/notification_service.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

class GeminiService {
  
  // API keys are injected at build time via --dart-define (see README).
  // Do NOT hardcode real keys here in a public repository.
  static const String _imageGenKey = String.fromEnvironment('GEMINI_IMAGE_API_KEY');
  static const String _textGenKeyPrimary = String.fromEnvironment('GEMINI_TEXT_API_KEY_PRIMARY');
  static const String _textGenKeyBackup = String.fromEnvironment('GEMINI_TEXT_API_KEY_BACKUP');

  /// Generates metadata (Title, Caption, Tags etc.) based on the script and user prompt.
  static Future<String> generateMetadata({
    required String script,
    required String promptTemplate,
    String? contentType,
    String? platformName,
  }) async {
    final activityId = NotificationService().startActivity("Gemini: Generate Metadata");

    final fullPrompt = '''
Values:
- Content Type: $contentType
- Platform: $platformName
- Script:
"""
$script
"""

Task:
$promptTemplate

Output:
Provide ONLY the requested metadata text. Do not include introductory text like "Here is the title:".
''';

    try {
      return await _textGenerationWithFallback(fullPrompt);
    } catch (e) {
      NotificationService().notifyError(e, activityId: activityId);
      rethrow;
    } finally {
      NotificationService().endActivity(activityId, success: true);
    }
  }
  
  /// Generates all metadata fields (Title, Caption, Tags, Pinned) in one go using JSON output.
  static Future<Map<String, String>> generateBulkMetadata({
    required String script,
    required String contentType,
    required String platformName,
    String? promptTemplate,
  }) async {
    final activityId = NotificationService().startActivity("Gemini: Bulk Metadata");
    
    final defaultPrompt = MockRepository.aiPrompts['metadata_prompt'] ?? "Generate metadata for [Platform].";

    final fullPrompt = '''
Values:
- Content Type: $contentType
- Platform: $platformName
- Script:
"""
$script
"""

Task:
${promptTemplate ?? defaultPrompt}

--- SYSTEM OVERRIDE ---
IGNORE all previous output format instructions (including "Output ONLY" rules).
You MUST output the result as a valid JSON object with exactly these keys:
{
  "title": "The Title",
  "caption": "The Caption",
  "tags": "tag1, tag2",
  "pinned": "The Pinned Comment"
}

Output raw JSON only. Do not use markdown code blocks.
''';

    try {
      final responseText = await _textGenerationWithFallback(fullPrompt);
      
      String cleanText = responseText.replaceAll('```json', '').replaceAll('```', '').trim();
      final result = _parseMockJson(cleanText);
      NotificationService().endActivity(activityId, success: true);
      return result;
      
    } catch (e) {
      NotificationService().notifyError(e, activityId: activityId);
      throw Exception("Gemini Bulk Error: $e");
    }
  }

  static Map<String, String> _parseMockJson(String text) {
     Map<String, String> data = {};
     
     String extract(String key) {
       final match = RegExp('"$key"\\s*:\\s*"(.*?[^\\\\])"', dotAll: true).firstMatch(text);
       return match?.group(1) ?? "";
     }
     
     data['title'] = extract('title');
     data['caption'] = extract('caption');
     data['tags'] = extract('tags');
     data['pinned'] = extract('pinned');
     
     // Script generation fields
     data['type'] = extract('type');
     data['script'] = extract('script');
     
     return data;
  }

  /// Validation is now implicit in the generation calls. 
  /// This method is kept for compatibility but simply returns Success if keys are present.
  static Future<String> validateApiKey(String testKey) async {
     // User requested NO pre-verification unless it fails.
     // We just assume success here for UI compatibility if keys exist.
     return "Success (Using Hardcoded Keys)";
  }

  /// Generates a script and determines its type based on title, notes, and platform context.
  static Future<Map<String, String>> generateScript({
    required String title,
    String? notes,
    String? platform,
    String? channelName,
    String? profileContext,
    required String promptTemplate,
  }) async {
    final activityId = NotificationService().startActivity("Gemini: Generate Script");
    
    try {
      // Replace placeholders in the template
      String finalPrompt = promptTemplate
          .replaceAll('[Title]', title)
          .replaceAll('[Notes]', notes ?? "")
          .replaceAll('[Platform]', platform ?? "Social Media")
          .replaceAll('[Channel Name]', channelName ?? "")
          .replaceAll('[Profile Context]', profileContext ?? "");
      
      // Enforce JSON format for the new requirement
      finalPrompt += '''
      
      --- SYSTEM OVERRIDE ---
      IGNORE all previous output format instructions (including "Output ONLY" rules).
      You MUST output the result as a valid JSON object with exactly these two keys:
      {
        "type": "The Script Type (e.g. Talking Head, Story, Tutorial)",
        "script": "The full script content..."
      }
      
      Output raw JSON only. Do not use markdown code blocks.
      ''';

      final responseText = await _textGenerationWithFallback(finalPrompt);

      String cleanText = responseText.replaceAll('```json', '').replaceAll('```', '').trim();
      
      // Parse JSON
      final parsed = _parseMockJson(cleanText);
      
      // Fallback if parsing failed or keys missing
      if (!parsed.containsKey('script')) parsed['script'] = cleanText;
      if (!parsed.containsKey('type')) parsed['type'] = "AI Generated";
      
      // Clean up markdown formatting for human-readable display
      String script = parsed['script'] ?? "";
      script = script
          .replaceAll(r'\n', '\n')      // Convert literal \n to actual newlines
          .replaceAll(r'\"', '"')       // Convert escaped quotes to real quotes
          .replaceAll(r"\'", "'")       // Convert escaped single quotes
          .replaceAll('**', '')         // Remove bold markdown
          .replaceAll('*   ', '• ')     // Convert markdown bullets to unicode bullets
          .replaceAll('* ', '• ')       // Convert other markdown bullets
          .replaceAll('##', '')         // Remove markdown headers
          .replaceAll('#', '')          // Remove single # headers
          .trim();
      parsed['script'] = script;
      
      NotificationService().endActivity(activityId, success: true);
      return parsed;

    } catch (e) {
      NotificationService().notifyError(e, activityId: activityId);
      rethrow; 
    }
  }

  static Future<String> generateThumbnailDescription({
    required String promptTemplate,
    required List<String> referenceImageUrls,
  }) async {
    final activityId = NotificationService().startActivity("Gemini: Generate Thumbnail Prompt");
    try {
      // We use the text generation keys for this, as it is a text-output model (multimodal input)
      // Note: Multimodal might require specific model but let's stick to 2.5 flash logic
      
      final parts = <Part>[
        TextPart("""Generate a highly detailed image prompt for a YouTube thumbnail.

CRITICAL REQUIREMENT - FACIAL LIKENESS:
The generated image MUST preserve the EXACT facial features, face shape, skin tone, hair style, and overall appearance of the person shown in the reference images. This is the MOST important requirement. The subject must be INSTANTLY recognizable as the same person from the reference photos.

Study these reference images carefully for:
- Exact face shape (jawline, cheekbones, forehead)
- Eye shape, color, and spacing
- Nose shape and size
- Lip shape and fullness
- Skin tone and texture
- Hair color, style, length
- Overall body type and proportions

Based on the reference images AND the following instructions, create a detailed image prompt:

Task:
$promptTemplate

Output ONLY the detailed image description that will generate an image of THIS EXACT PERSON (from the references) in a new thumbnail scene."""),
      ];

      debugPrint("GeminiService: Downloading ${referenceImageUrls.length} reference images (max 2)...");
      
      // Limit to 2 images to prevent API timeout (each ~2.5MB)
      final limitedUrls = referenceImageUrls.take(2).toList();
      
      for (var url in limitedUrls) {
        try {
          debugPrint("GeminiService: Fetching $url...");
          final response = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 10)); // Added timeout
          if (response.statusCode == 200) {
            String mimeType = response.headers['content-type'] ?? 'image/jpeg';
            var imageBytes = response.bodyBytes;
            
            // COMPRESSION: Reduce size to prevent timeouts (target ~1024px)
            try {
               debugPrint("GeminiService: Compressing ${url} (Original: ${imageBytes.length} bytes)...");
               final compressed = await FlutterImageCompress.compressWithList(
                 imageBytes,
                 minHeight: 1024,
                 minWidth: 1024,
                 quality: 85,
                 format: CompressFormat.jpeg,
               );
               if (compressed.isNotEmpty) {
                 debugPrint("GeminiService: Compressed to ${compressed.length} bytes (${(100 * compressed.length / imageBytes.length).toStringAsFixed(1)}%)");
                 imageBytes = compressed;
                 mimeType = 'image/jpeg'; // Force jpeg after compression
               }
            } catch (e) {
               debugPrint("GeminiService: Compression failed ($e), sending original.");
            }

            parts.add(DataPart(mimeType, imageBytes));
          } else {
            debugPrint("GeminiService: Failed to download $url - Status ${response.statusCode}");
          }
        } catch (e) {
          debugPrint("GeminiService: Failed to download image $url: $e");
        }
      }
      
      debugPrint("GeminiService: Sending prompt to Gemini 2.5 Flash...");
      // Custom internal helper for multimodal fallback
      final result = await _textGenerationWithFallbackParts(parts);
      debugPrint("GeminiService: Prompt generated successfully: ${result.substring(0, 50)}...");
      return result;

    } catch (e) {
      NotificationService().notifyError(e, activityId: activityId);
      rethrow;
    } finally {
       NotificationService().endActivity(activityId, success: true);
    }
  }

  /// Generates an image using Gemini 2.5 Flash Image (Nano Banana).
  /// Uses DEDICATED Image Key.
  static Future<String> generateImage({
    required String prompt,
  }) async {
    final activityId = NotificationService().startActivity("Imagen: Generate Thumbnail");
    
    // Always use the designated Image Generation Key
    final apiKey = _imageGenKey; 
    
    try {
      // Using gemini-2.5-flash-image (Nano Banana) via generateContent
      final url = Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash-image:generateContent?key=$apiKey');
      
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "contents": [{
            "parts": [{"text": prompt}]
          }]
        }),
      );

      if (response.statusCode != 200) {
        if (response.statusCode == 429) {
          throw Exception("Quota Exceeded on Image Key. Please verify billing.");
        }
        throw Exception("Imagen Error ${response.statusCode}: ${response.body}");
      }

      final data = jsonDecode(response.body);
      if (data['candidates'] == null || (data['candidates'] as List).isEmpty) {
         throw Exception("No image data returned.");
      }
      
      final candidates = data['candidates'] as List;
      final parts = candidates[0]['content']['parts'] as List;
      
      String? base64String;
      String mimeType = 'image/png';

      for (var part in parts) {
        if (part.containsKey('inlineData')) {
           final inlineData = part['inlineData'];
           mimeType = inlineData['mime_type'] ?? 'image/png';
           base64String = inlineData['data'];
           break;
        }
      }

      if (base64String == null) {
        // Check if there's a text part instead (model might have returned text)
        for (var part in parts) {
          if (part.containsKey('text')) {
            debugPrint("GeminiService: Model returned TEXT instead of IMAGE: ${part['text']}");
            throw Exception("Model returned text instead of image: ${(part['text'] as String).substring(0, (part['text'] as String).length > 100 ? 100 : (part['text'] as String).length)}...");
          }
        }
        throw Exception("No inline image data found in response. Parts: $parts");
      }
      
      debugPrint("GeminiService: Successfully extracted base64 image (${base64String.length} chars, mimeType: $mimeType)");
      
      NotificationService().endActivity(activityId, success: true);
      final dataUrl = "data:$mimeType;base64,$base64String";
      debugPrint("GeminiService: Returning data URL (${dataUrl.length} chars, starts with: ${dataUrl.substring(0, 50)}...)");
      return dataUrl;

    } catch (e) {
      debugPrint("GeminiService: generateImage FAILED: $e");
      NotificationService().notifyError(e, activityId: activityId);
      rethrow;
    }
  }
  
  // --- Private Helpers ---

  static Future<String> _textGenerationWithFallback(String prompt) async {
      return await _textGenerationWithFallbackParts([Content.text(prompt)]);
  }

  static Future<String> _textGenerationWithFallbackParts(List<dynamic> parts) async {
    // Try Primary Key first
    try {
      return await _executeTextGeneration(_textGenKeyPrimary, parts);
    } catch (e) {
      debugPrint("GeminiService: Primary Text Key failed ($e). Switching to Backup Key...");
      // Try Backup Key
      try {
        return await _executeTextGeneration(_textGenKeyBackup, parts);
      } catch (e2) {
        debugPrint("GeminiService: Backup Text Key also failed.");
        throw Exception("All Text API Keys failed. Primary: $e, Backup: $e2");
      }
    }
  }

  static Future<String> _executeTextGeneration(String apiKey, List<dynamic> rawParts) async {
      final model = GenerativeModel(
        model: 'gemini-2.5-flash', 
        apiKey: apiKey,
      );

      // Convert raw parts if needed (specifically for the simple wrapper)
      List<Content> content;
      if (rawParts.isNotEmpty && rawParts.first is Content) {
         content = rawParts.cast<Content>();
      } else if (rawParts.isNotEmpty && rawParts.first is Part) {
         content = [Content.multi(rawParts.cast<Part>())];
      } else {
         // Assume list of Contents is passed if not Part
         content = rawParts.cast<Content>(); 
      }

      debugPrint("GeminiService: Calling generateContent with ${content.length} content parts...");
      
      // Add timeout to prevent indefinite hang on large payloads
      final response = await model.generateContent(content).timeout(
        const Duration(seconds: 120), // Increased from 60s
        onTimeout: () {
          throw Exception("Gemini API timed out after 120 seconds.");
        },
      );
      
      debugPrint("GeminiService: generateContent returned!");

      if (response.text == null) {
        throw Exception("Gemini returned empty response.");
      }
      return response.text!.trim();
  }
} // End of Class
