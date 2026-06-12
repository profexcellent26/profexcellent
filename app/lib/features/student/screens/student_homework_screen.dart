import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/features/student/controllers/student_homework_controller.dart';
import 'package:profexcellent/features/student/models/homework_model.dart';
import 'package:profexcellent/features/student/screens/student_homework_detail_sheet.dart';
import 'package:profexcellent/features/student/widgets/homework_card.dart';
import 'package:shimmer/shimmer.dart';

const Color _kBrandPurple = Color(0xFF534AB7);
const Color _kBg = Color(0xFFF5F4F8);

/// Homework list with filters (centre élève).
class StudentHomeworkScreen extends StatefulWidget {
  const StudentHomeworkScreen({super.key});

  @override
  State<StudentHomeworkScreen> createState() => _StudentHomeworkScreenState();
}

class _StudentHomeworkScreenState extends State<StudentHomeworkScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  static const _filters = ['all', 'pending', 'submitted', 'overdue'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final c = context.read<StudentHomeworkController>();
      final i = _filters.indexOf(c.activeFilter);
      if (i >= 0 && _tabController.index != i) {
        _tabController.index = i;
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Widget _skeletonCard() {
    final base = Colors.grey.shade300;
    final hi = Colors.grey.shade100;
    return Shimmer.fromColors(
      baseColor: base,
      highlightColor: hi,
      child: Container(
        height: 132,
        decoration: BoxDecoration(
          color: base,
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  String _emptyMessage(String filter) {
    switch (filter) {
      case 'pending':
        return 'No pending homework.';
      case 'submitted':
        return 'No submitted homework yet.';
      case 'overdue':
        return 'No overdue homework.';
      default:
        return 'No homework assigned.';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        title: const Text('Homework'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: Consumer<StudentHomeworkController>(
            builder: (context, ctrl, _) {
              return Material(
                color: Colors.white,
                child: TabBar(
                  controller: _tabController,
                  onTap: (index) {
                    ctrl.filterBy(_filters[index]);
                  },
                  isScrollable: true,
                  labelColor: _kBrandPurple,
                  unselectedLabelColor: Colors.grey.shade600,
                  indicatorColor: _kBrandPurple,
                  tabs: [
                    _tabLabel(context, ctrl, 'All', 'all', Colors.black87),
                    _tabLabel(context, ctrl, 'Pending', 'pending', Colors.black87),
                    _tabLabel(
                        context, ctrl, 'Submitted', 'submitted', Colors.black87),
                    _tabLabel(context, ctrl, 'Overdue', 'overdue', Colors.red),
                  ],
                ),
              );
            },
          ),
        ),
      ),
      body: Consumer<StudentHomeworkController>(
        builder: (context, ctrl, _) {
          if (ctrl.isLoading && ctrl.homework.isEmpty) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                _skeletonCard(),
                const SizedBox(height: 12),
                _skeletonCard(),
                const SizedBox(height: 12),
                _skeletonCard(),
              ],
            );
          }

          if (ctrl.error != null && ctrl.homework.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, size: 48, color: Colors.red),
                    const SizedBox(height: 12),
                    Text(
                      'Could not load homework',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => ctrl.loadHomework(),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          final list = ctrl.filteredHomework;
          final filter = ctrl.activeFilter;

          return RefreshIndicator(
            color: _kBrandPurple,
            onRefresh: () => ctrl.refresh(),
            child: list.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(
                        height: MediaQuery.of(context).size.height * 0.35,
                        child: Center(
                          child: Text(
                            _emptyMessage(filter),
                            style: TextStyle(color: Colors.grey.shade600),
                          ),
                        ),
                      ),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, i) {
                      final h = list[i];
                      return HomeworkCard(
                        homework: h,
                        onTap: () => _openDetail(context, h),
                      );
                    },
                  ),
          );
        },
      ),
    );
  }

  Widget _tabLabel(
    BuildContext context,
    StudentHomeworkController ctrl,
    String title,
    String key,
    Color titleColor,
  ) {
    final n = ctrl.countForFilter(key);
    return Tab(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: TextStyle(color: titleColor, fontSize: 13)),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$n',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openDetail(BuildContext context, HomeworkModel h) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StudentHomeworkDetailSheet(
        homeworkId: h.id,
        preview: h,
      ),
    );
    if (context.mounted) {
      await context.read<StudentHomeworkController>().refresh();
    }
  }
}
