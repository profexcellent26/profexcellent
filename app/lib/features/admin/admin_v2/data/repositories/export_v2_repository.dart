import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/locator.dart';

class ExportFileResult {
  ExportFileResult(
      {required this.bytes, required this.filename, required this.mimeType});
  final Uint8List bytes;
  final String filename;
  final String mimeType;
}

class ExportV2Repository {
  ExportV2Repository({ProfSchoolApiClient? client})
      : _client = client ?? locator<ProfSchoolApiClient>();

  final ProfSchoolApiClient _client;

  Future<ExportFileResult> getEtudiantsPdf({Map<String, dynamic>? query}) =>
      _download('/v2/export/etudiants/pdf', query, 'etudiants.pdf',
          'application/pdf');
  Future<ExportFileResult> getEtudiantsExcel({Map<String, dynamic>? query}) =>
      _download('/v2/export/etudiants/excel', query, 'etudiants.xlsx',
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
  Future<ExportFileResult> getPaiementsPdf({Map<String, dynamic>? query}) =>
      _download('/v2/export/paiements/pdf', query, 'paiements.pdf',
          'application/pdf');
  Future<ExportFileResult> getPaiementsExcel({Map<String, dynamic>? query}) =>
      _download('/v2/export/paiements/excel', query, 'paiements.xlsx',
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
  Future<ExportFileResult> getPresencesPdf({Map<String, dynamic>? query}) =>
      _download('/v2/export/presences/pdf', query, 'presences.pdf',
          'application/pdf');
  Future<ExportFileResult> getPresencesExcel({Map<String, dynamic>? query}) =>
      _download('/v2/export/presences/excel', query, 'presences.xlsx',
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
  Future<ExportFileResult> getDepensesPdf({Map<String, dynamic>? query}) =>
      _download('/v2/depenses/pdf', query, 'depenses.pdf', 'application/pdf');
  Future<ExportFileResult> getRapportGeneralPdf(
          {Map<String, dynamic>? query}) =>
      _download('/v2/export/rapport-general/pdf', query, 'rapport-general.pdf',
          'application/pdf');

  Future<ExportFileResult> _download(
    String path,
    Map<String, dynamic>? query,
    String fallbackFilename,
    String fallbackMimeType,
  ) async {
    final res = await _client.dio.get<List<int>>(
      path,
      queryParameters: query,
      options: Options(responseType: ResponseType.bytes),
    );
    final bytes = Uint8List.fromList((res.data ?? <int>[]));
    final disposition = res.headers.value('content-disposition') ?? '';
    final mime = res.headers.value('content-type') ?? fallbackMimeType;
    final filename = _extractFilename(disposition) ?? fallbackFilename;
    return ExportFileResult(bytes: bytes, filename: filename, mimeType: mime);
  }

  String? _extractFilename(String contentDisposition) {
    final idx = contentDisposition.indexOf('filename=');
    if (idx < 0) return null;
    return contentDisposition.substring(idx + 9).replaceAll('"', '').trim();
  }
}
