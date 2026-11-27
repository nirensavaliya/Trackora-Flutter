import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:trackora/core/face/face_constants.dart';

class EnrolledPerson {
  EnrolledPerson({
    required this.id,
    required this.name,
    required this.embeddings,
  });

  final String id;
  final String name;
  final List<List<double>> embeddings;

  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'embeddings': embeddings};

  factory EnrolledPerson.fromJson(Map<String, dynamic> j) => EnrolledPerson(
    id: j['id'] as String,
    name: j['name'] as String,
    embeddings: (j['embeddings'] as List)
        .map((e) => (e as List).map((v) => (v as num).toDouble()).toList())
        .toList(),
  );
}

class FaceProfileStore {
  static Future<void> migrateIfNeeded() async {
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getInt(FaceConstants.schemaPrefsKey);
    if (current == FaceConstants.embeddingSchemaVersion) return;
    await prefs.remove(FaceConstants.profilePrefsKey);
    await prefs.setInt(
      FaceConstants.schemaPrefsKey,
      FaceConstants.embeddingSchemaVersion,
    );
  }

  static Future<bool> hasProfile() async => (await loadAll()).isNotEmpty;

  static Future<List<EnrolledPerson>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(FaceConstants.profilePrefsKey);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List;
    return list
        .map((e) => EnrolledPerson.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<void> _saveAll(List<EnrolledPerson> people) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      FaceConstants.profilePrefsKey,
      jsonEncode(people.map((p) => p.toJson()).toList()),
    );
    await prefs.setInt(
      FaceConstants.schemaPrefsKey,
      FaceConstants.embeddingSchemaVersion,
    );
  }

  /// Naya person add karo, ya same id ho to uske embeddings badha do.
  static Future<void> upsert(EnrolledPerson person) async {
    final all = await loadAll();
    final i = all.indexWhere((p) => p.id == person.id);
    if (i >= 0) {
      all[i].embeddings.addAll(person.embeddings);
    } else {
      all.add(person);
    }
    await _saveAll(all);
  }

  static Future<void> remove(String id) async {
    final all = await loadAll()
      ..removeWhere((p) => p.id == id);
    await _saveAll(all);
  }

  static const String _selfId = 'self';

  static Future<void> save(List<List<double>> embeddings) async {
    await clear();
    await upsert(
      EnrolledPerson(id: _selfId, name: 'me', embeddings: embeddings),
    );
  }

  static Future<List<List<double>>> load() async {
    final all = await loadAll();
    for (final p in all) {
      if (p.id == _selfId) return p.embeddings;
    }
    return [];
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(FaceConstants.profilePrefsKey);
  }
}