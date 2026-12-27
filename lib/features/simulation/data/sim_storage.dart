import '../../../core/data/local_store.dart';
import '../models/room_photo.dart';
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

  /// 우리 집 사진 방. 강아지를 다시 시작해도 집은 그대로라 따로 저장해요.
  static const roomKey = 'sim.room';

  RoomPhoto? loadRoom() {
    try {
      final j = _store.getJson(roomKey);
      return j == null ? null : RoomPhoto.fromJson(j);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveRoom(RoomPhoto? r) =>
      r == null ? _store.remove(roomKey) : _store.setJson(roomKey, r.toJson());
}
