import 'dart:convert';

import 'package:chewie/chewie.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';
import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/core/network/prof_school_api_parse.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/enseignants_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/formation_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/categories_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_breadcrumb.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_page_header.dart';
import 'package:profexcellent/locator.dart';

const Color _kIndigo = Color(0xFF4F46E5);
const Color _kBorder = Color(0xFFD1D5DB);
const Color _kLabel = Color(0xFF374151);
const Color _kBgMuted = Color(0xFFF9FAFB);
const Color _kHoverBg = Color(0xFFEEF2FF);

class FormationFormScreen extends StatefulWidget {
  const FormationFormScreen({super.key, this.formationId});
  final String? formationId;

  @override
  State<FormationFormScreen> createState() => _FormationFormScreenState();
}

class _AboutBlock {
  _AboutBlock() {
    title = TextEditingController();
    quill = QuillController.basic();
  }
  late final TextEditingController title;
  late QuillController quill;

  void dispose() {
    title.dispose();
    quill.dispose();
  }
}

class _FormationFormScreenState extends State<FormationFormScreen>
    with SingleTickerProviderStateMixin {
  final _repo = FormationV2Repository();
  final _uploadRepo = EnseignantsV2Repository();
  final _api = locator<ProfSchoolApiClient>();

  late TabController _tabTitre;

  final _titreFr = TextEditingController();
  final _titreEn = TextEditingController();
  final _titreAr = TextEditingController();
  final _thumb = TextEditingController();
  final _video = TextEditingController();
  final _prixReg = TextEditingController(text: '0');
  final _prixPromo = TextEditingController();

  String _type = 'video';
  int? _categorieId;
  int? _enseignantId;
  int? _matiereId;
  int? _niveauId;
  DateTime? _dateFormation;

  bool _publier = false;
  bool _saving = false;
  bool _loading = false;
  bool _uploadingThumb = false;
  bool _thumbHover = false;
  bool _videoHover = false;

  Uint8List? _thumbPreviewBytes;
  VideoPlayerController? _videoCtrl;
  ChewieController? _chewieCtrl;

  List<Map<String, dynamic>> _enseignants = [];
  List<Map<String, dynamic>> _matieres = [];
  List<Map<String, dynamic>> _niveaux = [];

  final List<TextEditingController> _outline = [];
  final List<_AboutBlock> _aboutBlocks = [];

  @override
  void initState() {
    super.initState();
    _tabTitre = TabController(length: 3, vsync: this);
    _tabTitre.addListener(() => setState(() {}));
    _outline.add(TextEditingController());
    _aboutBlocks.add(_AboutBlock());
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await context.read<CategoriesV2Provider>().load();
      await _loadRefs();
      if (widget.formationId != null) {
        await _loadFormation();
      }
      _scheduleVideoInit();
    });
  }

  void _scheduleVideoInit() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncVideoPreview(_video.text.trim());
    });
  }

  Future<void> _loadRefs() async {
    try {
      final ens = await _api.get('/v2/enseignants',
          queryParameters: {'page': 1, 'per_page': 200});
      final mat = await _api.get('/v2/matieres');
      final niv = await _api.get('/v2/niveaux');
      if (!mounted) return;
      setState(() {
        _enseignants = parseProfSchoolDataList(ens.data) ?? [];
        _matieres = parseProfSchoolDataList(mat.data, 'matieres') ?? [];
        _niveaux = parseProfSchoolDataList(niv.data, 'niveaux') ?? [];
        if (widget.formationId == null) {
          if (_matiereId == null && _matieres.isNotEmpty) {
            _matiereId = (_matieres.first['id'] as num).toInt();
          }
          if (_niveauId == null && _niveaux.isNotEmpty) {
            _niveauId = (_niveaux.first['id'] as num).toInt();
          }
        }
      });
    } catch (_) {}
  }

  void _disposeVideoPreview() {
    _chewieCtrl?.dispose();
    _videoCtrl?.dispose();
    _chewieCtrl = null;
    _videoCtrl = null;
  }

  Future<void> _syncVideoPreview(String url) async {
    _disposeVideoPreview();
    if (url.isEmpty ||
        !(url.startsWith('http://') || url.startsWith('https://'))) {
      if (mounted) setState(() {});
      return;
    }
    try {
      final vc = VideoPlayerController.networkUrl(Uri.parse(url));
      await vc.initialize();
      if (!mounted) return;
      _videoCtrl = vc;
      _chewieCtrl = ChewieController(
        videoPlayerController: vc,
        autoPlay: false,
        looping: false,
        aspectRatio: vc.value.aspectRatio == 0 ? 16 / 9 : vc.value.aspectRatio,
      );
      setState(() {});
    } catch (_) {
      if (mounted) setState(() {});
    }
  }

  void _clearAboutBlocks() {
    for (final b in _aboutBlocks) {
      b.dispose();
    }
    _aboutBlocks.clear();
  }

  void _clearOutline() {
    for (final c in _outline) {
      c.dispose();
    }
    _outline.clear();
  }

  void _applyDeltaToBlock(_AboutBlock block, String raw) {
    block.quill.dispose();
    final s = raw.trim();
    if (s.isEmpty) {
      block.quill = QuillController.basic();
      return;
    }
    try {
      final j = jsonDecode(s);
      if (j is List) {
        block.quill = QuillController(
          document: Document.fromJson(j),
          selection: const TextSelection.collapsed(offset: 0),
        );
        return;
      }
    } catch (_) {}
    final q = QuillController.basic();
    q.document.insert(0, s);
    block.quill = q;
  }

  void _parseLegacyDescription(String raw) {
    _clearAboutBlocks();
    _aboutBlocks.add(_AboutBlock());
    _clearOutline();
    _outline.add(TextEditingController());
    final s = raw.trim();
    if (s.isEmpty) {
      return;
    }
    try {
      final j = jsonDecode(s);
      if (j is List) {
        _applyDeltaToBlock(_aboutBlocks.first, s);
        return;
      }
    } catch (_) {}
    final idx = s.lastIndexOf('\n[');
    if (idx >= 0) {
      final outlineText = s.substring(0, idx).trim();
      final jsonPart = s.substring(idx + 1).trim();
      _outline.clear();
      for (final line in outlineText.split('\n')) {
        if (line.trim().isEmpty) continue;
        _outline.add(TextEditingController(text: line));
      }
      if (_outline.isEmpty) {
        _outline.add(TextEditingController());
      }
      _applyDeltaToBlock(_aboutBlocks.first, jsonPart);
    } else {
      _applyDeltaToBlock(_aboutBlocks.first, s);
    }
  }

  void _loadFromV2(Map<String, dynamic> j) {
    _clearOutline();
    _clearAboutBlocks();

    for (final line in (j['outline'] as List? ?? [])) {
      _outline.add(TextEditingController(text: '$line'));
    }
    if (_outline.isEmpty) {
      _outline.add(TextEditingController());
    }

    final about = j['about'] as List? ?? [];
    if (about.isEmpty) {
      _aboutBlocks.add(_AboutBlock());
    } else {
      for (final item in about) {
        if (item is! Map) continue;
        final m = Map<String, dynamic>.from(item);
        final block = _AboutBlock();
        block.title.text = '${m['title'] ?? ''}';
        final delta = m['delta'];
        block.quill.dispose();
        if (delta is List) {
          block.quill = QuillController(
            document: Document.fromJson(delta),
            selection: const TextSelection.collapsed(offset: 0),
          );
        } else if (delta is String) {
          _applyDeltaToBlock(block, delta);
        } else {
          block.quill = QuillController.basic();
        }
        _aboutBlocks.add(block);
      }
    }
    if (_aboutBlocks.isEmpty) {
      _aboutBlocks.add(_AboutBlock());
    }

    _prixPromo.text = '${j['prixPromo'] ?? ''}';
    _titreEn.text = '${j['titreEn'] ?? ''}';
    _titreAr.text = '${j['titreAr'] ?? ''}';
  }

  Future<void> _loadFormation() async {
    setState(() => _loading = true);
    try {
      final data = await _repo.detail(widget.formationId!);
      final raw = data['data'];
      if (raw is Map && raw['formation'] is Map) {
        final f = Map<String, dynamic>.from(raw['formation'] as Map);
        final descRaw = '${f['description'] ?? ''}';
        final trimmed = descRaw.trim();
        if (trimmed.startsWith('{')) {
          try {
            final j = jsonDecode(trimmed);
            if (j is Map && j['v'] == 2) {
              _loadFromV2(Map<String, dynamic>.from(j));
            } else {
              _parseLegacyDescription(descRaw);
            }
          } catch (_) {
            _parseLegacyDescription(descRaw);
          }
        } else {
          _parseLegacyDescription(descRaw);
        }

        _titreFr.text = '${f['titre'] ?? ''}';
        _thumb.text = '${f['thumbnail_url'] ?? ''}';
        _video.text = '${f['video_url'] ?? ''}';
        _prixReg.text = '${f['prix'] ?? 0}';
        _type = '${f['type'] ?? 'video'}';
        _enseignantId = (f['enseignant_id'] as num?)?.toInt();
        _matiereId = (f['matiere_id'] as num?)?.toInt();
        _niveauId = (f['niveau_id'] as num?)?.toInt();
        _categorieId = (f['categorie_id'] as num?)?.toInt();
        _publier = '${f['statut']}' == 'publie';
        _dateFormation = _parseDay(f['date_debut']) ?? _parseDay(f['date_fin']);
        _thumbPreviewBytes = null;
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
        _scheduleVideoInit();
      }
    }
  }

  DateTime? _parseDay(dynamic v) {
    if (v == null) return null;
    final s = '$v'.trim();
    if (s.isEmpty) return null;
    return DateTime.tryParse(s.split(' ').first);
  }

  String _serializeDescription() {
    final about = <Map<String, dynamic>>[];
    for (final b in _aboutBlocks) {
      about.add({
        'title': b.title.text.trim(),
        'delta': b.quill.document.toDelta().toJson(),
      });
    }
    return jsonEncode({
      'v': 2,
      'outline': _outline.map((c) => c.text).toList(),
      'about': about,
      'prixPromo': _prixPromo.text.trim(),
      'titreEn': _titreEn.text.trim(),
      'titreAr': _titreAr.text.trim(),
    });
  }

  String _primaryTitre() {
    final fr = _titreFr.text.trim();
    if (fr.length >= 3) return fr;
    final en = _titreEn.text.trim();
    if (en.length >= 3) return en;
    return _titreAr.text.trim();
  }

  Future<void> _pickThumbnail() async {
    final r = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true,
    );
    if (r == null || r.files.isEmpty) return;
    final f = r.files.first;
    if (f.bytes == null) return;
    setState(() {
      _uploadingThumb = true;
      _thumbPreviewBytes = f.bytes;
    });
    try {
      final url = await _uploadRepo.uploadProfilePhoto(f.bytes!, f.name);
      if (url != null && mounted) {
        _thumb.text = url;
      }
    } catch (_) {}
    if (mounted) setState(() => _uploadingThumb = false);
  }

  Future<void> _save() async {
    final titre = _primaryTitre();
    if (titre.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('admin_ui.formations.title_required'.tr())),
      );
      return;
    }
    if (_categorieId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('formations.form.section2.category'.tr())),
      );
      return;
    }
    if (_enseignantId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('formations.form.section2.instructor'.tr())),
      );
      return;
    }
    if (_dateFormation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('formations.form.section2.date'.tr())),
      );
      return;
    }
    final firstPlain = _aboutBlocks.first.quill.document.toPlainText().trim();
    if (firstPlain.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('admin_ui.formations.title_required'.tr())),
      );
      return;
    }

    final desc = _serializeDescription();

    setState(() => _saving = true);
    final mid = _matiereId ??
        (_matieres.isNotEmpty ? (_matieres.first['id'] as num).toInt() : 0);
    final nid = _niveauId ??
        (_niveaux.isNotEmpty ? (_niveaux.first['id'] as num).toInt() : 0);
    final payload = <String, dynamic>{
      'titre': titre,
      'description': desc,
      'type': _type,
      'enseignant_id': _enseignantId,
      'matiere_id': mid,
      'niveau_id': nid,
      'categorie_id': _categorieId,
      'prix': double.tryParse(_prixReg.text.replaceAll(',', '.')) ?? 0,
      'duree_heures': 1,
      'lien_live': '',
      'video_url': _video.text.trim(),
      'thumbnail_url': _thumb.text.trim(),
      'statut': _publier ? 'publie' : 'brouillon',
      'date_debut': DateFormat('yyyy-MM-dd').format(_dateFormation!),
      'date_fin': null,
    };
    try {
      if (widget.formationId == null) {
        await _repo.create(payload);
      } else {
        await _repo.update(widget.formationId!, payload);
      }
      if (mounted) context.go('/admin/formations');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _disposeVideoPreview();
    _tabTitre.dispose();
    for (final c in _outline) {
      c.dispose();
    }
    _clearAboutBlocks();
    _titreFr.dispose();
    _titreEn.dispose();
    _titreAr.dispose();
    _thumb.dispose();
    _video.dispose();
    _prixReg.dispose();
    _prixPromo.dispose();
    super.dispose();
  }

  InputDecoration _fieldDec({
    required String labelKey,
    bool required = false,
    String? hintKey,
  }) {
    return InputDecoration(
      label: _labelRow(labelKey, required: required),
      hintText: hintKey?.tr(),
      filled: true,
      fillColor: const Color(0xFFFFFFFF),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      constraints: const BoxConstraints(minHeight: 44),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: _kBorder, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: _kIndigo, width: 2),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: _kBorder),
      ),
    );
  }

  Widget _labelRow(String labelKey, {bool required = false}) {
    return RichText(
      text: TextSpan(
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: _kLabel,
        ),
        children: [
          TextSpan(text: labelKey.tr()),
          if (required)
            const TextSpan(
              text: ' *',
              style: TextStyle(color: Color(0xFFDC2626)),
            ),
        ],
      ),
    );
  }

  Widget _courseTitleField(TextEditingController c) {
    return TextField(
      controller: c,
      maxLength: 80,
      onChanged: (_) => setState(() {}),
      decoration: _fieldDec(
        labelKey: 'formations.form.section2.title',
        required: true,
      ).copyWith(counterText: ''),
    );
  }

  Widget _categoryDropdown(List<Map<String, dynamic>> cats) {
    return DropdownButtonFormField<int?>(
      key: ValueKey('cat_$_categorieId'),
      initialValue: _categorieId,
      decoration: _fieldDec(
        labelKey: 'formations.form.section2.category',
        required: true,
      ),
      items: [
        ...cats.map(
          (c) => DropdownMenuItem<int?>(
            value: (c['id'] as num?)?.toInt(),
            child: Text(
              '${c['titre_fr'] ?? c['titre_en'] ?? c['id']}',
            ),
          ),
        ),
      ],
      onChanged: (v) => setState(() => _categorieId = v),
    );
  }

  Widget _sectionCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kBorder),
        boxShadow: AdminUiShadows.cardElevated,
      ),
      child: child,
    );
  }

  Widget _dashedUploadBox({
    required bool hover,
    required void Function(bool hovering) onHover,
    required Widget child,
  }) {
    return MouseRegion(
      onEnter: (_) => onHover(true),
      onExit: (_) => onHover(false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 200,
        constraints: const BoxConstraints(maxWidth: 350),
        decoration: BoxDecoration(
          color: hover ? _kHoverBg : _kBgMuted,
          borderRadius: BorderRadius.circular(8),
        ),
        child: CustomPaint(
          painter: _DashedBorderPainter(
            color: hover ? _kIndigo : _kBorder,
            radius: 8,
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _thumbnailColumn() {
    final url = _thumb.text.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _dashedUploadBox(
          hover: _thumbHover,
          onHover: (v) => setState(() => _thumbHover = v),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: url.isNotEmpty || _thumbPreviewBytes != null
                ? (_thumbPreviewBytes != null
                    ? Image.memory(
                        _thumbPreviewBytes!,
                        fit: BoxFit.cover,
                        width: 350,
                        height: 200,
                      )
                    : Image.network(
                        url,
                        fit: BoxFit.cover,
                        width: 350,
                        height: 200,
                        errorBuilder: (_, __, ___) => _thumbPlaceholder(),
                      ))
                : _thumbPlaceholder(),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'formations.form.media.thumbnail'.tr(),
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: _kLabel,
          ),
        ),
        Text(
          'formations.form.media.thumbnail_hint'.tr(),
          style:
              const TextStyle(fontSize: 11, color: AdminUiColors.sectionLabel),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _uploadingThumb ? null : _pickThumbnail,
          icon: _uploadingThumb
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.attach_file, size: 18),
          label: Text('formations.form.media.choose_file'.tr()),
          style: OutlinedButton.styleFrom(
            foregroundColor: _kIndigo,
            side: const BorderSide(color: _kIndigo),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        ),
      ],
    );
  }

  Widget _thumbPlaceholder() {
    return Container(
      width: 350,
      height: 200,
      color: _kBgMuted,
      child: const Center(
        child: Icon(Icons.image_outlined, size: 48, color: Color(0xFF9CA3AF)),
      ),
    );
  }

  Widget _videoColumn() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _dashedUploadBox(
          hover: _videoHover,
          onHover: (v) => setState(() => _videoHover = v),
          child: SizedBox(
            width: 350,
            height: 200,
            child: _chewieCtrl != null
                ? Chewie(controller: _chewieCtrl!)
                : Container(
                    color: _kBgMuted,
                    child: const Center(
                      child: Icon(Icons.play_circle_outline,
                          size: 56, color: Color(0xFF9CA3AF)),
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'formations.form.media.video'.tr(),
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: _kLabel,
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () async {
            final r = await FilePicker.platform.pickFiles(
              type: FileType.video,
            );
            if (r == null || r.files.isEmpty) return;
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('formations.form.media.video_hint'.tr()),
                ),
              );
            }
          },
          icon: const Icon(Icons.attach_file, size: 18),
          label: Text('formations.form.media.choose_file'.tr()),
          style: OutlinedButton.styleFrom(
            foregroundColor: _kIndigo,
            side: const BorderSide(color: _kIndigo),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _video,
          onChanged: (v) => _syncVideoPreview(v.trim()),
          decoration: _fieldDec(
            labelKey: 'formations.form.media.video_hint',
            hintKey: 'formations.form.media.video_hint',
          ),
        ),
      ],
    );
  }

  Widget _richToolbar(QuillController c) {
    return QuillSimpleToolbar(
      controller: c,
      config: const QuillSimpleToolbarConfig(
        showFontFamily: false,
        showFontSize: true,
        showBoldButton: true,
        showItalicButton: true,
        showUnderLineButton: true,
        showStrikeThrough: false,
        showInlineCode: false,
        showSmallButton: false,
        showColorButton: true,
        showBackgroundColorButton: true,
        showClearFormat: false,
        showAlignmentButtons: true,
        showHeaderStyle: false,
        showListNumbers: true,
        showListBullets: true,
        showListCheck: false,
        showCodeBlock: false,
        showQuote: false,
        showIndent: true,
        showLink: true,
        showUndo: true,
        showRedo: true,
        showSearchButton: false,
        showSubscript: false,
        showSuperscript: false,
        multiRowsDisplay: true,
        showDividers: true,
      ),
    );
  }

  Widget _aboutBlock(int index, _AboutBlock block, bool wide) {
    final n = index + 1;
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'formations.form.section4.title'.tr(namedArgs: {'n': '$n'}),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _kLabel,
                  ),
                ),
              ),
              if (_aboutBlocks.length > 1)
                TextButton(
                  onPressed: () {
                    setState(() {
                      final b = _aboutBlocks.removeAt(index);
                      b.dispose();
                    });
                  },
                  child: Text(
                    'formations.form.section4.remove_description'.tr(),
                    style: const TextStyle(color: Color(0xFFDC2626)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: block.title,
            decoration: _fieldDec(
              labelKey: 'formations.form.section4.field_title',
              required: true,
              hintKey: 'formations.form.section4.field_title',
            ),
          ),
          const SizedBox(height: 12),
          _labelRow('formations.form.section4.description', required: true),
          const SizedBox(height: 8),
          _richToolbar(block.quill),
          const SizedBox(height: 8),
          Container(
            height: 200,
            decoration: BoxDecoration(
              color: const Color(0xFFFFFFFF),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _kBorder),
            ),
            clipBehavior: Clip.antiAlias,
            child: QuillEditor.basic(
              controller: block.quill,
              config: const QuillEditorConfig(
                padding: EdgeInsets.all(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  int _titleLenForTab() {
    switch (_tabTitre.index) {
      case 0:
        return _titreFr.text.length;
      case 1:
        return _titreEn.text.length;
      default:
        return _titreAr.text.length;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cats = context.watch<CategoriesV2Provider>().items;
    final isNew = widget.formationId == null;
    final wide = MediaQuery.sizeOf(context).width >= 720;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminPageHeader(
          titleKey: isNew
              ? 'admin_ui.shell.formation_new'
              : 'admin_ui.shell.formation_edit',
          showRefresh: false,
          breadcrumb: [
            const AdminBreadcrumbItem(
              labelKey: 'admin_ui.breadcrumb.dashboard',
              path: '/admin/dashboard',
            ),
            const AdminBreadcrumbItem(
              labelKey: 'admin_ui.breadcrumb.formations',
              path: '/admin/formations',
            ),
            AdminBreadcrumbItem(
              labelKey: isNew
                  ? 'admin_ui.breadcrumb.new'
                  : 'admin_ui.breadcrumb.edit',
            ),
          ],
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 960),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'formations.form.section_media'.tr(),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: _kLabel,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _sectionCard(
                            child: wide
                                ? Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child:
                                            Center(child: _thumbnailColumn()),
                                      ),
                                      const SizedBox(width: 24),
                                      Expanded(
                                        child: Center(child: _videoColumn()),
                                      ),
                                    ],
                                  )
                                : Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Center(child: _thumbnailColumn()),
                                      const SizedBox(height: 24),
                                      Center(child: _videoColumn()),
                                    ],
                                  ),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            'formations.form.section_course_info'.tr(),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: _kLabel,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _sectionCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                TabBar(
                                  controller: _tabTitre,
                                  labelColor: _kIndigo,
                                  tabs: [
                                    Tab(text: 'admin_ui.form.tabs.fr'.tr()),
                                    Tab(text: 'admin_ui.form.tabs.en'.tr()),
                                    Tab(text: 'admin_ui.form.tabs.ar'.tr()),
                                  ],
                                ),
                                if (wide)
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: SizedBox(
                                          height: 100,
                                          child: TabBarView(
                                            controller: _tabTitre,
                                            children: [
                                              _courseTitleField(_titreFr),
                                              _courseTitleField(_titreEn),
                                              _courseTitleField(_titreAr),
                                            ],
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(child: _categoryDropdown(cats)),
                                    ],
                                  )
                                else
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      SizedBox(
                                        height: 100,
                                        child: TabBarView(
                                          controller: _tabTitre,
                                          children: [
                                            _courseTitleField(_titreFr),
                                            _courseTitleField(_titreEn),
                                            _courseTitleField(_titreAr),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      _categoryDropdown(cats),
                                    ],
                                  ),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    'formations.form.section2.char_count'.tr(
                                      namedArgs: {
                                        'n': '${_titleLenForTab()}',
                                      },
                                    ),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AdminUiColors.sectionLabel,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                wide
                                    ? Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            child:
                                                DropdownButtonFormField<int?>(
                                              key: ValueKey(
                                                  'ens_$_enseignantId'),
                                              initialValue: _enseignantId,
                                              decoration: _fieldDec(
                                                labelKey:
                                                    'formations.form.section2.instructor',
                                                required: true,
                                              ),
                                              items: _enseignants
                                                  .map(
                                                    (e) =>
                                                        DropdownMenuItem<int?>(
                                                      value: (e['id'] as num?)
                                                          ?.toInt(),
                                                      child: Text(
                                                        '${e['nom'] ?? ''} ${e['prenom'] ?? ''}',
                                                      ),
                                                    ),
                                                  )
                                                  .toList(),
                                              onChanged: (v) => setState(
                                                  () => _enseignantId = v),
                                            ),
                                          ),
                                          const SizedBox(width: 16),
                                          Expanded(
                                            child: TextField(
                                              controller: _prixReg,
                                              keyboardType: const TextInputType
                                                  .numberWithOptions(
                                                decimal: true,
                                              ),
                                              decoration: _fieldDec(
                                                labelKey:
                                                    'formations.form.section2.price_regular',
                                                required: true,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 16),
                                          Expanded(
                                            child: TextField(
                                              controller: _prixPromo,
                                              keyboardType: const TextInputType
                                                  .numberWithOptions(
                                                decimal: true,
                                              ),
                                              decoration: _fieldDec(
                                                labelKey:
                                                    'formations.form.section2.price_promo',
                                                hintKey:
                                                    'formations.form.section2.price_promo_optional',
                                              ),
                                            ),
                                          ),
                                        ],
                                      )
                                    : Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          DropdownButtonFormField<int?>(
                                            key: ValueKey('ens_$_enseignantId'),
                                            initialValue: _enseignantId,
                                            decoration: _fieldDec(
                                              labelKey:
                                                  'formations.form.section2.instructor',
                                              required: true,
                                            ),
                                            items: _enseignants
                                                .map(
                                                  (e) => DropdownMenuItem<int?>(
                                                    value: (e['id'] as num?)
                                                        ?.toInt(),
                                                    child: Text(
                                                      '${e['nom'] ?? ''} ${e['prenom'] ?? ''}',
                                                    ),
                                                  ),
                                                )
                                                .toList(),
                                            onChanged: (v) => setState(
                                                () => _enseignantId = v),
                                          ),
                                          const SizedBox(height: 16),
                                          TextField(
                                            controller: _prixReg,
                                            keyboardType: const TextInputType
                                                .numberWithOptions(
                                              decimal: true,
                                            ),
                                            decoration: _fieldDec(
                                              labelKey:
                                                  'formations.form.section2.price_regular',
                                              required: true,
                                            ),
                                          ),
                                          const SizedBox(height: 16),
                                          TextField(
                                            controller: _prixPromo,
                                            keyboardType: const TextInputType
                                                .numberWithOptions(
                                              decimal: true,
                                            ),
                                            decoration: _fieldDec(
                                              labelKey:
                                                  'formations.form.section2.price_promo',
                                              hintKey:
                                                  'formations.form.section2.price_promo_optional',
                                            ),
                                          ),
                                        ],
                                      ),
                                const SizedBox(height: 16),
                                InkWell(
                                  onTap: () async {
                                    final now = DateTime.now();
                                    final d = await showDatePicker(
                                      context: context,
                                      initialDate: _dateFormation ?? now,
                                      firstDate: DateTime(now.year - 5),
                                      lastDate: DateTime(now.year + 10),
                                    );
                                    if (d != null) {
                                      setState(() => _dateFormation = d);
                                    }
                                  },
                                  borderRadius: BorderRadius.circular(8),
                                  child: InputDecorator(
                                    decoration: _fieldDec(
                                      labelKey: 'formations.form.section2.date',
                                      required: true,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            _dateFormation == null
                                                ? ''
                                                : DateFormat.yMd().format(
                                                    _dateFormation!,
                                                  ),
                                            style: const TextStyle(
                                              fontSize: 15,
                                              color: _kLabel,
                                            ),
                                          ),
                                        ),
                                        const Icon(
                                          Icons.calendar_today_outlined,
                                          size: 20,
                                          color: _kLabel,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            'formations.form.section3.title'.tr(),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: _kLabel,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _sectionCard(
                            child: _buildOutlineGrid(wide),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            'formations.form.section4.about_title'.tr(),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: _kLabel,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _sectionCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (var i = 0; i < _aboutBlocks.length; i++)
                                  _aboutBlock(i, _aboutBlocks[i], wide),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: OutlinedButton.icon(
                                    onPressed: () {
                                      setState(() {
                                        _aboutBlocks.add(_AboutBlock());
                                      });
                                    },
                                    icon: const Icon(Icons.add, size: 18),
                                    label: Text(
                                      'formations.form.section4.add_description'
                                          .tr(),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: _kIndigo,
                                      side: const BorderSide(color: _kIndigo),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          Row(
                            children: [
                              SizedBox(
                                width: 24,
                                height: 24,
                                child: Checkbox(
                                  value: _publier,
                                  activeColor: _kIndigo,
                                  onChanged: (v) =>
                                      setState(() => _publier = v ?? false),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'formations.form.publish_checkbox'.tr(),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: _kLabel,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: 160,
                            height: 48,
                            child: FilledButton(
                              onPressed: _saving ? null : _save,
                              style: FilledButton.styleFrom(
                                backgroundColor: _kIndigo,
                                foregroundColor: const Color(0xFFFFFFFF),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                textStyle: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              child: Text(
                                _saving
                                    ? 'formations.form.media.uploading'.tr()
                                    : (isNew
                                        ? 'formations.form.create_button'.tr()
                                        : 'formations.form.update_button'.tr()),
                              ),
                            ),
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

  Widget _buildOutlineGrid(bool wide) {
    final rows = <Widget>[];
    for (var i = 0; i < _outline.length; i += 2) {
      final a = _outlineField(i);
      final b = i + 1 < _outline.length
          ? _outlineField(i + 1)
          : const SizedBox.shrink();
      if (wide) {
        rows.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: a),
                const SizedBox(width: 16),
                Expanded(child: b),
              ],
            ),
          ),
        );
      } else {
        rows.add(Padding(padding: const EdgeInsets.only(bottom: 12), child: a));
        if (i + 1 < _outline.length) {
          rows.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: b,
            ),
          );
        }
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...rows,
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: () =>
                setState(() => _outline.add(TextEditingController())),
            icon: const Icon(Icons.add, size: 18),
            label: Text('formations.form.section3.add_outline'.tr()),
            style: OutlinedButton.styleFrom(
              foregroundColor: _kIndigo,
              side: const BorderSide(color: _kIndigo),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _outlineField(int i) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TextField(
            controller: _outline[i],
            decoration: _fieldDec(
              labelKey: 'formations.form.section3.outline_placeholder',
            ).copyWith(
              floatingLabelBehavior: FloatingLabelBehavior.never,
              hintText: 'formations.form.section3.outline_placeholder'.tr(),
            ),
          ),
        ),
        IconButton(
          onPressed: _outline.length > 1
              ? () {
                  setState(() {
                    _outline[i].dispose();
                    _outline.removeAt(i);
                  });
                }
              : null,
          icon: const Icon(Icons.close, color: Color(0xFFDC2626)),
        ),
      ],
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  _DashedBorderPainter({required this.color, required this.radius});
  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(
      Rect.fromLTWH(1, 1, size.width - 2, size.height - 2),
      Radius.circular(radius),
    );
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    const dash = 6.0;
    final path = Path()..addRRect(r);
    final metrics = path.computeMetrics();
    for (final m in metrics) {
      double d = 0;
      while (d < m.length) {
        final e = (d + dash).clamp(0.0, m.length);
        canvas.drawPath(
          m.extractPath(d, e),
          p,
        );
        d += dash * 2;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color;
}
