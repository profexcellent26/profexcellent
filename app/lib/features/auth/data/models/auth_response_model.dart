import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/auth/data/models/auth_user_model.dart';

@immutable
class AuthResponseModel {
  const AuthResponseModel({
    required this.user,
    required this.accessToken,
    this.refreshToken,
    this.schoolId,
  });

  final AuthUserModel user;
  final String accessToken;
  final String? refreshToken;
  final String? schoolId;
}
