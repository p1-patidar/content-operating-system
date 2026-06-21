import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models.dart';

class PersistenceService {
  static const String KEY_CONTENT = 'pcos_content_items';
  static const String KEY_SELECTED_ACCOUNT = 'pcos_selected_account';
  static const String KEY_LAST_PLATFORM = 'pcos_last_platform';
  static const String KEY_LAST_TYPE = 'pcos_last_type';

  // --- Content Persistence ---

  static Future<void> saveContent(List<ContentItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    final String jsonString = jsonEncode(items.map((e) => e.toJson()).toList());
    await prefs.setString(KEY_CONTENT, jsonString);
    print("PERSISTENCE: Saved ${items.length} items.");
  }

  static Future<List<ContentItem>> loadContent() async {
    final prefs = await SharedPreferences.getInstance();
    final String? jsonString = prefs.getString(KEY_CONTENT);
    if (jsonString == null) return [];

    try {
      final List<dynamic> jsonList = jsonDecode(jsonString);
      return jsonList.map((e) => ContentItem.fromJson(e)).toList();
    } catch (e) {
      print("PERSISTENCE ERROR: Failed to load content: $e");
      return [];
    }
  }

  // --- State Persistence ---

  static Future<void> saveSelectedAccount(String accountId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(KEY_SELECTED_ACCOUNT, accountId);
  }

  static Future<String?> loadSelectedAccount() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(KEY_SELECTED_ACCOUNT);
  }

  static Future<void> saveQuickAddDefaults(PlatformType p, ContentType c) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(KEY_LAST_PLATFORM, p.index);
    await prefs.setInt(KEY_LAST_TYPE, c.index);
  }
  
  // --- Custom Script Types Persistence ---
  static const String KEY_CUSTOM_SCRIPT_TYPES = 'pcos_custom_script_types';

  static Future<void> saveCustomScriptType(String type) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> types = prefs.getStringList(KEY_CUSTOM_SCRIPT_TYPES) ?? [];
    if (!types.contains(type)) {
      types.add(type);
      await prefs.setStringList(KEY_CUSTOM_SCRIPT_TYPES, types);
    }
  }

  static Future<List<String>> loadCustomScriptTypes() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(KEY_CUSTOM_SCRIPT_TYPES) ?? [];
  }

  // --- Gemini API Key Persistence ---
  static const String KEY_GEMINI_API_KEY = 'pcos_gemini_api_key';

  static Future<void> saveApiKey(String apiKey) async {
    print("PERSISTENCE: Saving API key (last 4: ${apiKey.length > 4 ? apiKey.substring(apiKey.length - 4) : '****'})");
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(KEY_GEMINI_API_KEY, apiKey);
    print("PERSISTENCE: API key saved successfully.");
  }

  static Future<String?> loadApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(KEY_GEMINI_API_KEY);
  }

  static Future<Map<String, int>?> loadQuickAddDefaults() async {
    final prefs = await SharedPreferences.getInstance();
    final pIndex = prefs.getInt(KEY_LAST_PLATFORM);
    final cIndex = prefs.getInt(KEY_LAST_TYPE);
    
    if (pIndex != null && cIndex != null) {
      return {'platform': pIndex, 'type': cIndex};
    }
    return null;
  }
  
  // --- Platform AI Prompt Persistence ---
  static const String KEY_PLATFORM_PROMPTS = 'pcos_platform_prompts';
  
  /// Saves custom AI prompt for a specific platform
  static Future<void> savePlatformPrompt(String platform, String prompt) async {
    final prefs = await SharedPreferences.getInstance();
    final existing = await loadAllPlatformPrompts();
    existing[platform] = prompt;
    await prefs.setString(KEY_PLATFORM_PROMPTS, jsonEncode(existing));
  }
  
  /// Loads custom AI prompt for a specific platform
  static Future<String?> loadPlatformPrompt(String platform) async {
    final prompts = await loadAllPlatformPrompts();
    return prompts[platform];
  }
  
  /// Loads all saved platform prompts
  static Future<Map<String, String>> loadAllPlatformPrompts() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(KEY_PLATFORM_PROMPTS);
    if (jsonString == null) return {};
    return Map<String, String>.from(jsonDecode(jsonString));
  }

  // --- Bulk Prompt Persistence ---
  static const String KEY_BULK_PROMPT = 'pcos_bulk_prompt';

  static Future<void> saveBulkPrompt(String prompt) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(KEY_BULK_PROMPT, prompt);
  }

  static Future<String?> loadBulkPrompt() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(KEY_BULK_PROMPT);
  }
  // --- Script Prompt Persistence ---
  static const String KEY_SCRIPT_PROMPT = 'pcos_script_prompt';

  static Future<void> saveScriptPrompt(String prompt) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(KEY_SCRIPT_PROMPT, prompt);
  }

  static Future<String?> loadScriptPrompt() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(KEY_SCRIPT_PROMPT);
  }

  // --- Reference Assets Persistence ---
  static const String KEY_REFERENCE_ASSETS = 'pcos_reference_assets';

  static Future<void> saveReferenceAssets(List<String> paths) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(KEY_REFERENCE_ASSETS, paths);
  }

  static Future<List<String>> loadReferenceAssets() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(KEY_REFERENCE_ASSETS) ?? [];
  }
}
