import 'dart:convert';

/// Optional UUID exclusions in the existing uiPrefs JSON. Other keys survive.
class NoteVisibility {
  static const key = 'excludedGlobalNotes';
  static Map<String, dynamic> preferences(String raw) {
    if (raw.trim().isEmpty) return {};
    try {
      final json = jsonDecode(raw);
      return json is Map ? Map<String, dynamic>.from(json) : {};
    } on FormatException {
      return {};
    }
  }

  static Set<String> excluded(String raw) {
    final value = preferences(raw)[key];
    return value is List
        ? {
            for (final id in value)
              if (id is String && id.isNotEmpty) id,
          }
        : {};
  }

  static String write(String raw, Set<String> excluded) {
    final json = preferences(raw);
    if (excluded.isEmpty) {
      json.remove(key);
    } else {
      json[key] = excluded.toList()..sort();
    }
    return jsonEncode(json);
  }
}
