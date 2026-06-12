import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Persistance locale des sous-sujets par matière (référentiel non couvert par l’API v2).
abstract final class MatiereSubtopicsStore {
  static const _prefsKey = 'prof_matiere_sous_sujets_v1';

  static Future<Map<int, List<String>>> loadAll() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_prefsKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final out = <int, List<String>>{};
      for (final e in map.entries) {
        final id = int.tryParse(e.key);
        if (id == null) continue;
        final v = e.value;
        if (v is List) {
          out[id] = v.map((x) => '$x').toList();
        }
      }
      return out;
    } catch (_) {
      return {};
    }
  }

  static Future<void> saveAll(Map<int, List<String>> data) async {
    final p = await SharedPreferences.getInstance();
    final enc = <String, dynamic>{};
    for (final e in data.entries) {
      enc['${e.key}'] = e.value;
    }
    await p.setString(_prefsKey, jsonEncode(enc));
  }

  static Future<void> addSubtopic(int matiereId, String label) async {
    final all = await loadAll();
    final list = List<String>.from(all[matiereId] ?? []);
    final t = label.trim();
    if (t.isEmpty) return;
    list.add(t);
    all[matiereId] = list;
    await saveAll(all);
  }
}
