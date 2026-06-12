import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/features/admin/super_admin/lms/models/lms_category_model.dart';
import 'package:profexcellent/features/admin/super_admin/lms/providers/lms_admin_provider.dart';

class LmsCategoriesListScreen extends StatefulWidget {
  const LmsCategoriesListScreen({super.key});

  @override
  State<LmsCategoriesListScreen> createState() =>
      _LmsCategoriesListScreenState();
}

class _LmsCategoriesListScreenState extends State<LmsCategoriesListScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String _hex(Color c) {
    final r = (c.r * 255.0).round().clamp(0, 255);
    final g = (c.g * 255.0).round().clamp(0, 255);
    final b = (c.b * 255.0).round().clamp(0, 255);
    return '#${r.toRadixString(16).padLeft(2, '0')}${g.toRadixString(16).padLeft(2, '0')}${b.toRadixString(16).padLeft(2, '0')}'
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<LmsAdminProvider>();
    final rows = prov.filtered(_search.text);

    return Scaffold(
      appBar: AppBar(
        title: Text('lms.categories.title'.tr()),
        automaticallyImplyLeading: false,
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
          Row(
            children: [
              FilledButton.icon(
                onPressed: () => context.push('/admin/lms/category/new'),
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
                label: Text('lms.categories.new'.tr()),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'lms.categories.search_hint'.tr(),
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
                  DataColumn(label: Text('#')),
                  DataColumn(label: Text('lms.categories.col_title'.tr())),
                  DataColumn(label: Text('lms.categories.col_featured'.tr())),
                  DataColumn(label: Text('lms.categories.col_color'.tr())),
                  DataColumn(label: Text('lms.categories.col_status'.tr())),
                  DataColumn(label: Text('lms.categories.col_action'.tr())),
                ],
                rows: List.generate(rows.length, (i) {
                  final LmsCategoryModel c = rows[i];
                  return DataRow(
                    cells: [
                      DataCell(Text('${i + 1}')),
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(c.icon, size: 20, color: c.color),
                            const SizedBox(width: 8),
                            Text(c.title),
                          ],
                        ),
                      ),
                      DataCell(
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            c.featured
                                ? 'lms.categories.featured_yes'.tr()
                                : 'app.no'.tr(),
                            style: const TextStyle(
                              color: Colors.green,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                color: c.color,
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: Colors.black12),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(_hex(c.color)),
                          ],
                        ),
                      ),
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.circle,
                              size: 10,
                              color: c.active ? Colors.green : AppColors.outlineLight,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              c.active
                                  ? 'lms.categories.status_active'.tr()
                                  : 'app.inactive'.tr(),
                            ),
                          ],
                        ),
                      ),
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit_outlined,
                                  color: Colors.orange, size: 20),
                              onPressed: () => context.push(
                                '/admin/lms/category/${c.id}/edit',
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline,
                                  color: Colors.red, size: 20),
                              onPressed: () {
                                prov.deleteCategory(c.id);
                              },
                            ),
                            Builder(
                              builder: (ctx) {
                                final idx =
                                    prov.categories.indexWhere((x) => x.id == c.id);
                                return Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: Icon(
                                        Icons.keyboard_arrow_up,
                                        color: Colors.grey.shade700,
                                        size: 22,
                                      ),
                                      tooltip: 'lms.categories.reorder'.tr(),
                                      onPressed: idx > 0
                                          ? () => prov.reorder(idx, idx - 1)
                                          : null,
                                    ),
                                    IconButton(
                                      icon: Icon(
                                        Icons.keyboard_arrow_down,
                                        color: Colors.grey.shade700,
                                        size: 22,
                                      ),
                                      tooltip: 'lms.categories.reorder'.tr(),
                                      onPressed: idx >= 0 &&
                                              idx < prov.categories.length - 1
                                          ? () => prov.reorder(idx, idx + 2)
                                          : null,
                                    ),
                                  ],
                                );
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
