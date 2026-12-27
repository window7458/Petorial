import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../core/data/local_store.dart';

/// 반려견별 양육 미션 진행도. 공통 저장소에 'tutorial.' 키로 저장해서
/// 설정의 내보내기·초기화에 같이 잡혀요.
class TutorialProgress extends ChangeNotifier {
  TutorialProgress(this._store) {
    reload();
  }

  static const key = 'tutorial.completed';
  static const total = 49;
  String? _dog;
  String get storageKey =>
      _dog == null ? 'tutorial.preview' : 'tutorial.dog.$_dog';
  void bind(String? dog) {
    if (_dog == dog) return;
    _dog = dog;
    if (dog != null &&
        _store.getString(key) != null &&
        _store.getString(storageKey) == null) {
      final legacy = _store.getString(key)!;
      try {
        final ids = (jsonDecode(legacy) as List)
            .whereType<int>()
            .where((i) => i >= 0 && i < 7)
            .map((i) => 14 + i)
            .toList();
        _store
            .setString(storageKey, jsonEncode(ids))
            .then((_) => _store.remove(key));
      } catch (_) {/* Keep malformed legacy data isolated. */}
    }
    reload();
  }

  final LocalStore _store;
  final Set<int> _done = {};

  Set<int> get done => Set.unmodifiable(_done);
  bool get finished => _done.length == total;

  /// 다음에 할 미션. 다 했으면 마지막 미션.
  int get next => List.generate(total, (i) => i)
      .firstWhere((i) => !_done.contains(i), orElse: () => total - 1);

  /// 저장된 값을 다시 읽어요 (데이터 초기화 뒤에도 불러요).
  void reload() {
    _done.clear();
    try {
      final saved = jsonDecode(_store.getString(storageKey) ?? '[]') as List;
      _done.addAll(saved.whereType<int>().where((i) => i >= 0 && i < total));
    } catch (_) {
      // 저장된 값이 깨졌으면 처음부터 시작해요.
    }
    notifyListeners();
  }

  Future<void> toggle(int i) async {
    if (i < 0 || i >= total) return;
    if (!_done.remove(i)) _done.add(i);
    notifyListeners();
    await _store.setString(storageKey, jsonEncode(_done.toList()..sort()));
  }
}
