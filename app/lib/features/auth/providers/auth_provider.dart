import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:profexcellent/common/data/app_data.dart';
import 'package:profexcellent/features/auth/data/models/auth_response_model.dart';
import 'package:profexcellent/features/auth/data/models/auth_user_model.dart';
import 'package:profexcellent/features/auth/data/repositories/auth_repository.dart';
import 'package:profexcellent/features/shared/chat/providers/chat_provider.dart';
import 'package:profexcellent/features/notifications/providers/notification_provider.dart';
import 'package:profexcellent/features/notifications/services/fcm_service.dart';
import 'package:profexcellent/features/shared/subscriptions/providers/subscription_provider.dart';
import 'package:profexcellent/features/student/services/student_fcm_registration.dart';
import 'package:profexcellent/locator.dart';

enum AuthStatus { initial, loading, authenticated, unauthenticated, error }

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._repository);

  final AuthRepository _repository;

  AuthStatus _status = AuthStatus.initial;
  AuthUserModel? _user;
  String? _errorMessageKey;

  AuthStatus get status => _status;
  AuthUserModel? get user => _user;
  String? get errorMessageKey => _errorMessageKey;

  Future<void> checkAuthStatus() async {
    _status = AuthStatus.loading;
    _errorMessageKey = null;
    notifyListeners();
    try {
      final u = await _repository.getCurrentUser();
      if (u != null) {
        _user = u;
        _status = AuthStatus.authenticated;
      } else {
        _user = null;
        _status = AuthStatus.unauthenticated;
      }
    } catch (_) {
      _user = null;
      _status = AuthStatus.unauthenticated;
    }
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    _status = AuthStatus.loading;
    _errorMessageKey = null;
    notifyListeners();
    try {
      final AuthResponseModel res = await _repository.login(email, password);
      _user = res.user;
      _status = AuthStatus.authenticated;
      _onAuthenticated(_user!);
    } on AuthException catch (e) {
      _errorMessageKey = e.message;
      _status = AuthStatus.error;
    } catch (_) {
      _errorMessageKey = 'app.error.generic';
      _status = AuthStatus.error;
    }
    notifyListeners();
  }

  void _onAuthenticated(AuthUserModel user) {
    try {
      locator<ChatProvider>().initChats(
        user.id,
        user.schoolId ?? '',
        userName: user.name,
        userAvatar: user.avatar,
      );
      locator<FcmService>().initialize();
      if (user.schoolId != null) {
        locator<NotificationProvider>()
            .refreshUnreadCount(user.id);
        if (user.role == 'school_admin') {
          locator<SubscriptionProvider>()
              .loadCurrentSubscription(user.schoolId!);
        }
      }
      if (user.role == 'etudiant') {
        unawaited(StudentFcmRegistration.registerAfterLogin());
      }
    } catch (_) {}
  }

  Future<void> socialLogin(
    String provider,
    String token, {
    String? email,
    String? name,
  }) async {
    _status = AuthStatus.loading;
    _errorMessageKey = null;
    notifyListeners();
    try {
      final AuthResponseModel res = await _repository.socialLogin(
        provider,
        token,
        email: email,
        name: name,
      );
      _user = res.user;
      _status = AuthStatus.authenticated;
      _onAuthenticated(_user!);
    } on AuthException catch (e) {
      _errorMessageKey = e.message;
      _status = AuthStatus.error;
    } catch (_) {
      _errorMessageKey = 'app.error.generic';
      _status = AuthStatus.error;
    }
    notifyListeners();
  }

  Future<void> logout() async {
    try {
      await locator<FcmService>().removeToken();
      await AppData.clearFcmDeviceToken();
      locator<ChatProvider>().disposeStreams();
    } catch (_) {}
    await _repository.logout();
    _user = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  void clearError() {
    if (_status == AuthStatus.error) {
      _status = AuthStatus.unauthenticated;
      _errorMessageKey = null;
      notifyListeners();
    }
  }

  /// Password recovery (forgot-password flow). Does not change [status] / session.
  Future<void> requestPasswordReset(String email) async {
    await _repository.forgotPassword(email);
  }

  Future<void> verifyPasswordResetOtp(String email, String otp) async {
    await _repository.verifyOtp(email, otp);
  }

  Future<void> completePasswordResetWithOtp(
    String email,
    String otp,
    String newPassword,
  ) async {
    await _repository.resetPasswordWithOtp(email, otp, newPassword);
  }
}
