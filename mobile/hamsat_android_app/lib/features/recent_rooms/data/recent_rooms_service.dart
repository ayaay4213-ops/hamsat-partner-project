import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class HamsatRecentRoomsService {
  static const _limit = 50;

  static String _key() {
    final userId = Supabase.instance.client.auth.currentUser?.id ?? 'guest';
    return 'hamsat:recent-rooms:$userId';
  }

  static Future<List<Map<String, dynamic>>> read() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key());
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded.whereType<Map>().map((item) =>
        Map<String, dynamic>.from(item)).where((item) =>
          item['id'] != null && item['id'].toString().isNotEmpty).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> remember(Map<String, dynamic> room) async {
    final id = room['id']?.toString();
    if (id == null || id.isEmpty) return;
    final entries = await read();
    entries.removeWhere((item) => item['id'].toString() == id);
    entries.insert(0, {
      ...room,
      'id': id,
      'visitedAt': DateTime.now().toUtc().toIso8601String(),
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key(), jsonEncode(entries.take(_limit).toList()));
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key());
  }
}
