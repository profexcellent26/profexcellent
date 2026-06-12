import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/features/admin/super_admin/lms/models/lms_chapter_model.dart';
import 'package:profexcellent/features/admin/super_admin/lms/providers/lms_admin_provider.dart';

class LmsChapterListScreen extends StatefulWidget {
  const LmsChapterListScreen({super.key, required this.courseId});

  final String courseId;

  @override
  State<LmsChapterListScreen> createState() => _LmsChapterListScreenState();
}

class _LmsChapterListScreenState extends State<LmsChapterListScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<LmsAdminProvider>();
    final course = prov.courseById(widget.courseId);
    if (course == null) {
      return Scaffold(
        appBar: AppBar(title: Text('lms.chapters.title'.tr())),
        body: Center(child: Text('lms.chapters.course_not_found'.tr())),
      );
    }

    final rows = prov.chaptersFiltered(widget.courseId, _search.text);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'lms.chapters.appbar_for_course'.tr(
            namedArgs: {'course': course.title},
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/admin/lms/chapters'),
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
            'Dashboard › ${'lms.chapters.breadcrumb_list'.tr()}',
            style: TextStyle(
              fontSize: 13,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              FilledButton.icon(
                onPressed: () => context.push(
                  '/admin/lms/courses/${widget.courseId}/chapters/new',
                ),
                icon: const Icon(Icons.add, size: 18),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                label: Text('lms.chapters.new'.tr()),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'lms.chapters.search_hint'.tr(),
                    isDense: true,
                    suffixIcon: Container(
                      margin: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.search, color: Colors.white),
                        onPressed: () => setState(() {}),
                      ),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (rows.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  'app.empty.subtitle'.tr(),
                  style: TextStyle(color: AppColors.error, fontSize: 14),
                ),
              ),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: WidgetStatePropertyAll(
                  AppColors.primary.withValues(alpha: 0.95),
                ),
                headingTextStyle: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
                columns: [
                  DataColumn(label: Text('lms.chapters.col_number'.tr())),
                  DataColumn(label: Text('lms.chapters.col_title'.tr())),
                  DataColumn(label: Text('lms.chapters.col_sequence'.tr())),
                  DataColumn(label: Text('lms.chapters.col_contents'.tr())),
                  DataColumn(label: Text('lms.chapters.col_action'.tr())),
                ],
                rows: List.generate(rows.length, (i) {
                  final LmsChapterModel ch = rows[i];
                  return DataRow(
                    cells: [
                      DataCell(Text(ch.id)),
                      DataCell(Text(ch.title)),
                      DataCell(Text('${ch.sequence}')),
                      DataCell(Text('${ch.contentCount}')),
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(
                                Icons.edit_outlined,
                                color: Colors.orange,
                                size: 20,
                              ),
                              onPressed: () => context.push(
                                '/admin/lms/courses/${widget.courseId}/chapters/${ch.id}/edit',
                              ),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                                size: 20,
                              ),
                              onPressed: () async {
                                final ok = await showDialog<bool>(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    title: Text('app.confirm'.tr()),
                                    content: Text(
                                      'lms.chapters.delete_confirm'.tr(),
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(ctx, false),
                                        child: Text('app.cancel'.tr()),
                                      ),
                                      FilledButton(
                                        onPressed: () =>
                                            Navigator.pop(ctx, true),
                                        child: Text('app.delete'.tr()),
                                      ),
                                    ],
                                  ),
                                );
                                if (ok == true && context.mounted) {
                                  prov.deleteChapter(widget.courseId, ch.id);
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }
}
