import 'package:profexcellent/features/admin/super_admin/lms/models/lms_exam_question_model.dart';

/// Évaluation notée (examen ou quiz) rattachée à un cours en ligne.
class LmsExamModel {
  const LmsExamModel({
    required this.id,
    required this.courseId,
    required this.title,
    required this.durationMinutes,
    required this.markPerQuestion,
    required this.passMarks,
    required this.questions,
  });

  final String id;
  final String courseId;
  final String title;
  final int durationMinutes;
  final double markPerQuestion;
  final double passMarks;
  final List<LmsExamQuestionModel> questions;

  int get totalQuestions => questions.length;

  LmsExamModel copyWith({
    String? id,
    String? courseId,
    String? title,
    int? durationMinutes,
    double? markPerQuestion,
    double? passMarks,
    List<LmsExamQuestionModel>? questions,
  }) {
    return LmsExamModel(
      id: id ?? this.id,
      courseId: courseId ?? this.courseId,
      title: title ?? this.title,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      markPerQuestion: markPerQuestion ?? this.markPerQuestion,
      passMarks: passMarks ?? this.passMarks,
      questions: questions ?? List<LmsExamQuestionModel>.from(this.questions),
    );
  }
}

/// Alias sémantique : mêmes champs que [LmsExamModel].
typedef LmsQuizModel = LmsExamModel;
