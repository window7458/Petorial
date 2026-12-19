import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/sim_state.dart';

/// 시뮬레이션 상태를 기기에 저장 (shared_preferences).
/// 나중에 Supabase/Firebase 로 바꿀 때 이 클래스만 교체하면 됨.
class SimStorage {
  static const _key = 'petorial.simulation.v1';

  Future<SimState?> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_key);
    if (raw == null) return null;
    try {
      return SimState.fromJson(
        (jsonDecode(raw) as Map).cast<String, dynamic>(),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> save(SimState s) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_key, jsonEncode(s.toJson()));
  }

  Future<void> clear() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_key);
  }
}
