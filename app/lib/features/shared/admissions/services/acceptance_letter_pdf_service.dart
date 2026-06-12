import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:profexcellent/features/shared/admissions/data/models/admission_form_model.dart';

class AcceptanceLetterPdfService {
  static Future<Uint8List> generate({
    required AdmissionFormModel admission,
    String schoolName = 'ProfExcellent',
    String assignedClass = '',
  }) async {
    return compute(_build, _Params(admission, schoolName, assignedClass));
  }

  static Uint8List _build(_Params p) {
    final date = DateFormat('dd MMMM yyyy', 'fr').format(DateTime.now());
    final lines = <String>[
      p.schoolName.toUpperCase(),
      '',
      date,
      '',
      'Madame, Monsieur ${p.admission.fatherName ?? p.admission.motherName ?? ''},',
      '',
      "Nous avons le plaisir de vous informer que la candidature de votre enfant",
      "${p.admission.applicantFullName} a été retenue.",
      '',
      p.assignedClass.isNotEmpty
          ? "Il/Elle est accepté(e) en classe : ${p.assignedClass}"
          : "La classe assignée vous sera communiquée prochainement.",
      '',
      "Documents requis :",
      "  - Acte de naissance",
      "  - Derniers bulletins scolaires",
      "  - Photo d'identité",
      "  - Carnet de vaccination",
      '',
      "Date de rentrée : à confirmer",
      '',
      "Pour toute information complémentaire, veuillez contacter l'administration.",
      '',
      "Le Directeur",
      p.schoolName,
    ];
    final text = lines.join('\n');
    return _minimalPdf(text);
  }

  /// Produces a minimal valid PDF containing plain ASCII text.
  static Uint8List _minimalPdf(String body) {
    final sanitised = body.replaceAll('(', r'\(').replaceAll(')', r'\)');
    final content = '''\
%PDF-1.4
1 0 obj<</Type/Catalog/Pages 2 0 R>>endobj
2 0 obj<</Type/Pages/Kids[3 0 R]/Count 1>>endobj
3 0 obj<</Type/Page/Parent 2 0 R/MediaBox[0 0 595 842]/Contents 4 0 R/Resources<</Font<</F1 5 0 R>>>>>>endobj
4 0 obj<</Length ${_calcStreamLen(sanitised)}>>
stream
BT /F1 12 Tf 50 780 Td 14 TL
${_textCommands(sanitised)}
ET
endstream
endobj
5 0 obj<</Type/Font/Subtype/Type1/BaseFont/Helvetica>>endobj
xref
0 6
0000000000 65535 f\r
trailer<</Size 6/Root 1 0 R>>
startxref
0
%%EOF
''';
    return Uint8List.fromList(content.codeUnits);
  }

  static int _calcStreamLen(String text) {
    return _textCommands(text).length;
  }

  static String _textCommands(String text) {
    final lines = text.split('\n');
    final buf = StringBuffer();
    for (final line in lines) {
      buf.writeln('($line) Tj T*');
    }
    return buf.toString();
  }
}

class _Params {
  const _Params(this.admission, this.schoolName, this.assignedClass);
  final AdmissionFormModel admission;
  final String schoolName;
  final String assignedClass;
}
