import 'dart:convert';

import 'package:profexcellent/common/utils/http_handler.dart';
import 'package:profexcellent/features/shared/dashboard/data/models/school_info_model.dart';

class SchoolInfoRepositoryException implements Exception {
  SchoolInfoRepositoryException(this.messageKey);
  final String messageKey;
}

class SchoolInfoRepository {
  Future<SchoolInfoModel> fetchSchoolInfo() async {
    final res = await httpGetWithToken('api/school/info');
    final map = _decode(res.body, res.statusCode);
    return SchoolInfoModel.fromJson(map);
  }

  Future<SchoolInfoModel> updateSchoolInfo(SchoolInfoModel info) async {
    final res = await httpPutWithToken('api/school/info', info.toJson());
    final map = _decode(res.body, res.statusCode);
    return SchoolInfoModel.fromJson(map);
  }

  Map<String, dynamic> _decode(String body, int statusCode) {
    Map<String, dynamic> map = {};
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        map = decoded;
      }
    } catch (_) {}

    if (statusCode != 200 || map['success'] != true) {
      throw SchoolInfoRepositoryException(
        map['message_key']?.toString() ??
            map['message']?.toString() ??
            'app.error.generic',
      );
    }
    final data = map['data'];
    if (data is Map<String, dynamic>) {
      return {'success': true, 'data': data};
    }
    return map;
  }
}

