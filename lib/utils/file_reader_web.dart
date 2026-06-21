import 'dart:typed_data';

Future<Uint8List?> readFileBytes(String path) async {
  // Web cannot read by path. Files must be loaded via FilePicker bytes.
  return null;
}
