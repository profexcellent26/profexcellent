import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/features/admin/super_admin/lms/models/lms_category_model.dart';
import 'package:profexcellent/features/admin/super_admin/lms/providers/lms_admin_provider.dart';

class LmsCategoryFormScreen extends StatefulWidget {
  const LmsCategoryFormScreen({super.key, this.categoryId});

  final String? categoryId;

  @override
  State<LmsCategoryFormScreen> createState() => _LmsCategoryFormScreenState();
}

class _LmsCategoryFormScreenState extends State<LmsCategoryFormScreen> {
  final _titleCtrl = TextEditingController();
  Color _color = const Color(0xFF5B21B6);
  IconData _icon = Icons.category_outlined;
  bool _featuredHome = true;

  static const _swatches = [
    Color(0xFF5B21B6),
    Color(0xFF7C3AED),
    Color(0xFFA78BFA),
    Color(0xFFEC4899),
    Color(0xFFF97316),
    Color(0xFFEAB308),
    Color(0xFF22C55E),
    Color(0xFF0EA5E9),
    Color(0xFF9CA3AF),
  ];

  static const _icons = [
    Icons.palette_outlined,
    Icons.link,
    Icons.trending_up_outlined,
    Icons.code,
    Icons.analytics_outlined,
    Icons.phone_android_outlined,
    Icons.school_outlined,
    Icons.menu_book_outlined,
  ];

  @override
  void initState() {
    super.initState();
    final id = widget.categoryId;
    if (id != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final c = context.read<LmsAdminProvider>().byId(id);
        if (c != null && mounted) {
          setState(() {
            _titleCtrl.text = c.title;
            _color = c.color;
            _icon = c.icon;
            _featuredHome = c.featured;
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  String _hex(Color c) {
    final r = (c.r * 255.0).round().clamp(0, 255);
    final g = (c.g * 255.0).round().clamp(0, 255);
    final b = (c.b * 255.0).round().clamp(0, 255);
    return '#${r.toRadixString(16).padLeft(2, '0')}${g.toRadixString(16).padLeft(2, '0')}${b.toRadixString(16).padLeft(2, '0')}'
        .toUpperCase();
  }

  void _submit() {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) return;

    final prov = context.read<LmsAdminProvider>();
    final model = LmsCategoryModel(
      id: widget.categoryId ?? '',
      title: title,
      featured: _featuredHome,
      color: _color,
      active: true,
      icon: _icon,
    );

    if (widget.categoryId != null) {
      prov.updateCategory(widget.categoryId!, model);
    } else {
      prov.addCategory(model);
    }
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.categoryId != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEdit
              ? 'lms.categories.form.edit_title'.tr()
              : 'lms.categories.new'.tr(),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        actions: [
          TextButton.icon(
            onPressed: () => setState(() {}),
            icon: const Icon(Icons.refresh, size: 18),
            label: Text('lms.categories.refresh'.tr()),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Text(
            'lms.categories.form.title'.tr(),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _titleCtrl,
            maxLength: 60,
            decoration: InputDecoration(
              hintText: 'lms.categories.form.title_hint'.tr(),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              counterText: '${_titleCtrl.text.length}/60',
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'lms.categories.form.color'.tr(),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: _swatches.map((c) {
              final sel = c == _color;
              return GestureDetector(
                onTap: () => setState(() => _color = c),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: c,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: sel ? Colors.black : Colors.transparent,
                      width: 3,
                    ),
                    boxShadow: sel
                        ? [
                            BoxShadow(
                              color: c.withValues(alpha: 0.5),
                              blurRadius: 8,
                            ),
                          ]
                        : null,
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Text('${'lms.categories.form.selected_color'.tr()} : '),
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: _color,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.black12),
                ),
              ),
              const SizedBox(width: 8),
              Text(_hex(_color)),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'lms.categories.form.icon'.tr(),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _icons.map((ic) {
              final sel = ic == _icon;
              return InkWell(
                onTap: () => setState(() => _icon = ic),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: sel ? AppColors.primary : Colors.grey.shade300,
                      width: sel ? 2 : 1,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(ic, color: AppColors.primary),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300, width: 1.5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Icon(Icons.cloud_upload_outlined,
                    size: 40, color: AppColors.primary),
                const SizedBox(height: 8),
                Text(
                  '150 × 150',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(
                  'lms.categories.form.upload_hint'.tr(),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('lms.categories.form.featured_home'.tr()),
            value: _featuredHome,
            onChanged: (v) => setState(() => _featuredHome = v),
          ),
          const SizedBox(height: AppSpacing.lg),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: FilledButton.icon(
              onPressed: _submit,
              icon: Icon(isEdit ? Icons.check : Icons.add, size: 18),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              label: Text(
                isEdit
                    ? 'lms.categories.form.save'.tr()
                    : 'lms.categories.form.create'.tr(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
