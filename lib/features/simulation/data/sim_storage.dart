import '../../../core/data/local_store.dart';
import '../models/sim_state.dart';

/// 시뮬레이션 상태를 앱 공통 저장소에 저장해요.
/// 그래서 설정의 "데이터 초기화·내보내기"에 같이 잡혀요.
class SimStorage {
  SimStorage(this._store);

  static const key = 'sim.state';
  final LocalStore _store;

  SimState? load() {
    final j = _store.getJson(key);
    if (j == null) return null;
    try {
      return SimState.fromJson(j);
    } catch (_) {
      return null;
    }
  }

  Future<void> save(SimState s) => _store.setJson(key, s.toJson());
  Future<void> clear() => _store.remove(key);
}
