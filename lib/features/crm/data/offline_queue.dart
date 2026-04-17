import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class OfflineQueueItem {
  final String id;
  final String saveType; // 'lead' | 'contact'
  final bool forceCreate;
  final Map<String, dynamic> payload;
  final int createdAtMs;

  const OfflineQueueItem({
    required this.id,
    required this.saveType,
    required this.forceCreate,
    required this.payload,
    required this.createdAtMs,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'saveType': saveType,
        'forceCreate': forceCreate,
        'payload': payload,
        'createdAtMs': createdAtMs,
      };

  static OfflineQueueItem fromJson(Map<String, dynamic> json) {
    return OfflineQueueItem(
      id: json['id'] as String,
      saveType: json['saveType'] as String,
      forceCreate: json['forceCreate'] as bool? ?? false,
      payload: (json['payload'] as Map).cast<String, dynamic>(),
      createdAtMs: json['createdAtMs'] as int? ?? 0,
    );
  }
}

class OfflineQueueStore {
  static const _key = 'offline_queue_items_v1';

  Future<List<OfflineQueueItem>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.trim().isEmpty) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map>()
        .map((m) => OfflineQueueItem.fromJson(m.cast<String, dynamic>()))
        .toList();
  }

  Future<void> save(List<OfflineQueueItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(items.map((i) => i.toJson()).toList());
    await prefs.setString(_key, raw);
  }
}

