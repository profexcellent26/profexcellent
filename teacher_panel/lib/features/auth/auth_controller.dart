import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/services/storage_service.dart';
import 'data/auth_repository.dart';

class AuthController extends ChangeNotifier {
  AuthController(this._repository);

  final AuthRepository _repository;

  String? _token;
  String? _displayName;
  bool _ready = false;

  bool get isReady => _ready;

  bool get isAuthenticated => _token != null && _token!.isNotEmpty;

  String? get token => _token;

  String? get displayName => _displayName;

  Future<void> restoreSession() async {
    try {
      _token = await _repository.readToken();
      _displayName = await _repository.readDisplayName();
    } finally {
      _ready = true;
      notifyListeners();
    }
  }

  Future<void> login(String email, String password) async {
    final t = await _repository.login(email: email, password: password);
    _token = t;
    _displayName = await _repository.readDisplayName();
    notifyListeners();
  }

  /// Triggers password-reset email/OTP delivery (does not change session).
  Future<void> requestPasswordReset(String email) async {
    await _repository.forgotPassword(email: email);
  }

  /// Registers a teacher, keeps the session (no redirect to login), and returns
  /// the access token after [registerProf] succeeds.
  Future<String> registerAsTeacher({
    required String name,
    required String email,
    required String password,
    required Map<String, dynamic> profilePayload,
  }) async {
    await _repository.registerProf(name: name, email: email, password: password);
    final token = await _repository.readToken();
    if (token == null || token.isEmpty) {
      throw AuthException('Jeton manquant');
    }
    final civilite = '${profilePayload['civilite'] ?? 'M.'}';
    final prenom = '${profilePayload['prenom'] ?? ''}'.trim();
    final nom = '${profilePayload['nom'] ?? ''}'.trim();
    await StorageService.setPendingRegistrationWelcome(
      civilite: civilite,
      prenom: prenom,
      nom: nom,
    );

    unawaited(
      _repository.submitTeacherRegistrationRequest(profilePayload, accessToken: token),
    );
    _token = token;
    _displayName = await _repository.readDisplayName();
    notifyListeners();
    return token;
  }

  Future<void> logout() async {
    _token = null;
    _displayName = null;
    await _repository.clearToken();
    notifyListeners();
  }

  /// Clears local session after a 401 from the API (also invoked by Dio interceptor).
  Future<void> onUnauthorized() async {
    _token = null;
    _displayName = null;
    await _repository.clearToken();
    notifyListeners();
  }
}

final AuthSessionRef authSessionRef = AuthSessionRef();

/// Breaks the Dio ↔ AuthController cycle during composition root setup.
final class AuthSessionRef {
  AuthController? controller;

  String? get token => controller?.token;
}
