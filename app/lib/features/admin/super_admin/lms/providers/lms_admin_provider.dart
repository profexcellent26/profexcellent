import 'package:flutter/material.dart';
import 'package:profexcellent/features/admin/super_admin/lms/models/lms_category_model.dart';
import 'package:profexcellent/features/admin/super_admin/lms/models/lms_chapter_model.dart';
import 'package:profexcellent/features/admin/super_admin/lms/models/lms_coupon_model.dart';
import 'package:profexcellent/features/admin/super_admin/lms/models/lms_course_model.dart';
import 'package:profexcellent/features/admin/super_admin/lms/models/lms_exam_model.dart';
import 'package:profexcellent/features/admin/super_admin/lms/models/lms_exam_question_model.dart';

/// Données LMS admin (catégories / cours / chapitres / examens / quiz / coupons) — locale jusqu’à API.
class LmsAdminProvider extends ChangeNotifier {
  LmsAdminProvider() {
    _categories = _seedCategories();
    _nextId = _categories.length + 1;
    _courses = _seedCourses();
    _chaptersByCourseId = _seedChapters();
    _nextChapterId = 3;
    _examsByCourseId = _seedExams();
    _quizzesByCourseId = _seedQuizzes();
    _nextExamId = 2;
    _nextQuizId = 2;
    _nextQuestionId = 10;
    _coupons = [];
    _nextCouponId = 1;
  }

  late List<LmsCategoryModel> _categories;
  int _nextId = 1;

  late List<LmsCourseModel> _courses;
  late Map<String, List<LmsChapterModel>> _chaptersByCourseId;
  int _nextChapterId = 1;

  late Map<String, List<LmsExamModel>> _examsByCourseId;
  late Map<String, List<LmsExamModel>> _quizzesByCourseId;
  int _nextExamId = 1;
  int _nextQuizId = 1;
  int _nextQuestionId = 1;

  late List<LmsCouponModel> _coupons;
  int _nextCouponId = 1;

  List<LmsCategoryModel> get categories => List.unmodifiable(_categories);

  static List<LmsCategoryModel> _seedCategories() {
    return [
      LmsCategoryModel(
        id: 'PRFX-000001',
        title: 'Création & design',
        featured: true,
        color: const Color(0xFFF43F5E),
        active: true,
        icon: Icons.palette_outlined,
      ),
      LmsCategoryModel(
        id: 'PRFX-000002',
        title: 'Blockchain',
        featured: true,
        color: const Color(0xFF8B5CF6),
        active: true,
        icon: Icons.link,
      ),
      LmsCategoryModel(
        id: 'PRFX-000003',
        title: 'Business & marketing',
        featured: true,
        color: const Color(0xFF0EA5E9),
        active: true,
        icon: Icons.trending_up_outlined,
      ),
      LmsCategoryModel(
        id: 'PRFX-000004',
        title: 'Développement web',
        featured: true,
        color: const Color(0xFF22C55E),
        active: true,
        icon: Icons.code,
      ),
      LmsCategoryModel(
        id: 'PRFX-000005',
        title: 'Data & ingénierie',
        featured: true,
        color: const Color(0xFFF59E0B),
        active: true,
        icon: Icons.analytics_outlined,
      ),
      LmsCategoryModel(
        id: 'PRFX-000006',
        title: 'Développement mobile',
        featured: true,
        color: const Color(0xFFEC4899),
        active: true,
        icon: Icons.phone_android_outlined,
      ),
    ];
  }

  String _formatId(int n) => 'PRFX-${n.toString().padLeft(6, '0')}';

  List<LmsCategoryModel> filtered(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return categories;
    return _categories
        .where((c) =>
            c.title.toLowerCase().contains(q) || c.id.toLowerCase().contains(q))
        .toList();
  }

  LmsCategoryModel? byId(String id) {
    try {
      return _categories.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }

  void addCategory(LmsCategoryModel c) {
    _categories = [
      ..._categories,
      LmsCategoryModel(
        id: _formatId(_nextId++),
        title: c.title,
        featured: c.featured,
        color: c.color,
        active: c.active,
        icon: c.icon,
      ),
    ];
    notifyListeners();
  }

  void updateCategory(String id, LmsCategoryModel c) {
    _categories = _categories
        .map((e) => e.id == id ? c.copyWith(id: id) : e)
        .toList();
    notifyListeners();
  }

  void deleteCategory(String id) {
    _categories = _categories.where((e) => e.id != id).toList();
    notifyListeners();
  }

  void reorder(int oldIndex, int newIndex) {
    if (newIndex > oldIndex) newIndex -= 1;
    final item = _categories.removeAt(oldIndex);
    _categories.insert(newIndex, item);
    notifyListeners();
  }

  // ── Cours (sélection pour chapitres) ─────────────────────────────────────

  List<LmsCourseModel> get courses => List.unmodifiable(_courses);

  static List<LmsCourseModel> _seedCourses() {
    return [
      LmsCourseModel(
        id: 'crs-typography',
        title: 'Typographie',
        categoryName: 'Création & design',
        priceMad: 11,
        thumbnailColor: const Color(0xFF7C3AED),
        thumbnailIcon: Icons.text_fields,
      ),
      LmsCourseModel(
        id: 'crs-design-systems',
        title: 'Design systems — expédition',
        categoryName: 'Création & design',
        priceMad: 13,
        thumbnailColor: const Color(0xFFEC4899),
        thumbnailIcon: Icons.grid_view_outlined,
      ),
      LmsCourseModel(
        id: 'crs-data-science',
        title: 'Data science & machine learning avec Python (débutants)',
        categoryName: 'Data & ingénierie',
        priceMad: 29,
        thumbnailColor: const Color(0xFF0EA5E9),
        thumbnailIcon: Icons.psychology_outlined,
      ),
      LmsCourseModel(
        id: 'crs-shopify',
        title: 'Boutique Shopify & dropshipping',
        categoryName: 'Développement web',
        priceMad: 21,
        thumbnailColor: const Color(0xFF22C55E),
        thumbnailIcon: Icons.storefront_outlined,
      ),
      LmsCourseModel(
        id: 'crs-video',
        title: 'Montage vidéo & motion design',
        categoryName: 'Création & design',
        priceMad: 39,
        thumbnailColor: const Color(0xFFF59E0B),
        thumbnailIcon: Icons.movie_outlined,
      ),
      LmsCourseModel(
        id: 'crs-blockchain',
        title: 'Développement blockchain',
        categoryName: 'Blockchain',
        priceMad: 17,
        thumbnailColor: const Color(0xFF8B5CF6),
        thumbnailIcon: Icons.link,
      ),
    ];
  }

  static Map<String, List<LmsChapterModel>> _seedChapters() {
    return {
      'crs-typography': [
        const LmsChapterModel(
          id: 'PRFX-CH-000001',
          courseId: 'crs-typography',
          title: 'Introduction à la typographie',
          sequence: 2,
          contentCount: 1,
        ),
      ],
      'crs-design-systems': [
        const LmsChapterModel(
          id: 'PRFX-CH-000002',
          courseId: 'crs-design-systems',
          title: 'Fondations du design system',
          sequence: 1,
          contentCount: 3,
        ),
      ],
    };
  }

  LmsCourseModel? courseById(String id) {
    try {
      return _courses.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }

  List<LmsCourseModel> coursesFiltered(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return courses;
    return _courses
        .where((c) =>
            c.title.toLowerCase().contains(q) ||
            c.categoryName.toLowerCase().contains(q) ||
            c.id.toLowerCase().contains(q))
        .toList();
  }

  // ── Chapitres par cours ─────────────────────────────────────────────────

  List<LmsChapterModel> chaptersForCourse(String courseId) {
    final list = _chaptersByCourseId[courseId];
    if (list == null) return const [];
    return List.unmodifiable(list);
  }

  List<LmsChapterModel> chaptersFiltered(String courseId, String query) {
    final rows = List<LmsChapterModel>.from(
      _chaptersByCourseId[courseId] ?? const [],
    );
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return List.unmodifiable(rows);
    return rows
        .where((ch) =>
            ch.title.toLowerCase().contains(q) ||
            ch.id.toLowerCase().contains(q))
        .toList();
  }

  LmsChapterModel? chapterById(String courseId, String chapterId) {
    final list = _chaptersByCourseId[courseId];
    if (list == null) return null;
    try {
      return list.firstWhere((c) => c.id == chapterId);
    } catch (_) {
      return null;
    }
  }

  String _formatChapterId(int n) =>
      'PRFX-CH-${n.toString().padLeft(6, '0')}';

  void addChapter(LmsChapterModel ch) {
    final list = List<LmsChapterModel>.from(
      _chaptersByCourseId[ch.courseId] ?? [],
    );
    list.add(
      LmsChapterModel(
        id: _formatChapterId(_nextChapterId++),
        courseId: ch.courseId,
        title: ch.title,
        sequence: ch.sequence,
        contentCount: ch.contentCount,
      ),
    );
    list.sort((a, b) => a.sequence.compareTo(b.sequence));
    _chaptersByCourseId[ch.courseId] = list;
    notifyListeners();
  }

  void updateChapter(String courseId, String chapterId, LmsChapterModel ch) {
    final list = List<LmsChapterModel>.from(
      _chaptersByCourseId[courseId] ?? [],
    );
    final i = list.indexWhere((e) => e.id == chapterId);
    if (i < 0) return;
    list[i] = ch.copyWith(id: chapterId, courseId: courseId);
    list.sort((a, b) => a.sequence.compareTo(b.sequence));
    _chaptersByCourseId[courseId] = list;
    notifyListeners();
  }

  void deleteChapter(String courseId, String chapterId) {
    final list = (_chaptersByCourseId[courseId] ?? [])
        .where((e) => e.id != chapterId)
        .toList();
    if (list.isEmpty) {
      _chaptersByCourseId.remove(courseId);
    } else {
      _chaptersByCourseId[courseId] = list;
    }
    notifyListeners();
  }

  // ── Examens (par cours) ─────────────────────────────────────────────────

  String _formatExamId(int n) => 'PRFX-EX-${n.toString().padLeft(6, '0')}';
  String _formatQuizId(int n) => 'PRFX-QZ-${n.toString().padLeft(6, '0')}';
  String _allocQuestionId() =>
      'PRFX-QQ-${(_nextQuestionId++).toString().padLeft(6, '0')}';

  static Map<String, List<LmsExamModel>> _seedExams() {
    return {
      'crs-typography': [
        LmsExamModel(
          id: 'PRFX-EX-000001',
          courseId: 'crs-typography',
          title: 'Contrôle — bases de la typographie',
          durationMinutes: 30,
          markPerQuestion: 2,
          passMarks: 6,
          questions: [
            LmsExamQuestionModel(
              id: 'PRFX-QQ-000001',
              kind: LmsQuestionKind.multipleChoice,
              prompt: 'Que désigne le “x-height” ?',
              options: const [
                'Hauteur des capitales',
                'Hauteur du corps des lettres minuscules sans hampe',
                'Largeur du trait',
                'Interlignage',
              ],
              correctIndices: {1},
            ),
          ],
        ),
      ],
    };
  }

  static Map<String, List<LmsExamModel>> _seedQuizzes() {
    return {
      'crs-typography': [
        LmsExamModel(
          id: 'PRFX-QZ-000001',
          courseId: 'crs-typography',
          title: 'Quiz rapide — vocabulaire',
          durationMinutes: 10,
          markPerQuestion: 1,
          passMarks: 2,
          questions: [
            LmsExamQuestionModel(
              id: 'PRFX-QQ-000002',
              kind: LmsQuestionKind.trueFalse,
              prompt: 'Un serif est une empattement.',
              options: LmsExamQuestionModel.defaultTfOptions(),
              correctIndices: {0},
            ),
          ],
        ),
      ],
    };
  }

  List<LmsExamQuestionModel> _normalizeQuestions(
    List<LmsExamQuestionModel> list,
  ) {
    return list
        .map((q) => q.id.isEmpty ? q.copyWith(id: _allocQuestionId()) : q)
        .toList();
  }

  List<LmsExamModel> examsForCourse(String courseId) {
    final list = _examsByCourseId[courseId];
    if (list == null) return const [];
    return List.unmodifiable(list);
  }

  List<LmsExamModel> examsFiltered(String courseId, String query) {
    final rows = List<LmsExamModel>.from(_examsByCourseId[courseId] ?? []);
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return List.unmodifiable(rows);
    return rows
        .where((e) =>
            e.title.toLowerCase().contains(q) ||
            e.id.toLowerCase().contains(q))
        .toList();
  }

  LmsExamModel? examById(String courseId, String examId) {
    final list = _examsByCourseId[courseId];
    if (list == null) return null;
    try {
      return list.firstWhere((e) => e.id == examId);
    } catch (_) {
      return null;
    }
  }

  void addExam(LmsExamModel e) {
    final id = _formatExamId(_nextExamId++);
    final normalized = _normalizeQuestions(e.questions);
    final exam = LmsExamModel(
      id: id,
      courseId: e.courseId,
      title: e.title,
      durationMinutes: e.durationMinutes,
      markPerQuestion: e.markPerQuestion,
      passMarks: e.passMarks,
      questions: normalized,
    );
    final list = List<LmsExamModel>.from(_examsByCourseId[e.courseId] ?? []);
    list.add(exam);
    _examsByCourseId[e.courseId] = list;
    notifyListeners();
  }

  void updateExam(String courseId, String examId, LmsExamModel e) {
    final list = List<LmsExamModel>.from(_examsByCourseId[courseId] ?? []);
    final i = list.indexWhere((x) => x.id == examId);
    if (i < 0) return;
    final normalized = _normalizeQuestions(e.questions);
    list[i] = LmsExamModel(
      id: examId,
      courseId: courseId,
      title: e.title,
      durationMinutes: e.durationMinutes,
      markPerQuestion: e.markPerQuestion,
      passMarks: e.passMarks,
      questions: normalized,
    );
    _examsByCourseId[courseId] = list;
    notifyListeners();
  }

  void deleteExam(String courseId, String examId) {
    final list = (_examsByCourseId[courseId] ?? [])
        .where((e) => e.id != examId)
        .toList();
    if (list.isEmpty) {
      _examsByCourseId.remove(courseId);
    } else {
      _examsByCourseId[courseId] = list;
    }
    notifyListeners();
  }

  // ── Quiz (par cours) ────────────────────────────────────────────────────

  List<LmsExamModel> quizzesForCourse(String courseId) {
    final list = _quizzesByCourseId[courseId];
    if (list == null) return const [];
    return List.unmodifiable(list);
  }

  List<LmsExamModel> quizzesFiltered(String courseId, String query) {
    final rows = List<LmsExamModel>.from(_quizzesByCourseId[courseId] ?? []);
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return List.unmodifiable(rows);
    return rows
        .where((e) =>
            e.title.toLowerCase().contains(q) ||
            e.id.toLowerCase().contains(q))
        .toList();
  }

  LmsExamModel? quizById(String courseId, String quizId) {
    final list = _quizzesByCourseId[courseId];
    if (list == null) return null;
    try {
      return list.firstWhere((e) => e.id == quizId);
    } catch (_) {
      return null;
    }
  }

  void addQuiz(LmsExamModel e) {
    final id = _formatQuizId(_nextQuizId++);
    final normalized = _normalizeQuestions(e.questions);
    final quiz = LmsExamModel(
      id: id,
      courseId: e.courseId,
      title: e.title,
      durationMinutes: e.durationMinutes,
      markPerQuestion: e.markPerQuestion,
      passMarks: e.passMarks,
      questions: normalized,
    );
    final list = List<LmsExamModel>.from(_quizzesByCourseId[e.courseId] ?? []);
    list.add(quiz);
    _quizzesByCourseId[e.courseId] = list;
    notifyListeners();
  }

  void updateQuiz(String courseId, String quizId, LmsExamModel e) {
    final list = List<LmsExamModel>.from(_quizzesByCourseId[courseId] ?? []);
    final i = list.indexWhere((x) => x.id == quizId);
    if (i < 0) return;
    final normalized = _normalizeQuestions(e.questions);
    list[i] = LmsExamModel(
      id: quizId,
      courseId: courseId,
      title: e.title,
      durationMinutes: e.durationMinutes,
      markPerQuestion: e.markPerQuestion,
      passMarks: e.passMarks,
      questions: normalized,
    );
    _quizzesByCourseId[courseId] = list;
    notifyListeners();
  }

  void deleteQuiz(String courseId, String quizId) {
    final list = (_quizzesByCourseId[courseId] ?? [])
        .where((e) => e.id != quizId)
        .toList();
    if (list.isEmpty) {
      _quizzesByCourseId.remove(courseId);
    } else {
      _quizzesByCourseId[courseId] = list;
    }
    notifyListeners();
  }

  // ── Coupons ─────────────────────────────────────────────────────────────

  List<LmsCouponModel> get coupons => List.unmodifiable(_coupons);

  String _formatCouponId(int n) => 'PRFX-CP-${n.toString().padLeft(6, '0')}';

  List<LmsCouponModel> couponsFiltered(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return coupons;
    return _coupons
        .where((c) =>
            c.code.toLowerCase().contains(q) ||
            c.id.toLowerCase().contains(q))
        .toList();
  }

  LmsCouponModel? couponById(String id) {
    try {
      return _coupons.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }

  bool codeExists(String code, {String? excludeId}) {
    final u = code.trim().toUpperCase();
    return _coupons.any(
      (c) => c.id != excludeId && c.code.toUpperCase() == u,
    );
  }

  void addCoupon(LmsCouponModel c) {
    final id = _formatCouponId(_nextCouponId++);
    _coupons = [
      ..._coupons,
      LmsCouponModel(
        id: id,
        code: c.code,
        discountType: c.discountType,
        discountValue: c.discountValue,
        validFrom: c.validFrom,
        validUntil: c.validUntil,
        scope: c.scope,
        courseId: c.courseId,
        active: c.active,
      ),
    ];
    notifyListeners();
  }

  void updateCoupon(String id, LmsCouponModel c) {
    _coupons = _coupons
        .map((e) => e.id == id ? c.copyWith(id: id) : e)
        .toList();
    notifyListeners();
  }

  void deleteCoupon(String id) {
    _coupons = _coupons.where((e) => e.id != id).toList();
    notifyListeners();
  }
}
