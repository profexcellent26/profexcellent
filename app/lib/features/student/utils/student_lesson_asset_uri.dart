import 'package:profexcellent/common/utils/constants.dart';

/// Resolves `/storage/...` paths against [Constants.profApiBase] (`…/api/` → site root).
Uri resolveStudentLessonAssetUri(String pathOrUrl) {
  final raw = pathOrUrl.trim();
  if (raw.isEmpty) {
    return Uri.parse(Constants.profApiBase);
  }
  final direct = Uri.tryParse(raw);
  if (direct != null &&
      direct.hasScheme &&
      direct.host.isNotEmpty &&
      direct.scheme != 'file') {
    return direct;
  }
  final base = Uri.parse(Constants.profApiBase);
  final rel = raw.startsWith('/') ? raw.substring(1) : raw;
  return base.resolve('../$rel');
}
