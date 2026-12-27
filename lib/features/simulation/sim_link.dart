import 'package:flutter/widgets.dart';

import '../../core/models/app_mode.dart';
import '../../core/models/app_notification.dart';
import '../../core/models/dog.dart';
import '../../core/state/app_state.dart';
import '../../core/state/notification_center.dart';
import 'controller/sim_controller.dart';

/// 앱의 가상 강아지 프로필과 3D 시뮬레이션을 이어 줘요.
///
/// - 견종 찾기에서 강아지를 정하면 그 견종으로 시작하고, 이름은 양쪽이 같이 바뀌어요.
/// - 입양 전 모드일 때만 시간이 흘러요.
/// - 앱을 나가 있으면 배고프거나 쉬가 마려울 시각에 알림이 와요.
class SimLink with WidgetsBindingObserver {
  SimLink(this._app, this._sim, this._center) {
    WidgetsBinding.instance.addObserver(this);
    _app.addListener(_sync);
    _sync(catchUp: true);
  }

  static const _notiKey = 'sim.notifications';

  final AppState _app;
  final SimController _sim;
  final NotificationCenter _center;

  Dog? get _dog => _app.virtualDogs.firstOrNull;

  void _sync({bool catchUp = false}) {
    final dog = _dog, s = _sim.s;
    if (dog == null) {
      if (s.breedChosen) _sim.clear();
      return;
    }
    final id = breedIdOf(dog.breed) ?? 'mix';
    if (_app.mode != AppMode.preAdoption) {
      _sim.pause();
      return;
    }
    if (!s.breedChosen || s.breedId != id) {
      _sim.adopt(breedId: id, name: dog.name);
      return;
    }
    if (s.dogName != dog.name) _sim.rename(dog.name);
    _sim.resume(catchUp: catchUp);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) _scheduleNeeds();
    if (state == AppLifecycleState.resumed) _cancelNeeds();
  }

  Future<void> _scheduleNeeds() async {
    // 배속으로 돌리는 중이면 실제 시각과 맞지 않아서 예약하지 않아요
    if (!_sim.living || _sim.s.speed != 1 || _sim.s.sleeping) return;
    await _cancelNeeds();
    final name = _sim.s.dogName, h = _sim.hoursUntilNeed;
    final ids = <String>[];
    for (final (hours, title, body) in [
      (h.hungry, '$name 배고파해요', '밥그릇 앞에서 기다리고 있어요'),
      (h.potty, '$name 산책 가고 싶어해요', '쉬가 마려운지 문 앞을 서성여요'),
    ]) {
      if (hours < 0.2) continue;
      final n = await _center.schedule(
        category: NotificationCategory.care,
        title: title,
        body: body,
        at: DateTime.now().add(Duration(minutes: (hours * 60).round())),
        route: AppMode.preAdoption.homePath,
      );
      ids.add(n.id);
    }
    await _app.store.setString(_notiKey, ids.join(','));
  }

  /// 돌아오면 아직 안 울린 예약은 지워요 (이미 울린 건 알림 센터에 남아요)
  Future<void> _cancelNeeds() async {
    final saved = _app.store.getString(_notiKey);
    if (saved == null || saved.isEmpty) return;
    await _app.store.remove(_notiKey);
    final ids = saved.split(',').toSet();
    for (final n in _center.upcoming.toList()) {
      if (ids.contains(n.id)) await _center.remove(n.id);
    }
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _app.removeListener(_sync);
  }
}
