import 'dart:async';
import 'dart:convert';

/// 3D 스테이지(stage.html)에서 올라오는 이벤트.
class StageEvent {
  StageEvent(this.type, this.data);
  final String type;
  final Map<String, dynamic> data;

  /// 탭 위치 (0~1, 화면 비율)
  double get x => (data['x'] as num?)?.toDouble() ?? .5;
  double get y => (data['y'] as num?)?.toDouble() ?? .5;
  String? get name => data['name'] as String?;
}

typedef StageSender = void Function(String method, List<Object?> args);

/// Flutter ↔ 3D 스테이지 다리. 플랫폼별 뷰(web iframe / 모바일 WebView)가 [attach] 함.
class DogStageController {
  StageSender? _sender;
  bool _ready = false;
  final List<(String, List<Object?>)> _queue = [];
  final _events = StreamController<StageEvent>.broadcast();

  Stream<StageEvent> get events => _events.stream;
  bool get isReady => _ready;

  void attach(StageSender sender) => _sender = sender;

  void detach() {
    _sender = null;
    _ready = false;
  }

  /// 플랫폼 뷰가 받은 JSON 문자열을 넘겨줌.
  void handleMessage(String raw) {
    final Map<String, dynamic> m;
    try {
      m = (jsonDecode(raw) as Map).cast<String, dynamic>();
    } catch (_) {
      return;
    }
    final type = m['type'] as String? ?? '';
    if (type == 'ready') {
      _ready = true;
      final pending = List.of(_queue);
      _queue.clear();
      for (final (method, args) in pending) {
        _sender?.call(method, args);
      }
    }
    if (!_events.isClosed) _events.add(StageEvent(type, m));
  }

  void call(String method, [List<Object?> args = const []]) {
    if (!_ready || _sender == null) {
      _queue.add((method, args));
      return;
    }
    _sender!(method, args);
  }

  // ---- 자주 쓰는 명령 ----

  /// 한 번(또는 [repetitions]번) 재생 후 기본 동작으로 돌아감.
  void play(String anim, {int repetitions = 1, String? base}) => call('play', [
    anim,
    {'repetitions': repetitions, if (base != null) 'base': base},
  ]);

  /// 계속 반복 재생 (기본 동작으로 설정).
  void loop(String anim) => call('loop', [anim]);

  void setScene(String id) => call('setScene', [id]);
  void showProp(String prop, bool on) => call('showProp', [prop, on]);
  void hideAllProps() => call('hideAllProps');

  void dispose() => _events.close();
}
