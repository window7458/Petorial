import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// 기기 안 저장소. 지금은 SharedPreferences를 쓰고,
/// Firebase(Firestore)로 옮길 때는 이 인터페이스의 구현만 새로 만들면 돼요.
abstract class LocalStore {
  String? getString(String key);
  Future<void> setString(String key, String value);
  Future<void> remove(String key);
  Future<void> clear();
  Iterable<String> get keys;

  Map<String, dynamic>? getJson(String key) {
    final s = getString(key);
    if (s == null) return null;
    try {
      return jsonDecode(s) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  List<Map<String, dynamic>> getJsonList(String key) {
    final s = getString(key);
    if (s == null) return [];
    try {
      return (jsonDecode(s) as List).cast<Map<String, dynamic>>();
    } catch (_) {
      return [];
    }
  }

  Future<void> setJson(String key, Object value) =>
      setString(key, jsonEncode(value));
}

class SharedPrefsStore extends LocalStore {
  SharedPrefsStore._(this._prefs);

  final SharedPreferences _prefs;

  /// 앱 키는 모두 이 접두어로 시작해요. 초기화할 때 다른 데이터는 건드리지 않아요.
  static const prefix = 'petory.';

  static Future<SharedPrefsStore> open() async =>
      SharedPrefsStore._(await SharedPreferences.getInstance());

  @override
  String? getString(String key) => _prefs.getString('$prefix$key');

  @override
  Future<void> setString(String key, String value) =>
      _prefs.setString('$prefix$key', value);

  @override
  Future<void> remove(String key) => _prefs.remove('$prefix$key');

  @override
  Future<void> clear() async {
    for (final k in _prefs.getKeys().where((k) => k.startsWith(prefix))) {
      await _prefs.remove(k);
    }
  }

  @override
  Iterable<String> get keys => _prefs
      .getKeys()
      .where((k) => k.startsWith(prefix))
      .map((k) => k.substring(prefix.length));
}

/// 테스트용 메모리 저장소
class MemoryStore extends LocalStore {
  MemoryStore([Map<String, String>? initial]) : _data = {...?initial};
  final Map<String, String> _data;

  @override
  String? getString(String key) => _data[key];

  @override
  Future<void> setString(String key, String value) async => _data[key] = value;

  @override
  Future<void> remove(String key) async => _data.remove(key);

  @override
  Future<void> clear() async => _data.clear();

  @override
  Iterable<String> get keys => _data.keys;
}

/// 저장 키 모음. A·C가 자기 데이터를 저장할 때도 여기 키를 추가해서 써요
/// (예: 'sim.state', 'tutorial.progress'). 그래야 "데이터 초기화·내보내기"에 같이 잡혀요.
class StoreKeys {
  StoreKeys._();

  static const onboardingDone = 'core.onboardingDone';
  static const mode = 'core.mode';
  static const profile = 'core.profile';
  static const dogs = 'core.dogs';
  static const activeDogId = 'core.activeDogId';
  static const settings = 'core.settings';
  static const notifications = 'core.notifications';
}
