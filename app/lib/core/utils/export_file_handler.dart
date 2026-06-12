import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/export_v2_repository.dart';

class ExportFileHandler {
  static Future<void> saveOrShare(ExportFileResult file) async {
    final xFile = XFile.fromData(
      file.bytes,
      name: file.filename,
      mimeType: file.mimeType,
    );
    if (kIsWeb) {
      await Share.shareXFiles([xFile], text: file.filename);
      return;
    }
    final dir = await getApplicationDocumentsDirectory();
    final output = File('${dir.path}/${file.filename}');
    await output.writeAsBytes(file.bytes, flush: true);
    await Share.shareXFiles([XFile(output.path)], text: file.filename);
  }
}
