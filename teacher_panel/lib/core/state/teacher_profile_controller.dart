import 'package:flutter/foundation.dart';

import '../../features/profile/teacher_profile_service.dart';

/// Cached teacher profile (name + photo) for shell UI.
class TeacherProfileController extends ChangeNotifier {
  TeacherProfileController(this._service);

  final TeacherProfileService _service;

  bool _loading = false;
  bool _loaded = false;
  String? _photoUrl;
  String? _prenom;
  String? _nom;

  bool get isLoading => _loading;
  String? get photoUrl => _photoUrl;

  String? get displayName {
    final full = [_prenom, _nom].where((p) => p != null && p.trim().isNotEmpty).join(' ').trim();
    return full.isEmpty ? null : full;
  }

  Future<void> loadIfNeeded() async {
    if (_loaded || _loading) return;
    _loading = true;
    notifyListeners();
    try {
      final data = await _service.fetch();
      _photoUrl = data['photo_url']?.toString();
      if (_photoUrl != null && _photoUrl!.trim().isEmpty) _photoUrl = null;
      _prenom = data['prenom']?.toString();
      _nom = data['nom']?.toString();
      _loaded = true;
    } catch (_) {
      // Keep initials fallback when profile cannot be loaded.
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> refresh() async {
    _loaded = false;
    await loadIfNeeded();
  }

  void clear() {
    _loaded = false;
    _loading = false;
    _photoUrl = null;
    _prenom = null;
    _nom = null;
    notifyListeners();
  }
}
