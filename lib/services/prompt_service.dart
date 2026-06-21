import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/foundation.dart';

class PromptService {
  static const String _basePath = 'assets/prompts';

  /// Mappings for prompt file names
  static const Map<String, String> _fileMap = {
    // Script
    'script_prompt': 'script_prompt.txt',
    
    // YouTube
    'YouTube_metadata': 'youtube_metadata.txt',
    'YouTube_longform': 'youtube_longform.txt',
    'YouTube_thumbnail_shorts': 'youtube_thumbnail_shorts.txt',
    'YouTube_thumbnail_long': 'youtube_thumbnail_long.txt',
    
    // Instagram
    'Instagram_metadata': 'instagram_metadata.txt',
    'Instagram_longform': 'instagram_longform.txt',
    'Instagram_thumbnail_shorts': 'instagram_thumbnail_shorts.txt',
    'Instagram_thumbnail_long': 'instagram_thumbnail_long.txt',
    
    // X
    'X_metadata': 'x_metadata.txt',
    'X_longform': 'x_longform.txt',
    'X_thumbnail_shorts': 'x_thumbnail_shorts.txt',
    'X_thumbnail_long': 'x_thumbnail_long.txt',
    
    // LinkedIn
    'LinkedIn_metadata': 'linkedin_metadata.txt',
    'LinkedIn_longform': 'linkedin_longform.txt',
    'LinkedIn_thumbnail_shorts': 'linkedin_thumbnail_shorts.txt',
    'LinkedIn_thumbnail_long': 'linkedin_thumbnail_long.txt',
    
    // Generic Defaults
    'metadata_prompt': 'metadata_prompt.txt',
    'thumbnail_prompt_shorts': 'thumbnail_prompt_shorts.txt',
    'thumbnail_prompt_long': 'thumbnail_prompt_long.txt',
    'caption_prompt': 'caption_prompt.txt',
    'tags_prompt': 'tags_prompt.txt',
    'pinned_prompt': 'pinned_prompt.txt',
    
    // Missing Keys
    'title_prompt': 'title_prompt.txt',
    'thumbnail_prompt': 'thumbnail_prompt.txt',
    'Instagram_thumbnail': 'instagram_thumbnail.txt',
    'LinkedIn_thumbnail': 'linkedin_thumbnail.txt',
    'X_thumbnail': 'x_thumbnail.txt',
  };

  /// Loads a specific prompt from assets by key (e.g. 'YouTube_metadata')
  static Future<String?> loadPrompt(String key) async {
    try {
      final fileName = _fileMap[key];
      if (fileName == null) {
        debugPrint("PromptService: No file mapped for key '$key'");
        return null;
      }
      
      final content = await rootBundle.loadString('$_basePath/$fileName');
      return content.trim();
    } catch (e) {
      debugPrint("PromptService: Failed to load prompt '$key': $e");
      return null;
    }
  }

  /// Loads all mapped prompts into a Map
  static Future<Map<String, String>> loadAllPrompts() async {
    final Map<String, String> prompts = {};
    
    for (var key in _fileMap.keys) {
      final content = await loadPrompt(key);
      if (content != null) {
        prompts[key] = content;
      }
    }
    return prompts;
  }
}
