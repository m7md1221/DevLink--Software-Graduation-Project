import 'package:file_picker/file_picker.dart' as fp;
import 'package:file_selector/file_selector.dart' as fs;
import 'package:flutter/foundation.dart';

/// A file the user chose, read into memory (documents are at most a few MB).
class PickedFile {
  final String name;
  final Uint8List bytes;
  const PickedFile(this.name, this.bytes);
}

/// Android and iOS use the system picker (`file_picker`); web and desktop keep `file_selector`.
bool get usesSystemFilePicker => !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

/// Lets the user choose one file with one of [extensions]; null when they cancel.
Future<PickedFile?> pickDocument({required String label, required List<String> extensions}) async {
  if (usesSystemFilePicker) {
    final file = await fp.FilePicker.pickFile(type: fp.FileType.custom, allowedExtensions: extensions);
    if (file == null) return null;
    return PickedFile(file.name, await file.readAsBytes());
  }
  final file = await fs.openFile(acceptedTypeGroups: [fs.XTypeGroup(label: label, extensions: extensions)]);
  if (file == null) return null;
  return PickedFile(file.name, await file.readAsBytes());
}

/// Saves downloaded bytes where the user chooses (Android's "Save as" dialog). True when saved.
Future<bool> saveDownloaded(String fileName, Uint8List bytes, {String mimeType = 'application/octet-stream'}) async {
  final where = await fp.FilePicker.saveFile(fileName: fileName, bytes: bytes, mimeType: mimeType);
  return where != null;
}
