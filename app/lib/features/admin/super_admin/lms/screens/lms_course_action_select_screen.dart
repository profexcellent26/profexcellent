import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/features/admin/super_admin/lms/models/lms_course_model.dart';
import 'package:profexcellent/features/admin/super_admin/lms/providers/lms_admin_provider.dart';

/// Tableau « choisir un cours » (chapitres, examens, quiz, etc.).
class LmsCourseActionSelectScreen extends StatefulWidget {
  const LmsCourseActionSelectScreen({
    super.key,
    required this.appBarTitleKey,
    required this.breadcrumbTailKey,
    required this.searchHintKey,
    required this.emptyHintKey,
    required this.actionLabelKey,
    required this.pathForCourse,
  });

  final String appBarTitleKey;
  final String breadcrumbTailKey;
  final String searchHintKey;
  final String emptyHintKey;
  final String actionLabelKey;
  final String Function(String courseId) pathForCourse;

  @override
  State<LmsCourseActionSelectScreen> createState() =>
      _LmsCourseActionSelectScreenState();
}

class _LmsCourseActionSelectScreenState
    extends State<LmsCourseActionSelectScreen> {
  final _search = TextEditingController();
  static const int _pageSize = 10;
  int _page = 0;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<LmsAdminProvider>();
    final all = prov.coursesFiltered(_search.text);
    final total = all.length;
    final pageCount = total == 0 ? 1 : (total + _pageSize - 1) ~/ _pageSize;
    final page = _page.clamp(0, pageCount - 1);
    final from = total == 0 ? 0 : page * _pageSize + 1;
    final to = total == 0 ? 0 : ((page + 1) * _pageSize).clamp(0, total);
    final slice = all.sublist(
      page * _pageSize,
      (page + 1) * _pageSize > total ? total : (page + 1) * _pageSize,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.appBarTitleKey.tr()),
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
          Text(
            'Dashboard › ${widget.breadcrumbTailKey.tr()}',
            style: TextStyle(
              fontSize: 13,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _search,
            onChanged: (_) => setState(() => _page = 0),
            decoration: InputDecoration(
              hintText: widget.searchHintKey.tr(),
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
          const SizedBox(height: AppSpacing.md),
          if (slice.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  widget.emptyHintKey.tr(),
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
                  DataColumn(label: Text('lms.courses.col_thumb'.tr())),
                  DataColumn(label: Text('lms.courses.col_name'.tr())),
                  DataColumn(label: Text('lms.courses.col_category'.tr())),
                  DataColumn(label: Text('lms.courses.col_price'.tr())),
                  DataColumn(label: Text('lms.categories.col_action'.tr())),
                ],
                rows: [
                  for (final LmsCourseModel c in slice)
                    DataRow(
                      cells: [
                        DataCell(
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: Container(
                              width: 56,
                              height: 36,
                              color: c.thumbnailColor.withValues(alpha: 0.85),
                              child: Icon(
                                c.thumbnailIcon,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                          ),
                        ),
                        DataCell(
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 280),
                            child: Text(
                              c.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        DataCell(Text(c.categoryName)),
                        DataCell(
                          Text(
                            '${c.priceMad.toStringAsFixed(0)}${'lms.courses.mad_suffix'.tr()}',
                          ),
                        ),
                        DataCell(
                          OutlinedButton(
                            onPressed: () => context.push(
                              widget.pathForCourse(c.id),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              side: BorderSide(color: AppColors.primary),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: Text(widget.actionLabelKey.tr()),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          if (total > 0) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'lms.courses.showing'.tr(
                      namedArgs: {
                        'from': '$from',
                        'to': '$to',
                        'total': '$total',
                      },
                    ),
                    style: TextStyle(
                      fontSize: 13,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                for (var p = 0; p < pageCount; p++)
                  Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: Material(
                      color: p == page
                          ? AppColors.primary
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(6),
                      child: InkWell(
                        onTap: () => setState(() => _page = p),
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          width: 32,
                          height: 32,
                          alignment: Alignment.center,
                          child: Text(
                            '${p + 1}',
                            style: TextStyle(
                              color: p == page ? Colors.white : null,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
