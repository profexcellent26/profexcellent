import 'dart:typed_data';

import 'whiteboard_download_stub.dart'
    if (dart.library.html) 'whiteboard_download_web.dart' as dl;

Future<void> triggerBoardDownload(Uint8List bytes, String filename, String mimeType) =>
    dl.triggerBrowserDownload(bytes, filename, mimeType);
