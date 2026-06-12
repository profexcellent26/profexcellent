import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/features/student/controllers/student_lessons_controller.dart';
import 'package:profexcellent/features/student/widgets/lesson_card.dart';
import 'package:shimmer/shimmer.dart';

const Color _kBrandPurple = Color(0xFF534AB7);
const Color _kLessonsBg = Color(0xFFF5F4F8);

/// Teacher-published lessons list (`/student/lessons`).
class StudentLessonsScreen extends StatefulWidget {
  const StudentLessonsScreen({super.key});

  @override
  State<StudentLessonsScreen> createState() => _StudentLessonsScreenState();
}

class _StudentLessonsScreenState extends State<StudentLessonsScreen> {
  bool _searchOpen = false;
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Widget _shimmerLine(double h, {double? w}) {
    final base = Colors.grey.shade300;
    final hi = Colors.grey.shade100;
    return Shimmer.fromColors(
      baseColor: base,
      highlightColor: hi,
      child: Container(
        width: w ?? double.infinity,
        height: h,
        decoration: BoxDecoration(
          color: base,
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }

  Widget _skeletonBody() {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: 8,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, __) => SizedBox(
        height: 88,
        child: Row(
          children: [
            _shimmerLine(88, w: 4),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _shimmerLine(18),
                  const SizedBox(height: 10),
                  _shimmerLine(14),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<StudentLessonsController>();

    return Scaffold(
      backgroundColor: _kLessonsBg,
      appBar: AppBar(
        title: const Text('Lessons'),
        actions: [
          IconButton(
            tooltip: 'Search',
            icon: Icon(_searchOpen ? Icons.close : Icons.search),
            onPressed: () {
              setState(() {
                _searchOpen = !_searchOpen;
                if (!_searchOpen) {
                  _searchCtrl.clear();
                  ctrl.setSearchQuery('');
                }
              });
            },
          ),
        ],
        bottom: _searchOpen
            ? PreferredSize(
                preferredSize: const Size.fromHeight(52),
                child: Padding(
                  padding:
                      const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: TextField(
                    controller: _searchCtrl,
                    decoration: InputDecoration(
                      hintText: 'Search lessons…',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      prefixIcon: const Icon(Icons.search, size: 22),
                    ),
                    onChanged: ctrl.setSearchQuery,
                  ),
                ),
              )
            : null,
      ),
      body: ctrl.error != null && ctrl.lessons.isEmpty && !ctrl.isLoading
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, size: 48),
                    const SizedBox(height: 12),
                    Text('Could not load lessons\n${ctrl.error}',
                        textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => ctrl.loadLessons(),
                      style: FilledButton.styleFrom(
                          backgroundColor: _kBrandPurple),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              color: _kBrandPurple,
              onRefresh: () => ctrl.refresh(),
              child: ctrl.isLoading && ctrl.lessons.isEmpty
                  ? _skeletonBody()
                  : CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  FilterChip(
                                    label: const Text('All'),
                                    selected:
                                        ctrl.selectedGroupFilter == null,
                                    selectedColor:
                                        _kBrandPurple.withValues(alpha: 0.25),
                                    checkmarkColor: _kBrandPurple,
                                    labelStyle: TextStyle(
                                      color: ctrl.selectedGroupFilter == null
                                          ? _kBrandPurple
                                          : Colors.black87,
                                      fontWeight:
                                          ctrl.selectedGroupFilter == null
                                              ? FontWeight.w600
                                              : FontWeight.w400,
                                    ),
                                    onSelected: (v) {
                                      if (v) ctrl.filterByGroup(null);
                                    },
                                  ),
                                  ...ctrl.groupOptions().map((g) {
                                    final sel =
                                        ctrl.selectedGroupFilter == g.id;
                                    return Padding(
                                      padding: const EdgeInsets.only(left: 8),
                                      child: FilterChip(
                                        label: Text(
                                          g.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        selected: sel,
                                        selectedColor: _kBrandPurple
                                            .withValues(alpha: 0.25),
                                        checkmarkColor: _kBrandPurple,
                                        labelStyle: TextStyle(
                                          color: sel
                                              ? _kBrandPurple
                                              : Colors.black87,
                                          fontWeight: sel
                                              ? FontWeight.w600
                                              : FontWeight.w400,
                                        ),
                                        onSelected: (v) {
                                          if (v) ctrl.filterByGroup(g.id);
                                        },
                                      ),
                                    );
                                  }),
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (ctrl.filteredLessons.isEmpty)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.menu_book_outlined,
                                      size: 56, color: Colors.grey.shade400),
                                  const SizedBox(height: 12),
                                  Text(
                                    'No lessons yet',
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        else
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                            sliver: SliverList.separated(
                              itemCount: ctrl.filteredLessons.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, i) {
                                final lesson = ctrl.filteredLessons[i];
                                return LessonCard(
                                  lesson: lesson,
                                  variant: LessonCardVariant.lessonsList,
                                  onTap: () => context.push(
                                    '/student/lessons/${lesson.id}',
                                  ),
                                );
                              },
                            ),
                          ),
                      ],
                    ),
            ),
    );
  }
}

typedef EtudiantMesFormationsScreen = StudentLessonsScreen;
