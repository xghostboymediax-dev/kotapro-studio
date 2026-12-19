import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

class PickedBytes {
  const PickedBytes({
    required this.bytes,
    this.name,
    this.path,
  });

  final Uint8List bytes;
  final String? name;
  final String? path;
}

class FileGateway {
  Future<Uint8List?> pickBytes({List<String>? extensions}) async {
    final picked = await pickFile(extensions: extensions);
    return picked?.bytes;
  }

  Future<PickedBytes?> pickFile({List<String>? extensions}) async {
    final result = await FilePicker.platform.pickFiles(
      type: extensions == null ? FileType.any : FileType.custom,
      allowedExtensions: extensions,
      withData: true,
    );
    if (result == null || result.files.isEmpty) {
      return null;
    }
    final file = result.files.first;
    Uint8List? bytes = file.bytes;
    if (bytes == null && file.path != null) {
      bytes = await File(file.path!).readAsBytes();
    }
    if (bytes == null) {
      return null;
    }
    return PickedBytes(bytes: bytes, name: file.name, path: file.path);
  }

  Future<String?> saveBytes({
    required Uint8List bytes,
    required String suggestedName,
    List<String>? extensions,
  }) async {
    try {
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'Save $suggestedName',
        fileName: suggestedName,
        type: extensions == null ? FileType.any : FileType.custom,
        allowedExtensions: extensions,
        bytes: bytes,
      );
      if (path != null) {
        final file = File(path);
        if (!await file.exists() || (await file.length()) == 0) {
          await file.writeAsBytes(bytes, flush: true);
        }
        return path;
      }
    } catch (_) {
      // Fall through to documents directory.
    }
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/$suggestedName');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }
}

class MemoryFileGateway extends FileGateway {
  Uint8List? nextPick;
  String? nextName;
  Uint8List? lastSaved;
  String? lastName;

  @override
  Future<Uint8List?> pickBytes({List<String>? extensions}) async => nextPick;

  @override
  Future<PickedBytes?> pickFile({List<String>? extensions}) async {
    if (nextPick == null) {
      return null;
    }
    return PickedBytes(bytes: nextPick!, name: nextName);
  }

  @override
  Future<String?> saveBytes({
    required Uint8List bytes,
    required String suggestedName,
    List<String>? extensions,
  }) async {
    lastSaved = bytes;
    lastName = suggestedName;
    return suggestedName;
  }
}
