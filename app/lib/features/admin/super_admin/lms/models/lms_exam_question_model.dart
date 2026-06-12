enum LmsQuestionKind { multipleChoice, trueFalse }

/// Question d’examen ou de quiz (QCM ou Vrai/Faux).
class LmsExamQuestionModel {
  const LmsExamQuestionModel({
    required this.id,
    required this.kind,
    required this.prompt,
    required this.options,
    required this.correctIndices,
  });

  final String id;
  final LmsQuestionKind kind;
  final String prompt;
  /// QCM : 4 libellés ; V/F : deux libellés (ex. Vrai / Faux).
  final List<String> options;
  final Set<int> correctIndices;

  LmsExamQuestionModel copyWith({
    String? id,
    LmsQuestionKind? kind,
    String? prompt,
    List<String>? options,
    Set<int>? correctIndices,
  }) {
    return LmsExamQuestionModel(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      prompt: prompt ?? this.prompt,
      options: options ?? List<String>.from(this.options),
      correctIndices: correctIndices != null
          ? Set<int>.from(correctIndices)
          : Set<int>.from(this.correctIndices),
    );
  }

  static List<String> defaultMcqOptionPlaceholders() =>
      const ['', '', '', ''];

  static List<String> defaultTfOptions() => const ['Vrai', 'Faux'];
}
