import 'dart:io' show File;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/features/student/models/student_lesson_detail_model.dart';
import 'package:profexcellent/features/student/services/student_lessons_service.dart';
import 'package:profexcellent/features/student/widgets/student_subject_colors.dart';
import 'package:profexcellent/locator.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

const Color _kBrandPurple = Color(0xFF534AB7);
const Color _kBg = Color(0xFFF5F4F8);

/// Full lesson viewer (`/student/lessons/:id`).
class StudentLessonDetailScreen extends StatefulWidget {
  const StudentLessonDetailScreen({super.key, required this.lessonId});

  final int lessonId;

  @override
  State<StudentLessonDetailScreen> createState() =>
      _StudentLessonDetailScreenState();
}

class _StudentLessonDetailScreenState extends State<StudentLessonDetailScreen> {
  final _service = locator<StudentLessonsService>();
  StudentLessonDetailModel? _detail;
  bool _loading = true;
  Object? _error;
  bool _markBusy = false;

  @override
  void initState() {
    super.initState();
    if (widget.lessonId <= 0) {
      _loading = false;
      _error = 'invalid_id';
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final d = await _service.getLessonDetail(widget.lessonId);
      if (mounted) {
        setState(() {
          _detail = d;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _loading = false;
        });
      }
    }
  }

  Future<void> _markRead() async {
    if (_detail == null || _detail!.isRead || _markBusy) return;
    setState(() => _markBusy = true);
    try {
      await _service.markAsRead(widget.lessonId);
      if (mounted) {
        setState(() {
          _detail = _detail!.copyWith(isRead: true);
          _markBusy = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _markBusy = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not mark as read')),
        );
      }
    }
  }

  String _formatBytes(int bytes) {
    if (bytes <= 0) return '';
    const u = ['B', 'KB', 'MB', 'GB'];
    double v = bytes.toDouble();
    var i = 0;
    while (v >= 1024 && i < u.length - 1) {
      v /= 1024;
      i++;
    }
    return '${v.toStringAsFixed(i == 0 ? 0 : 1)} ${u[i]}';
  }

  Future<void> _openAttachment(StudentLessonAttachmentModel a) async {
    final uri = a.resolvedUri();
    final type = a.type.toLowerCase();
    if (type == 'pdf') {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (_) => _LessonPdfScreen(uri: uri, title: a.name),
        ),
      );
      return;
    }
    if (type == 'video') {
      if (kIsWeb) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Video playback is not available on web')),
        );
        return;
      }
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (_) => _LessonVideoScreen(uri: uri, title: a.name),
        ),
      );
      return;
    }
    await _downloadFile(a, uri);
  }

  Future<void> _downloadFile(
      StudentLessonAttachmentModel a, Uri uri) async {
    if (kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Download is only supported on mobile')),
      );
      return;
    }

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final dio = locator<ProfSchoolApiClient>().dio;
      final res = await dio.get<List<int>>(
        uri.toString(),
        options: Options(responseType: ResponseType.bytes),
      );
      final bytes = res.data;
      if (bytes == null) throw StateError('empty_body');

      final dir = await getApplicationDocumentsDirectory();
      final safe =
          a.name.replaceAll(RegExp(r'[^a-zA-Z0-9._\-]'), '_').trim();
      final name = safe.isEmpty ? 'download' : safe;
      final path = '${dir.path}/$name';
      await File(path).writeAsBytes(bytes);

      if (mounted) Navigator.of(context).pop();
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Saved: $name')),
      );
      await OpenFile.open(path);
    } catch (_) {
      if (mounted) Navigator.of(context).pop();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Download failed')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.lessonId <= 0) {
      return Scaffold(
        appBar: AppBar(title: const Text('Lesson')),
        body: const Center(child: Text('Invalid lesson')),
      );
    }

    if (_loading) {
      return Scaffold(
        backgroundColor: _kBg,
        appBar: AppBar(title: const Text('Lesson')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null || _detail == null) {
      return Scaffold(
        backgroundColor: _kBg,
        appBar: AppBar(title: const Text('Lesson')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.cloud_off_outlined, size: 48),
              const SizedBox(height: 12),
              const Text('Could not load lesson'),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _load,
                style: FilledButton.styleFrom(backgroundColor: _kBrandPurple),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final d = _detail!;
    final badgeColor = studentSubjectStripColor(d.colorIndex);
    final dateStr = d.date;

    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        title: Text(
          d.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
              onPressed: d.isRead || _markBusy ? null : _markRead,
              style: FilledButton.styleFrom(
                backgroundColor:
                    d.isRead ? Colors.grey.shade400 : _kBrandPurple,
              ),
              child: Text(
                d.isRead ? 'Read ✓' : 'Mark as read',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: badgeColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            d.subject.isNotEmpty ? d.subject : 'Subject',
                            style: TextStyle(
                              color: badgeColor,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        if (d.groupName.isNotEmpty)
                          Text(
                            d.groupName,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade700,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      d.title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      [
                        if (d.teacherName.isNotEmpty) d.teacherName,
                        if (dateStr.isNotEmpty) dateStr,
                      ].join(' · '),
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'About this lesson',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    d.description.trim().isEmpty
                        ? 'No description.'
                        : d.description,
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.45,
                      color: Colors.grey.shade800,
                    ),
                  ),
                ],
              ),
            ),
            if (d.attachments.isNotEmpty) ...[
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    const Text(
                      'Attachments',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${d.attachments.length}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              ...d.attachments.map((a) {
                final type = a.type.toLowerCase();
                IconData icon;
                Color ic;
                if (type == 'pdf') {
                  icon = Icons.picture_as_pdf_rounded;
                  ic = Colors.red.shade700;
                } else if (type == 'video') {
                  icon = Icons.play_circle_fill_rounded;
                  ic = Colors.blue.shade700;
                } else {
                  icon = Icons.insert_drive_file_outlined;
                  ic = Colors.grey.shade600;
                }
                final sizeLabel =
                    a.size > 0 ? _formatBytes(a.size) : '';

                return Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => _openAttachment(a),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 12),
                        child: Row(
                          children: [
                            Icon(icon, color: ic, size: 28),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    a.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  if (sizeLabel.isNotEmpty)
                                    Text(
                                      sizeLabel,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Icon(Icons.chevron_right,
                                color: Colors.grey.shade400),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }
}

class _LessonPdfScreen extends StatelessWidget {
  const _LessonPdfScreen({required this.uri, required this.title});

  final Uri uri;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      body: SfPdfViewer.network(uri.toString()),
    );
  }
}

class _LessonVideoScreen extends StatefulWidget {
  const _LessonVideoScreen({required this.uri, required this.title});

  final Uri uri;
  final String title;

  @override
  State<_LessonVideoScreen> createState() => _LessonVideoScreenState();
}

class _LessonVideoScreenState extends State<_LessonVideoScreen> {
  late final Player _player = Player();
  late final VideoController _controller = VideoController(_player);

  @override
  void initState() {
    super.initState();
    _player.open(Media(widget.uri.toString()));
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: Center(
        child: Video(
          controller: _controller,
          controls: AdaptiveVideoControls,
        ),
      ),
    );
  }
}
