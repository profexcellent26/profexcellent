/// Bound by [WhiteboardWidget] so the live workspace can trigger exports from the top bar.
class WhiteboardHostController {
  Future<void> Function()? _png;
  Future<void> Function()? _pdf;
  Future<void> Function()? _share;

  void bind({
    required Future<void> Function() exportCurrentPagePng,
    required Future<void> Function() exportAllPagesPdf,
    required Future<void> Function() shareWithStudents,
  }) {
    _png = exportCurrentPagePng;
    _pdf = exportAllPagesPdf;
    _share = shareWithStudents;
  }

  void unbind() {
    _png = null;
    _pdf = null;
    _share = null;
  }

  Future<void> exportCurrentPagePng() async => _png?.call();

  Future<void> exportAllPagesPdf() async => _pdf?.call();

  Future<void> shareWithStudents() async => _share?.call();
}
