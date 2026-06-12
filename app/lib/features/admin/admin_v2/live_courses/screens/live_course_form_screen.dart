import 'dart:io' show File;

import 'package:easy_localization/easy_localization.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/network/prof_school_api_parse.dart';
import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/features/admin/admin_v2/live_courses/providers/live_course_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_breadcrumb.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_page_header.dart';
import 'package:profexcellent/locator.dart';

class LiveCourseFormScreen extends StatefulWidget {
  const LiveCourseFormScreen({super.key, this.courseId});
  final String? courseId;

  @override
  State<LiveCourseFormScreen> createState() => _LiveCourseFormScreenState();
}

class _LiveCourseFormScreenState extends State<LiveCourseFormScreen> {
  final _titreFr = TextEditingController();
  final _description = TextEditingController();
  final _streamKey = TextEditingController();
  final _playbackUrl = TextEditingController();
  final _maxP = TextEditingController(text: '100');

  /// Dates conservées depuis l’API en édition (plus affichées dans le formulaire).
  String _persistedStartDate = '';
  String _persistedEndDate = '';
  int? _teacherId;
  int? _niveauId;
  int? _matiereId;
  List<Map<String, dynamic>> _enseignants = [];
  List<Map<String, dynamic>> _niveaux = [];
  List<Map<String, dynamic>> _matieres = [];
  String? _thumbLocal;
  String? _thumbUrl;
  String _status = 'OFFLINE';
  bool _loading = true;

  static const _defaultRtmpUrl = String.fromEnvironment(
    'LIVE_RTMP_URL',
    defaultValue: 'rtmp://yourdomain.com/live',
  );

  bool get _edit => widget.courseId != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _titreFr.dispose();
    _description.dispose();
    _streamKey.dispose();
    _playbackUrl.dispose();
    _maxP.dispose();
    super.dispose();
  }

  void _syncPlaybackFromKey() {
    final key = _streamKey.text.trim();
    if (key.isEmpty) {
      _playbackUrl.text = '';
      return;
    }
    _playbackUrl.text = '/hls/$key.m3u8';
  }

  void _regenerateStreamKey() {
    final seed = DateTime.now().millisecondsSinceEpoch;
    _streamKey.text = 'course_$seed';
    _syncPlaybackFromKey();
  }

  Future<void> _copyToClipboard(String value) async {
    if (value.trim().isEmpty) return;
    await Clipboard.setData(ClipboardData(text: value.trim()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('live.form.copied'.tr())),
    );
  }

  Future<void> _load() async {
    final api = locator<ProfSchoolApiClient>();
    try {
      final ens =
          await api.get('/v2/enseignants', queryParameters: {'per_page': 200});
      final niv = await api.get('/v2/niveaux');
      final mat = await api.get('/v2/matieres');
      _enseignants = parseProfSchoolDataList(ens.data) ?? [];
      _niveaux = parseProfSchoolDataList(niv.data, 'niveaux') ?? [];
      _matieres = parseProfSchoolDataList(mat.data, 'matieres') ?? [];
      if (!mounted) return;
      if (_edit) {
        await context.read<LiveCourseProvider>().loadById(widget.courseId!);
        if (!mounted) return;
        final c = context.read<LiveCourseProvider>().selectedCourse;
        if (c != null) {
          _titreFr.text = '${c['title'] ?? ''}';
          _streamKey.text = '${c['stream_key'] ?? c['channel_name'] ?? ''}';
          _playbackUrl.text = '${c['playback_url'] ?? ''}';
          if (_playbackUrl.text.trim().isEmpty) {
            _syncPlaybackFromKey();
          }
          _maxP.text = '${c['max_participants'] ?? 100}';
          _teacherId = (c['teacher_id'] as num?)?.toInt();
          _niveauId = (c['niveau_id'] as num?)?.toInt();
          _matiereId = (c['matiere_id'] as num?)?.toInt();
          _persistedStartDate = '${c['start_date'] ?? ''}'.trim();
          _persistedEndDate = '${c['end_date'] ?? ''}'.trim();
          final rawStatus = '${c['status'] ?? 'OFFLINE'}'.toLowerCase();
          _status = rawStatus == 'live' ? 'LIVE' : 'OFFLINE';
          _thumbUrl =
              c['thumbnail_url'] != null ? '${c['thumbnail_url']}' : null;
          _description.text = '${c['description'] ?? ''}';
        }
      } else {
        _regenerateStreamKey();
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> get _matieresFiltrees {
    if (_niveauId == null) return _matieres;
    final n = _niveaux.cast<Map<String, dynamic>?>().firstWhere(
          (x) => x != null && (x['id'] as num?)?.toInt() == _niveauId,
          orElse: () => null,
        );
    if (n == null) return _matieres;
    final g = '${n['groupe'] ?? ''}';
    return _matieres.where((m) => '${m['niveau_group'] ?? ''}' == g).toList();
  }

  Future<void> _pickThumb() async {
    final r = await FilePicker.platform.pickFiles(type: FileType.image);
    if (r == null || r.files.isEmpty) return;
    final p = r.files.single.path;
    if (p != null) setState(() => _thumbLocal = p);
  }

  String _isoLocalDateTime(DateTime dt) =>
      dt.toIso8601String().split('.').first;

  Future<void> _submit() async {
    final prov = context.read<LiveCourseProvider>();
    final desc = _description.text.trim();
    if (_teacherId == null || _niveauId == null || _matiereId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('app.error.validation'.tr())),
      );
      return;
    }
    final now = DateTime.now();
    final startDate = _edit &&
            _persistedStartDate.isNotEmpty &&
            DateTime.tryParse(_persistedStartDate.replaceFirst(' ', 'T')) !=
                null
        ? _persistedStartDate
        : _isoLocalDateTime(now);
    final endDate = _edit &&
            _persistedEndDate.isNotEmpty &&
            DateTime.tryParse(_persistedEndDate.replaceFirst(' ', 'T')) != null
        ? _persistedEndDate
        : _isoLocalDateTime(DateTime(2099, 12, 31, 23, 59));
    final payload = <String, dynamic>{
      'title': _titreFr.text.trim(),
      'title_en': _titreFr.text.trim(),
      'title_ar': _titreFr.text.trim(),
      'description': desc,
      'teacher_id': _teacherId,
      'niveau_id': _niveauId,
      'matiere_id': _matiereId,
      'start_date': startDate,
      'end_date': endDate,
      'stream_key': _streamKey.text.trim(),
      'playback_url': _playbackUrl.text.trim(),
      'max_participants': int.tryParse(_maxP.text) ?? 100,
      'status': _status,
      if (_thumbUrl != null && _thumbLocal == null) 'thumbnail_url': _thumbUrl,
    };
    try {
      if (_edit) {
        await prov.update(widget.courseId!, payload);
      } else {
        await prov.createLive(payload, thumbnailPath: _thumbLocal);
      }
      if (mounted) context.go('/admin/live-courses');
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('app.error.server'.tr())),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    final wide = MediaQuery.sizeOf(context).width >= 900;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminPageHeader(
          titleKey: _edit ? 'live.edit' : 'live.add',
          breadcrumb: [
            const AdminBreadcrumbItem(
              labelKey: 'admin_ui.breadcrumb.dashboard',
              path: '/admin/dashboard',
            ),
            AdminBreadcrumbItem(
              labelKey: 'live.title',
              path: '/admin/live-courses',
            ),
            AdminBreadcrumbItem(
              labelKey: _edit ? 'live.edit' : 'live.add',
            ),
          ],
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'live.form.section_media'.tr(),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            height: 200,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AdminUiColors.border),
                              color: AdminUiColors.surfaceMuted,
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: _thumbLocal != null && !kIsWeb
                                ? Image.file(
                                    File(_thumbLocal!),
                                    fit: BoxFit.cover,
                                  )
                                : (_thumbUrl != null && _thumbUrl!.isNotEmpty)
                                    ? Image.network(_thumbUrl!,
                                        fit: BoxFit.cover)
                                    : Center(
                                        child: Icon(
                                          Icons.image_outlined,
                                          size: 48,
                                          color: const Color(0xFF9CA3AF),
                                        ),
                                      ),
                          ),
                          const SizedBox(height: 8),
                          Text('live.form.thumbnail_hint'.tr()),
                          OutlinedButton.icon(
                            onPressed: _pickThumb,
                            icon: const Icon(Icons.attach_file, size: 18),
                            label:
                                Text('formations.form.media.choose_file'.tr()),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'live.form.section_info'.tr(),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextField(
                            controller: _titreFr,
                            decoration: InputDecoration(
                              labelText: 'live.form.title'.tr(),
                              hintText:
                                  'Webinaire de mathématiques - Niveau Bac',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: AdminUiColors.border,
                                ),
                              ),
                              filled: true,
                              fillColor: const Color(0xFFF9FAFB),
                            ),
                          ),
                          const SizedBox(height: 16),
                          if (wide)
                            Row(
                              children: [
                                Expanded(
                                  child: DropdownButtonFormField<int>(
                                    key: ValueKey('live_teacher_$_teacherId'),
                                    initialValue: _teacherId,
                                    decoration: InputDecoration(
                                      labelText: 'live.form.teacher'.tr(),
                                    ),
                                    items: [
                                      for (final e in _enseignants)
                                        if (e['user_id'] != null)
                                          DropdownMenuItem(
                                            value:
                                                (e['user_id'] as num).toInt(),
                                            child: Text(
                                              '${e['nom'] ?? ''} ${e['prenom'] ?? ''}',
                                            ),
                                          ),
                                    ],
                                    onChanged: (v) =>
                                        setState(() => _teacherId = v),
                                  ),
                                ),
                              ],
                            )
                          else
                            DropdownButtonFormField<int>(
                              key: ValueKey('live_teacher_$_teacherId'),
                              initialValue: _teacherId,
                              decoration: InputDecoration(
                                labelText: 'live.form.teacher'.tr(),
                              ),
                              items: [
                                for (final e in _enseignants)
                                  if (e['user_id'] != null)
                                    DropdownMenuItem(
                                      value: (e['user_id'] as num).toInt(),
                                      child: Text(
                                        '${e['nom'] ?? ''} ${e['prenom'] ?? ''}',
                                      ),
                                    ),
                              ],
                              onChanged: (v) => setState(() => _teacherId = v),
                            ),
                          const SizedBox(height: 16),
                          if (wide)
                            Row(
                              children: [
                                Expanded(
                                  child: DropdownButtonFormField<int>(
                                    key: ValueKey('live_niveau_$_niveauId'),
                                    initialValue: _niveauId,
                                    decoration: InputDecoration(
                                      labelText: 'live.form.niveau'.tr(),
                                    ),
                                    items: [
                                      for (final n in _niveaux)
                                        DropdownMenuItem(
                                          value: (n['id'] as num).toInt(),
                                          child: Text('${n['nom_fr']}'),
                                        ),
                                    ],
                                    onChanged: (v) => setState(() {
                                      _niveauId = v;
                                      _matiereId = null;
                                    }),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: DropdownButtonFormField<int>(
                                    key: ValueKey(
                                      'live_matiere_${_matiereId}_$_niveauId',
                                    ),
                                    initialValue: _matiereId,
                                    decoration: InputDecoration(
                                      labelText: 'live.form.matiere'.tr(),
                                    ),
                                    items: [
                                      for (final m in _matieresFiltrees)
                                        DropdownMenuItem(
                                          value: (m['id'] as num).toInt(),
                                          child: Text('${m['nom']}'),
                                        ),
                                    ],
                                    onChanged: (v) =>
                                        setState(() => _matiereId = v),
                                  ),
                                ),
                              ],
                            )
                          else ...[
                            DropdownButtonFormField<int>(
                              key: ValueKey('live_niveau_$_niveauId'),
                              initialValue: _niveauId,
                              decoration: InputDecoration(
                                labelText: 'live.form.niveau'.tr(),
                              ),
                              items: [
                                for (final n in _niveaux)
                                  DropdownMenuItem(
                                    value: (n['id'] as num).toInt(),
                                    child: Text('${n['nom_fr']}'),
                                  ),
                              ],
                              onChanged: (v) => setState(() {
                                _niveauId = v;
                                _matiereId = null;
                              }),
                            ),
                            const SizedBox(height: 16),
                            DropdownButtonFormField<int>(
                              key: ValueKey(
                                'live_matiere_${_matiereId}_$_niveauId',
                              ),
                              initialValue: _matiereId,
                              decoration: InputDecoration(
                                labelText: 'live.form.matiere'.tr(),
                              ),
                              items: [
                                for (final m in _matieresFiltrees)
                                  DropdownMenuItem(
                                    value: (m['id'] as num).toInt(),
                                    child: Text('${m['nom']}'),
                                  ),
                              ],
                              onChanged: (v) => setState(() => _matiereId = v),
                            ),
                          ],
                          if (wide)
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _maxP,
                                    keyboardType: TextInputType.number,
                                    decoration: InputDecoration(
                                      labelText:
                                          'live.form.max_participants'.tr(),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: TextField(
                                    controller: _streamKey,
                                    readOnly: true,
                                    decoration: InputDecoration(
                                      labelText: 'live.form.stream_key'.tr(),
                                      suffixIcon: IconButton(
                                        tooltip: 'live.form.copy'.tr(),
                                        onPressed: () =>
                                            _copyToClipboard(_streamKey.text),
                                        icon: const Icon(Icons.copy, size: 18),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            )
                          else ...[
                            TextField(
                              controller: _maxP,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: 'live.form.max_participants'.tr(),
                              ),
                            ),
                            TextField(
                              controller: _streamKey,
                              readOnly: true,
                              decoration: InputDecoration(
                                labelText: 'live.form.stream_key'.tr(),
                                suffixIcon: IconButton(
                                  tooltip: 'live.form.copy'.tr(),
                                  onPressed: () =>
                                      _copyToClipboard(_streamKey.text),
                                  icon: const Icon(Icons.copy, size: 18),
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          TextField(
                            controller: _playbackUrl,
                            readOnly: true,
                            decoration: InputDecoration(
                              labelText: 'live.form.playback_url'.tr(),
                              suffixIcon: IconButton(
                                tooltip: 'live.form.copy'.tr(),
                                onPressed: () =>
                                    _copyToClipboard(_playbackUrl.text),
                                icon: const Icon(Icons.copy, size: 18),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AdminUiColors.surfaceMuted,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AdminUiColors.border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'live.form.rtmp_url'.tr(),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Expanded(child: Text(_defaultRtmpUrl)),
                                    IconButton(
                                      tooltip: 'live.form.copy'.tr(),
                                      onPressed: () =>
                                          _copyToClipboard(_defaultRtmpUrl),
                                      icon: const Icon(Icons.copy, size: 18),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    TextButton.icon(
                                      onPressed: _regenerateStreamKey,
                                      icon: const Icon(Icons.refresh, size: 16),
                                      label: Text(
                                        'live.form.regenerate_stream_key'.tr(),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _description,
                            minLines: 6,
                            maxLines: 10,
                            decoration: InputDecoration(
                              labelText: 'live.form.description'.tr(),
                              hintText:
                                  'Décrivez brièvement le contenu du cours live, les objectifs et le public ciblé.',
                              alignLabelWithHint: true,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: AdminUiColors.border,
                                ),
                              ),
                              filled: true,
                              fillColor: const Color(0xFFF9FAFB),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'live.form.section_settings'.tr(),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _card(
                      child: Row(
                        children: [
                          Expanded(
                            child: _statusOption(
                              value: 'OFFLINE',
                              icon: Icons.pause_circle_outline,
                              label: 'live.status.offline'.tr(),
                              activeColor: const Color(0xFF6B7280),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _statusOption(
                              value: 'LIVE',
                              icon: Icons.wifi_tethering_rounded,
                              label: 'live.status.live'.tr(),
                              activeColor: const Color(0xFF16A34A),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        OutlinedButton(
                          onPressed: () => context.go('/admin/live-courses'),
                          child: Text('admin_ui.form.cancel'.tr()),
                        ),
                        const SizedBox(width: 12),
                        FilledButton(
                          onPressed: _submit,
                          child: Text(
                            _edit
                                ? 'formations.form.update_button'.tr()
                                : 'live.form.create_submit'.tr(),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminUiColors.border),
        boxShadow: AdminUiShadows.cardElevated,
      ),
      child: child,
    );
  }

  Widget _statusOption({
    required String value,
    required IconData icon,
    required String label,
    required Color activeColor,
  }) {
    final selected = _status == value;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => setState(() => _status = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? activeColor : AdminUiColors.border,
            width: selected ? 1.6 : 1,
          ),
          color: selected
              ? activeColor.withValues(alpha: 0.10)
              : const Color(0xFFFFFFFF),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: selected ? activeColor : AdminUiColors.textSecondary,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: selected ? activeColor : AdminUiColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
