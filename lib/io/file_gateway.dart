import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

class FileGateway {
  Future<Uint8List?> pickBytes({List<String>? extensions}) async {
    final result = await FilePicker.platform.pickFiles(
      type: extensions == null ? FileType.any : FileType.custom,
      allowedExtensions: extensions,
      withData: true,
    );
    if (result == null || result.files.isEmpty) {
      return null;
    }
    final file = result.files.first;
    if (file.bytes != null) {
      return file.bytes;
    }
    if (file.path != null) {
      return File(file.path!).readAsBytes();
    }
    return null;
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
  Uint8List? lastSaved;
  String? lastName;

  @override
  Future<Uint8List?> pickBytes({List<String>? extensions}) async => nextPick;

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
