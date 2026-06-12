import 'package:easy_localization/easy_localization.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/formation_categories_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_breadcrumb.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_page_header.dart';

class CategorieFormScreen extends StatefulWidget {
  const CategorieFormScreen({super.key, this.id});
  final String? id;

  @override
  State<CategorieFormScreen> createState() => _CategorieFormScreenState();
}

class _CategorieFormScreenState extends State<CategorieFormScreen> {
  final _repo = FormationCategoriesV2Repository();
  final _titre = TextEditingController();
  bool _featured = false;
  bool _actif = true;
  Color _color = AdminUiColors.primary;
  String _iconUrl = '';
  bool _loading = false;
  bool _saving = false;
  bool _uploadingIcon = false;

  static const _presets = <Color>[
    Color(0xFF4F46E5),
    Color(0xFF7C3AED),
    Color(0xFFA855F7),
    Color(0xFFF43F5E),
    Color(0xFFF97316),
    Color(0xFFEAB308),
    Color(0xFF14B8A6),
    Color(0xFF0EA5E9),
    Color(0xFF374151),
  ];

  @override
  void initState() {
    super.initState();
    if (widget.id != null) {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await _repo.detail(widget.id!);
      final raw = data['data'];
      if (raw is Map && raw['category'] is Map) {
        final c = Map<String, dynamic>.from(raw['category'] as Map);
        final t = '${c['titre_fr'] ?? c['titre_en'] ?? c['titre_ar'] ?? ''}';
        _titre.text = t;
        _iconUrl = '${c['icon_url'] ?? ''}';
        _featured = c['featured'] == 1 || c['featured'] == true;
        _actif = c['actif'] == 1 || c['actif'] == true;
        final hex = '${c['couleur'] ?? '#4F46E5'}'.replaceFirst('#', '');
        try {
          _color = Color(int.parse('FF$hex', radix: 16));
        } catch (_) {}
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _titre.dispose();
    super.dispose();
  }

  String _hex(Color c) {
    final argb = c.toARGB32();
    return '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  Future<void> _pickIcon() async {
    final r = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['png', 'jpg', 'jpeg', 'svg'],
      withData: true,
    );
    if (r == null || r.files.isEmpty) return;
    final f = r.files.first;
    final bytes = f.bytes;
    if (bytes == null) return;
    setState(() => _uploadingIcon = true);
    try {
      final url = await _repo.uploadCategoryIcon(bytes, f.name);
      if (url != null && mounted) {
        setState(() => _iconUrl = url);
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('app.error.generic'.tr())),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('app.error.generic'.tr())),
        );
      }
    } finally {
      if (mounted) setState(() => _uploadingIcon = false);
    }
  }

  Future<void> _save() async {
    if (_titre.text.trim().length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('admin_ui.categories.title_fr_required'.tr())),
      );
      return;
    }
    setState(() => _saving = true);
    final title = _titre.text.trim();
    final payload = {
      'titre_fr': title,
      'titre_en': title,
      'titre_ar': title,
      'couleur': _hex(_color),
      'icon_url': _iconUrl.isEmpty ? null : _iconUrl,
      'featured': _featured,
      'actif': _actif,
    };
    try {
      if (widget.id == null) {
        await _repo.create(payload);
      } else {
        await _repo.update(widget.id!, payload);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('admin_ui.categories.saved_ok'.tr())),
        );
        context.go('/admin/formations/categories');
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('app.error.server'.tr())),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _iconPreview() {
    final url = _iconUrl;
    if (url.isEmpty) {
      return Container(
        width: 96,
        height: 96,
        decoration: BoxDecoration(
          color: AdminUiColors.surfaceMuted,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AdminUiColors.border),
        ),
        child: Icon(
          Icons.image_outlined,
          size: 40,
          color: AdminUiColors.sectionLabel,
        ),
      );
    }
    final lower = url.toLowerCase();
    if (lower.endsWith('.svg')) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SvgPicture.network(
          url,
          width: 96,
          height: 96,
          fit: BoxFit.contain,
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.network(
        url,
        width: 96,
        height: 96,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(
          width: 96,
          height: 96,
          color: AdminUiColors.surfaceMuted,
          child: const Icon(Icons.broken_image_outlined),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.id == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminPageHeader(
          titleKey: isNew
              ? 'admin_ui.shell.categorie_new'
              : 'admin_ui.shell.categorie_edit',
          showRefresh: false,
          breadcrumb: [
            const AdminBreadcrumbItem(
              labelKey: 'admin_ui.breadcrumb.dashboard',
              path: '/admin/dashboard',
            ),
            const AdminBreadcrumbItem(labelKey: 'admin_ui.breadcrumb.courses'),
            const AdminBreadcrumbItem(
              labelKey: 'admin_ui.breadcrumb.categories',
              path: '/admin/formations/categories',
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
                      constraints: const BoxConstraints(maxWidth: 720),
                      child: Card(
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: const BorderSide(color: AdminUiColors.border),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 3,
                                    height: 20,
                                    decoration: BoxDecoration(
                                      color: AdminUiColors.primary,
                                      borderRadius: BorderRadius.circular(1.5),
                                    ),
                                  ),
                                  const SizedBox(width: AdminUiSpacing.sm),
                                  Expanded(
                                    child: Text(
                                      'admin_ui.categories.section_info'.tr(),
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: -0.2,
                                        color: AdminUiColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AdminUiSpacing.md),
                              TextField(
                                controller: _titre,
                                decoration: InputDecoration(
                                  labelText:
                                      'admin_ui.categories.field_title'.tr(),
                                ),
                              ),
                              const SizedBox(height: AdminUiSpacing.lg),
                              Text(
                                'admin_ui.categories.bg_color'.tr(),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: AdminUiSpacing.sm),
                              Wrap(
                                spacing: AdminUiSpacing.sm,
                                runSpacing: AdminUiSpacing.sm,
                                children: _presets.map((c) {
                                  final sel = _hex(c) == _hex(_color);
                                  return Material(
                                    color: const Color(0x00000000),
                                    child: InkWell(
                                      onTap: () => setState(() => _color = c),
                                      customBorder: const CircleBorder(),
                                      child: AnimatedContainer(
                                        duration: AdminUiMotion.fast,
                                        curve:
                                            AdminUiMotion.emphasizedDecelerate,
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: c,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: sel
                                                ? AdminUiColors.textPrimary
                                                : const Color(0x00000000),
                                            width: 3,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: AdminUiSpacing.sm),
                              Row(
                                children: [
                                  Text('admin_ui.categories.selected_color'
                                      .tr()),
                                  const SizedBox(width: AdminUiSpacing.sm),
                                  Container(
                                    width: 28,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      color: _color,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: AdminUiColors.border,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: AdminUiSpacing.sm),
                                  Text(
                                    _hex(_color),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AdminUiSpacing.lg),
                              Text(
                                'admin_ui.categories.icon'.tr(),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: AdminUiSpacing.sm),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _iconPreview(),
                                  const SizedBox(width: AdminUiSpacing.md),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        FilledButton.tonalIcon(
                                          onPressed:
                                              _uploadingIcon ? null : _pickIcon,
                                          icon: _uploadingIcon
                                              ? const SizedBox(
                                                  width: 18,
                                                  height: 18,
                                                  child:
                                                      CircularProgressIndicator(
                                                    strokeWidth: 2,
                                                  ),
                                                )
                                              : const Icon(
                                                  Icons.upload_file_outlined,
                                                  size: 20,
                                                ),
                                          label: Text(
                                            'admin_ui.categories.upload_icon'
                                                .tr(),
                                          ),
                                        ),
                                        const SizedBox(
                                            height: AdminUiSpacing.sm),
                                        Text(
                                          'admin_ui.categories.upload_icon_hint'
                                              .tr(),
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: AdminUiColors.sectionLabel,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AdminUiSpacing.lg),
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  'admin_ui.categories.featured_home'.tr(),
                                ),
                                value: _featured,
                                activeThumbColor: AdminUiColors.primary,
                                onChanged: (v) => setState(() => _featured = v),
                              ),
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text('admin_ui.categories.active'.tr()),
                                value: _actif,
                                activeThumbColor: AdminUiColors.primary,
                                onChanged: (v) => setState(() => _actif = v),
                              ),
                              const SizedBox(height: AdminUiSpacing.lg),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  OutlinedButton(
                                    onPressed: _saving
                                        ? null
                                        : () => context.go(
                                              '/admin/formations/categories',
                                            ),
                                    child: Text('admin_ui.form.cancel'.tr()),
                                  ),
                                  const SizedBox(width: AdminUiSpacing.sm),
                                  FilledButton.icon(
                                    onPressed: _saving ? null : _save,
                                    icon: _saving
                                        ? const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Color(0xFFFFFFFF),
                                            ),
                                          )
                                        : const Icon(Icons.save_outlined,
                                            size: 20),
                                    label: Text('admin_ui.form.save'.tr()),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}
