import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

/// A destination is chosen by the user. No private app copy is treated as a
/// successful export. Android uses ACTION_CREATE_DOCUMENT through file_picker.
class BackupFileExporter {
  static int _lastStamp = 0;

  static String nextFileName({DateTime? now}) {
    final candidate = (now ?? DateTime.now()).toUtc().microsecondsSinceEpoch;
    _lastStamp = candidate > _lastStamp ? candidate : _lastStamp + 1;
    return 'trajectory-backup-$_lastStamp.json';
  }

  Future<Uri?> save(String json, String dialogTitle) {
    return FilePicker.saveFile(
      fileName: nextFileName(),
      bytes: Uint8List.fromList(utf8.encode(json)),
      mimeType: 'application/json',
      dialogTitle: dialogTitle,
    );
  }
}
