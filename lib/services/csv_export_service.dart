
import '../models.dart';
import 'package:csv/csv.dart';
import 'package:universal_html/html.dart' as html;
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'dart:io';

class CsvExportService {
  
  /// Generates a CSV string from a list of ContentItem objects
  String generateCsv(List<ContentItem> items) {
    if (items.isEmpty) return "";

    // 1. Define Headers
    List<dynamic> headers = [
      "Item ID",
      "Title (Main)", // The main title of the content item
      "Status",
      "Platform Type",
      "Global Schedule", // Added top-level schedule
      "Script Type",
      "Script / Prompt", // Renamed for clarity
      "Notes",
      "Shooting Checklist", // New
      "Editing Checklist",  // New
      "Live Checklist",     // New
      "Live Remarks",       // New
      "Created At",
      "Last Updated",
    ];

    // Add columns for each platform type dynamically
    for (var type in PlatformType.values) {
       final prefix = type.name.toUpperCase();
       headers.addAll([
         "$prefix Schedule",
         "$prefix Title",
         "$prefix Caption",
         "$prefix Tags",
         "$prefix Pinned",
         "$prefix Thumbnail",
         "$prefix Long Form Prompt",
         "$prefix Short Form Prompt",
         "$prefix Metadata Prompt",
       ]);
    }
    
    List<List<dynamic>> rows = [];
    rows.add(headers);

    // 2. Map Items to Rows
    for (var item in items) {
      List<dynamic> row = [
        item.id,
        item.title,
        item.status.name,
        item.platform.name,
        item.scheduledDate?.toIso8601String() ?? "",
        item.scriptType ?? "",
        item.script ?? "",
        item.notes ?? "",
        _formatMap(item.shootingChecklist),
        _formatMap(item.editingChecklist),
        _formatMap(item.liveChecklist),
        _formatMap(item.liveRemarks),
        item.id.split('_').length > 1 ? "" : "", 
        item.updatedAt.toIso8601String(),
      ];

      // Append Platform-Specific Data
      for (var type in PlatformType.values) {
        final meta = item.getMetadata(type);
        row.addAll([
          meta.scheduledDate?.toIso8601String() ?? "",
          meta.title,
          meta.caption,
          meta.tags,
          meta.pinnedComment,
          meta.thumbnailLocation,
          meta.longFormPrompt,
          meta.shortFormPrompt,
          meta.metadataPrompt,
        ]);
      }
      rows.add(row);
    }

    // 3. Convert to String
    return const ListToCsvConverter().convert(rows);
  }

  /// Triggers a download (Web) or File Save (Desktop/Mobile)
  Future<bool> downloadCsv(String csvData, String filename) async {
    final bom = '\uFEFF'; 
    final csvContent = bom + csvData;

    if (kIsWeb) {
      // Encode data for web download
      final bytes = utf8.encode(csvContent);
      final blob = html.Blob([bytes], 'text/csv;charset=utf-8');
      final url = html.Url.createObjectUrlFromBlob(blob);
      
      // Create hidden anchor element to trigger download
      final anchor = html.AnchorElement(href: url)
        ..setAttribute("download", filename)
        ..click();
        
      // Cleanup
      html.Url.revokeObjectUrl(url);
      return true;
    } else {
      // Desktop / Mobile
      try {
        final String? outputFile = await FilePicker.platform.saveFile(
          dialogTitle: 'Save CSV Export',
          fileName: filename,
          allowedExtensions: ['csv'],
          type: FileType.custom,
        );

        if (outputFile != null) {
          final File file = File(outputFile);
          await file.writeAsString(csvContent);
          return true;
        }
      } catch (e) {
        print("CSV Save Error: $e");
      }
      return false;
    }
  }

  String _formatMap(Map? map) {
    if (map == null || map.isEmpty) return "";
    return map.entries.map((e) => "${e.key}: ${e.value}").join("; ");
  }
}
