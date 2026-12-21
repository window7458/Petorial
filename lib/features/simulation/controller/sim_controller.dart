import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../data/breeds.dart';
import '../data/shop_items.dart';
import '../data/sim_events.dart';
import '../data/sim_storage.dart';
import '../models/expense.dart';
import '../models/readiness.dart';
import '../models/sim_state.dart';
import '../models/stat.dart';
import '../stage/dog_stage_controller.dart';
import '../util/josa.dart';

enum SimMode { home, walk, yard, bath, salon }

/// 화면에 잠깐 떠오르는 피드백 (+10 포만감, -₩900 등)
class SimFeedback {
  const SimFeedback(
    this.text, {
    this.color = Colors.white,
    this.x,
    this.y,
    this.big = false,
  });
  final String text;
  final Color color;

  /// 표시 위치 (0~1). null 이면 화면 가운데 위쪽.
  final double? x, y;
  final bool big;
}

/// 산책 중 실외배변 단계
/// sniffing: 냄새 맡으며 자리 찾는 중 (멈춰 줘야 함)
/// going: 볼일 보는 중 / praise: 칭찬 타이밍
/// cleanup: 직접 치우기 (💩 줍기 / 쉬에 물 뿌리기)
/// carry: 봉투 들고 걷다가 수거함에 버리기 / done: 끝
enum PottyPhase { none, sniffing, going, praise, cleanup, carry, done }

/// 산책 진행 상황
class WalkSession {
  WalkSession(this.startedAt);
  final DateTime startedAt;
  double progress = 0;
  bool short = false;
  bool pulling = false;
  int pullsOk = 0;
  int pullsTotal = 0;
  int marksDone = 0;

  // 실외배변 연습
  PottyPhase potty = PottyPhase.none;
  double pottyAt = 2; // 이 진행률에서 신호 시작 (2 = 안 함)
  bool pottyPoop = false;
  double pottyT = 0; // 현재 단계에서 흐른 실제 초
  bool relieved = false;
  bool secondChance = false;
  int pottyMissed = 0;

  /// 칭찬 결과: 'perfect' / 'late' / 'missed' / null(볼일 안 봄)
  String? praise;

  // 뒷처리
  bool cleaned = false; // 줍거나 물을 뿌렸는지
  bool skipped = false; // 그냥 지나감
  String? disposal; // 'bin'(배변봉투 수거함) / 'home'(집 종량제 봉투)
  int wrongBin = 0;
  double binsAt = 2;
  bool binsShown = false;

  bool get pottyActive =>
      potty == PottyPhase.sniffing ||
      potty == PottyPhase.going ||
      potty == PottyPhase.praise ||
      potty == PottyPhase.cleanup;
}

class WalkResult {
  const WalkResult({
    required this.progress,
    required this.gains,
    required this.minutes,
    this.pullsOk = 0,
    this.pullsTotal = 0,
    this.relieved = false,
    this.praise,
    this.pottyMissed = 0,
    this.pottyGain = 0,
    this.poop = false,
    this.cleaned = false,
    this.skipped = false,
    this.disposal,
    this.wrongBin = 0,
  });
  final double progress;
  final StatDelta gains;
  final int minutes;
  final int pullsOk;
  final int pullsTotal;
  final bool relieved;
  final String? praise;
  final int pottyMissed;
  final double pottyGain;
  final bool poop;
  final bool cleaned;
  final bool skipped;
  final String? disposal;
  final int wrongBin;
}

/// 목욕 단계
const bathSteps = [
  ('💧', '물 적시기', '강아지 위를 끌어서 샤워기로 물을 뿌려 주세요'),
  ('🫧', '샴푸 거품', '샴푸로 몸 구석구석 거품을 내 주세요'),
  ('🚿', '헹구기', '샤워기로 거품을 깨끗이 헹궈 주세요'),
  ('🌬️', '말리기', '욕조 밖 매트에서 드라이어로 털을 말려 주세요'),
];

/// 애견 미용 단계: 장모 견종 / 단모·이중모 견종
const groomStepsLong = [
  ('🪮', '빗질', '엉킨 털을 먼저 풀어요. 엉킨 채로 밀면 털이 당겨져 아파요'),
  ('🪒', '클리퍼', '몸통을 문질러 털을 밀어요. 꿈틀거리면 바로 손을 떼요!'),
  ('✂️', '가위 다듬기', '얼굴·귀·다리·꼬리를 동글동글 다듬어요'),
];
const groomStepsShort = [
  ('🪮', '죽은 털 빗기', '이중모는 밀지 않아요! 빠지는 속털을 빗으로 걷어 내요'),
  ('✂️', '위생 미용', '미끄러지지 않게 발 주변 털만 짧게 정리해요'),
];

/// 마당 공놀이 목표 횟수
const fetchGoal = 3;

/// 배속 선택지: (배속, 이름)
const speedOptions = [
  (1.0, '실제 시간'),
  (60.0, '×60 (1분=1시간)'),
  (360.0, '×360 (10초=1시간)'),
];

/// A영역 핵심 로직: 시간 흐름, 돌봄 행동, 돌발 이벤트, 비용.
class SimController extends ChangeNotifier {
  SimController({SimStorage? storage}) : _storage = storage ?? SimStorage();

  final SimStorage _storage;
  final stage = DogStageController();
  final _rng = Random();
  final _feedback = StreamController<SimFeedback>.broadcast();
  final List<DateTime> _recentPets = [];

  late SimState s;
  bool loaded = false;
  SimMode mode = SimMode.home;
  WalkSession? walk;
  WalkResult? lastWalk;

  /// 간식 던질 곳을 고르는 중
  bool treatAiming = false;

  /// 마당 공놀이 진행 (물어 온 횟수)
  int fetchCount = 0;
  bool ballInAir = false;

  /// 목욕 진행 (단계, 단계 진행률)
  int bathStep = 0;
  double bathProgress = 0;
  bool bathDone = false;

  /// 애견 미용 진행
  int groomStep = 0;
  double groomProgress = 0;
  bool groomDone = false;
  bool groomWiggling = false;
  int groomNicks = 0;

  /// 가위·클리퍼로 미는 장모 견종인지 (나머지는 단모·이중모)
  bool get longCoat =>
      const {
        'maltese',
        'poodle',
        'shihtzu',
        'bichon',
        'yorkie',
        'schnauzer',
      }.contains(s.breedId);
  List<(String, String, String)> get groomSteps =>
      longCoat ? groomStepsLong : groomStepsShort;

  /// 현재 떠 있는 돌발 이벤트와 고른 선택지
  SimEvent? pendingEvent;
  EventChoice? chosen;

  /// 앱을 다시 열었을 때 "자리 비운 사이" 요약
  String? awaySummary;

  Timer? _ticker;
  DateTime _lastSave = DateTime.now();
  StreamSubscription<StageEvent>? _stageSub;
  String _base = 'Idle';
  String _mood = '';

  Stream<SimFeedback> get feedback => _feedback.stream;
  Stream<StageEvent> get stageEvents => stage.events;
  DogStats get stats => s.stats;

  // ------------------------------------------------------------------
  // 시작 / 저장
  // ------------------------------------------------------------------

  Future<void> init() async {
    final now = DateTime.now();
    s = await _storage.load() ?? SimState.fresh(now);
    _stageSub = stage.events.listen(_onStage);
    _catchUp(now);
    loaded = true;
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) => _tick());
    notifyListeners();
  }

  Future<void> save() async {
    _lastSave = DateTime.now();
    await _storage.save(s);
  }

  Future<void> reset({String? name}) async {
    await _storage.clear();
    final keepBreed = s.breedId, keepName = s.breed;
    s = SimState.fresh(DateTime.now(), name: name ?? s.dogName)
      ..breedId = keepBreed
      ..breed = keepName
      ..breedChosen = true;
    mode = SimMode.home;
    walk = null;
    pendingEvent = null;
    chosen = null;
    awaySummary = null;
    stage
      ..setScene('home')
      ..hideAllProps();
    _syncStage(force: true);
    await save();
    notifyListeners();
  }

  void rename(String name) {
    final n = name.trim();
    if (n.isEmpty) return;
    s.dogName = n;
    save();
    notifyListeners();
  }

  void setSpeed(double v) {
    s.speed = v;
    save();
    notifyListeners();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _stageSub?.cancel();
    save();
    _feedback.close();
    stage.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------------
  // 시간 흐름
  // ------------------------------------------------------------------

  /// 앱을 닫아 둔 동안 흐른 시간을 한꺼번에 계산 (최대 72시간).
  void _catchUp(DateTime now) {
    final realSec = now.difference(s.lastRealUpdate).inMilliseconds / 1000;
    s.lastRealUpdate = now;
    final hours = min(72.0, realSec * s.speed / 3600);
    if (hours <= 0) return;
    final before = DogStats.fromJson(s.stats.toJson());
    final accidentsBefore = s.accidents;
    _advance(hours, quiet: true);
    if (hours >= 1) {
      final parts = <String>[];
      final dFull = s.stats[Stat.fullness] - before[Stat.fullness];
      final dHappy = s.stats[Stat.happiness] - before[Stat.happiness];
      if (dFull < -5) parts.add('배가 고파졌고');
      if (dHappy < -5) parts.add('심심해했어요');
      if (s.accidents > accidentsBefore) {
        parts.add('배변 실수를 ${s.accidents - accidentsBefore}번 했어요');
      }
      awaySummary =
          '자리를 비운 ${_fmtHours(hours)} 동안 ${josa(s.dogName, '은', '는')} '
          '${parts.isEmpty ? '얌전히 기다렸어요.' : parts.join(', ')}';
    }
  }

  String _fmtHours(double h) =>
      h >= 24 ? '${(h / 24).toStringAsFixed(1)}일' : '${h.round()}시간';

  void _tick() {
    if (!loaded) return;
    final now = DateTime.now();
    final realSec = now.difference(s.lastRealUpdate).inMilliseconds / 1000;
    if (realSec > 120) {
      // 탭이 백그라운드였던 경우 등: 조용히 따라잡기
      _catchUp(now);
      notifyListeners();
      return;
    }
    s.lastRealUpdate = now;
    if (walk != null) _tickWalk(realSec);
    _advance(realSec * s.speed / 3600);
    if (now.difference(_lastSave).inSeconds > 15) save();
    notifyListeners();
  }

  void _advance(double hours, {bool quiet = false}) {
    var left = hours;
    while (left > 0) {
      final dt = min(left, 0.25);
      _step(dt, quiet: quiet);
      left -= dt;
    }
  }

  /// dt 시간(게임 시간)만큼 상태를 변화시킴.
  void _step(double dt, {required bool quiet}) {
    final st = s.stats;
    final prevDay = s.dayIndex;
    s.simNow = s.simNow.add(Duration(milliseconds: (dt * 3600 * 1000).round()));
    final walking = mode != SimMode.home;

    if (s.sleeping) {
      st.add(Stat.energy, (hasDecor('house') ? 20 : 16) * dt);
      st.add(Stat.fullness, -3 * dt);
      st.add(Stat.bladder, 5 * dt);
      st.add(Stat.happiness, -1 * dt);
      if (st[Stat.energy] >= 99) {
        s.sleeping = false;
        _log('☀️', '푹 자고 일어났어요');
        if (!quiet) _say('푹 잤어요! ☀️');
        stage.showProp('zzz', false);
      }
    } else if (!walking) {
      st.add(Stat.energy, -4 * dt);
      st.add(Stat.fullness, -7 * dt);
      // 실외배변 훈련이 될수록 집에서 더 오래 참아요 (최대 30%)
      st.add(Stat.bladder, 10 * (1 - 0.3 * s.pottyTraining / 100) * dt);
      st.add(
        Stat.happiness,
        -(hasDecor('toybox') ? 4 : 5) * breed.energyFactor * dt,
      );
    }
    st.add(
      Stat.cleanliness,
      -(s.poopOnFloor || s.peeOnFloor ? 4 : 1.5 * breed.groomFactor) * dt,
    );

    // 하루 넘게 산책을 못 하면 더 빨리 우울해짐
    final sinceWalk = s.lastWalk == null
        ? 0
        : s.simNow.difference(s.lastWalk!).inHours;
    if (sinceWalk > 30) st.add(Stat.happiness, -3 * dt);

    // 건강
    var hp = 0.4;
    if (st[Stat.fullness] < 15) hp -= 3;
    if (st[Stat.cleanliness] < 15) hp -= 1.5;
    if (st[Stat.happiness] < 15) hp -= 1;
    if (st[Stat.energy] < 5) hp -= 1;
    st.add(Stat.health, hp * dt);

    // 배변 실수
    if (st[Stat.bladder] >= 100 && !walking) {
      st[Stat.bladder] = 12;
      s.accidents++;
      s.pottyTraining = max(0, s.pottyTraining - 3);
      final poop = _rng.nextBool();
      if (poop) {
        s.poopOnFloor = true;
      } else {
        s.peeOnFloor = true;
      }
      st.add(Stat.cleanliness, -12);
      st.add(Stat.happiness, -4);
      _log('💦', '참지 못하고 바닥에 실수를 했어요');
      stage.showProp(poop ? 'poop' : 'pee', true);
      if (!quiet) {
        _say('앗! 바닥에 실수를 했어요', color: const Color(0xFFFFD36B), big: true);
      }
    }

    // 방치 시간
    if (st[Stat.happiness] < 25 || st[Stat.fullness] < 20) {
      s.neglectHours += dt;
    } else {
      s.neglectHours = max(0, s.neglectHours - dt * 0.5);
    }

    // 준비도용 기록
    s.totalHours += dt;
    final good =
        st[Stat.fullness] >= 30 &&
        st[Stat.happiness] >= 35 &&
        st[Stat.cleanliness] >= 35 &&
        st[Stat.health] >= 60 &&
        st[Stat.bladder] < 85 &&
        !s.poopOnFloor &&
        !s.peeOnFloor;
    if (good) s.goodHours += dt;

    // 날짜가 바뀌면 간식 카운트 초기화
    if (s.dayIndex != prevDay) {
      s.treatsToday = 0;
      s.treatDay = s.dayIndex;
      _log('📅', 'Day ${s.day} 시작');
    }

    // 매달 예방약
    if (s.lastMonthlyCare == null ||
        s.simNow.difference(s.lastMonthlyCare!).inDays >= 30) {
      s.lastMonthlyCare = s.simNow;
      _spend(ExpenseCategory.medical, '심장사상충·외부기생충 예방약', 25000, quiet: quiet);
    }

    // 돌발 이벤트
    if (!quiet &&
        pendingEvent == null &&
        mode == SimMode.home &&
        !treatAiming) {
      _maybeHomeEvent(dt);
    }

    _syncStage();
  }

  // ------------------------------------------------------------------
  // 돌발 이벤트
  // ------------------------------------------------------------------

  void _maybeHomeEvent(double dt) {
    if (s.lastEventAt != null &&
        s.simNow.difference(s.lastEventAt!).inMinutes < 150) {
      return;
    }
    // 1시간에 평균 0.18번
    final p = 1 - exp(-0.18 * dt);
    if (_rng.nextDouble() > p) return;
    final e = _pickEvent(homeEvents);
    if (e != null) _showEvent(e);
  }

  SimEvent? _pickEvent(List<SimEvent> pool) {
    final ok = pool.where((e) {
      if (e.when != null && !e.when!(s)) return false;
      final seen = s.eventSeen[e.id];
      if (seen != null && s.simNow.difference(seen).inHours < e.cooldownHours) {
        return false;
      }
      return true;
    }).toList();
    if (ok.isEmpty) return null;
    final total = ok.fold<double>(0, (a, e) => a + _weight(e));
    var r = _rng.nextDouble() * total;
    for (final e in ok) {
      r -= _weight(e);
      if (r <= 0) return e;
    }
    return ok.last;
  }

  void _showEvent(SimEvent e) {
    pendingEvent = e;
    chosen = null;
    s.lastEventAt = s.simNow;
    s.eventSeen[e.id] = s.simNow;
    if (walk != null) stage.call('pauseWalk', [true]);
    if (e.anim != null && mode == SimMode.home) {
      stage.play(e.anim!, repetitions: 2);
    }
    if (e.prop != null && mode == SimMode.home) stage.showProp(e.prop!, true);
    if (e.id == 'slipper') s.slipperChewed = true;
    notifyListeners();
  }

  /// 테스트·발표용: 예산 늘리기
  void addTestMoney([int amount = 2000000]) {
    s.budget += amount;
    _say(
      '용돈 +₩${amount ~/ 10000}만 💰',
      color: const Color(0xFFB9F6CA),
      big: true,
    );
    save();
    notifyListeners();
  }

  /// 테스트·발표용: 지금 바로 돌발 이벤트 띄우기
  void triggerRandomEvent() {
    if (pendingEvent != null || mode == SimMode.yard || mode == SimMode.bath) {
      return;
    }
    final pool = walk != null ? _randomWalkEvents : homeEvents;
    final ok = pool.where((e) => e.when == null || e.when!(s)).toList();
    final e = ok.isEmpty
        ? pool[_rng.nextInt(pool.length)]
        : ok[_rng.nextInt(ok.length)];
    _showEvent(e);
  }

  void resolveEvent(EventChoice c) {
    final e = pendingEvent;
    if (e == null || chosen != null) return;
    chosen = c;
    s.eventsTotal++;
    if (c.correct) s.eventsCorrect++;
    _applyDelta(c.delta);
    if (c.cost > 0) _spend(c.costCategory, c.costTitle ?? e.title, c.cost);
    if (c.anim != null) stage.play(c.anim!);
    _log(e.emoji, '${e.title} → ${c.label}');
    save();
    notifyListeners();
  }

  void dismissEvent() {
    final e = pendingEvent;
    pendingEvent = null;
    chosen = null;
    if (e?.prop == 'slipper') {
      s.slipperChewed = false;
      stage.showProp('slipper', false);
    }
    if (walk != null) stage.call('pauseWalk', [false]);
    notifyListeners();
  }

  // ------------------------------------------------------------------
  // 돌봄 행동
  // ------------------------------------------------------------------

  bool _wakeIfSleeping() {
    if (!s.sleeping) return false;
    s.sleeping = false;
    s.stats.add(Stat.happiness, -3);
    stage.showProp('zzz', false);
    _say('잠에서 깼어요 😪', color: Colors.white70);
    return true;
  }

  void feed() {
    _wakeIfSleeping();
    final st = s.stats;
    s.meals++;
    if (st[Stat.fullness] > 85) {
      s.overfeeds++;
      st.add(Stat.health, -4);
      _say(
        '배가 이미 불러요! 과식은 비만의 원인이에요',
        color: const Color(0xFFFFD36B),
        big: true,
      );
    }
    _gain({Stat.fullness: 35, Stat.happiness: 4, Stat.bladder: 8});
    _spend(ExpenseCategory.food, '사료 1회분', breed.mealCost);
    stage.showProp('bowl', true);
    stage.play('Eating', repetitions: 3);
    _log('🍖', '밥을 먹었어요');
    _after();
  }

  /// 간식 버튼: 바닥을 탭해서 던지는 모드로
  void giveTreat() {
    _wakeIfSleeping();
    if (mode != SimMode.home) return;
    treatAiming = true;
    stage.call('startTreat');
    notifyListeners();
  }

  void cancelTreat() {
    treatAiming = false;
    stage.call('cancelTreat');
    notifyListeners();
  }

  /// 던진 간식을 먹었을 때
  void _treatEaten() {
    if (s.treatDay != s.dayIndex) {
      s.treatDay = s.dayIndex;
      s.treatsToday = 0;
    }
    s.treatsToday++;
    if (s.treatsToday > 3) {
      s.overfeeds++;
      s.stats.add(Stat.health, -2);
      _say(
        '간식은 하루 열량의 10% 이내로! (오늘 ${s.treatsToday}번째)',
        color: const Color(0xFFFFD36B),
        big: true,
      );
    }
    _gain({Stat.happiness: 8, Stat.fullness: 4, Stat.bond: 2});
    _spend(ExpenseCategory.food, '간식', 500);
    _log('🦴', '던져 준 간식을 먹었어요');
    _after();
  }

  /// 놀이 버튼: 마당으로 나가 공 던지기
  void playBall() {
    _wakeIfSleeping();
    if (s.stats[Stat.energy] < 15) {
      stage.play('Idle_2_HeadLow');
      _say('너무 지쳤어요… 쉬게 해 주세요', color: Colors.white70, big: true);
      return;
    }
    treatAiming = false;
    mode = SimMode.yard;
    fetchCount = 0;
    ballInAir = false;
    stage
      ..hideAllProps()
      ..setScene('yard')
      ..call('startFetch');
    notifyListeners();
  }

  void finishYard() {
    if (mode != SimMode.yard) return;
    final n = fetchCount;
    if (n > 0) {
      _gain({
        Stat.happiness: 7.0 * n,
        Stat.bond: 1.5 * n,
        Stat.energy: -5.0 * n,
        Stat.fullness: -1.5 * n,
        Stat.bladder: 2.0 * n,
      });
      _log('🎾', '마당에서 공 물어 오기 $n번');
    } else {
      _say('공을 한 번도 던지지 않았어요', color: Colors.white70);
    }
    _backHome();
  }

  void pet({double? x, double? y}) {
    final now = DateTime.now();
    _recentPets.removeWhere((t) => now.difference(t).inSeconds > 30);
    _recentPets.add(now);
    if (s.sleeping) {
      _wakeIfSleeping();
      return;
    }
    s.pets++;
    if (_recentPets.length > 8) {
      s.stats.add(Stat.happiness, -1);
      _say('그만~ 조금 쉬고 싶어요', x: x, y: y, color: Colors.white70);
      stage.play('Idle_2_HeadLow');
    } else {
      s.stats.add(Stat.bond, 1.5);
      s.stats.add(Stat.happiness, 3);
      _feedback.add(
        SimFeedback('❤', x: x, y: y, color: const Color(0xFFFF6F91), big: true),
      );
      stage.play(
        _rng.nextBool() ? 'Idle_HitReact_Left' : 'Idle_HitReact_Right',
      );
    }
    _after(saveNow: false);
  }

  void brush() {
    _wakeIfSleeping();
    _gain({Stat.cleanliness: 12, Stat.bond: 2, Stat.happiness: 2});
    stage.play('Idle_HitReact_Left');
    _log('🪮', '빗질을 했어요');
    _after();
  }

  /// 목욕 버튼: 욕실로 가서 직접 씻기기
  void bathe() {
    _wakeIfSleeping();
    treatAiming = false;
    mode = SimMode.bath;
    bathStep = 0;
    bathProgress = 0;
    bathDone = false;
    stage
      ..hideAllProps()
      ..setScene('bath')
      ..call('startBath');
    notifyListeners();
  }

  void cancelBath() {
    if (mode != SimMode.bath) return;
    if (bathStep >= 2) s.stats.add(Stat.cleanliness, 15);
    _say(
      bathStep >= 2 ? '거품만 헹궜어요. 다음엔 끝까지 말려 주세요' : '목욕을 그만뒀어요',
      color: Colors.white70,
    );
    _backHome();
  }

  void _bathFinished() {
    bathDone = true;
    final last = s.lastBath;
    if (last != null && s.simNow.difference(last).inDays < 7) {
      s.stats.add(Stat.health, -3);
      _say(
        '목욕을 너무 자주 하면 피부가 건조해져요 (보통 2~4주 간격)',
        color: const Color(0xFFFFD36B),
        big: true,
      );
    }
    s.lastBath = s.simNow;
    _gain({Stat.cleanliness: 100, Stat.happiness: -8});
    _spend(ExpenseCategory.hygiene, '강아지 샴푸 1회분', 300);
    _log('🛁', '욕조에서 목욕을 했어요');
    _after();
    Future.delayed(const Duration(milliseconds: 2600), () {
      if (mode == SimMode.bath) _backHome();
    });
  }

  void _backHome() {
    mode = SimMode.home;
    stage.setScene('home');
    if (s.poopOnFloor) stage.showProp('poop', true);
    if (s.peeOnFloor) stage.showProp('pee', true);
    if (s.sleeping) stage.showProp('zzz', true);
    _syncStage(force: true);
    save();
    notifyListeners();
  }

  /// 애견 미용실: 미용사 선생님과 함께 직접 빗고 자르기
  void groomingSalon() {
    _wakeIfSleeping();
    treatAiming = false;
    mode = SimMode.salon;
    groomStep = 0;
    groomProgress = 0;
    groomDone = false;
    groomWiggling = false;
    groomNicks = 0;
    stage
      ..hideAllProps()
      ..setScene('salon')
      ..call('startSalon', [longCoat]);
    notifyListeners();
  }

  /// 강아지를 테이블 위에서 90도 돌려 세우기 (반대쪽 다듬기)
  void salonTurn() => stage.call('salonTurn');

  void cancelSalon() {
    if (mode != SimMode.salon) return;
    if (!groomDone) {
      _say('미용을 그만뒀어요 (비용은 내지 않았어요)', color: Colors.white70);
    }
    _backHome();
  }

  void _salonFinished(int nicks) {
    groomDone = true;
    groomNicks = nicks;
    s.lastBath = s.simNow;
    _gain({
      Stat.cleanliness: 100,
      Stat.happiness: -4 - nicks * 3.0,
      Stat.health: 2 - nicks * 3.0,
      if (nicks == 0) Stat.bond: 3,
    });
    _spend(
      ExpenseCategory.grooming,
      longCoat ? '애견 미용 (목욕·전체 미용)' : '애견 미용 (목욕·위생 미용)',
      breed.salonCost,
    );
    _advance(2, quiet: true);
    _log('✂️', nicks == 0 ? '미용실에서 예쁘게 다듬었어요' : '미용 중에 $nicks번 살짝 베였어요');
    _say(
      nicks == 0 ? '완성! 다치지 않고 예쁘게 다듬었어요 ✨' : '완성! 꿈틀댈 때 $nicks번 살짝 베였어요',
      color: nicks == 0 ? const Color(0xFFB9F6CA) : const Color(0xFFFFD36B),
      big: true,
    );
    _after();
    Future.delayed(const Duration(milliseconds: 3200), () {
      if (mode == SimMode.salon) _backHome();
    });
  }

  void toggleSleep() {
    if (s.sleeping) {
      _wakeIfSleeping();
      _after();
      return;
    }
    if (s.stats[Stat.energy] > 85) {
      _say('아직 안 졸려요! 놀고 싶어요', color: Colors.white70, big: true);
      stage.play('Idle_2');
      return;
    }
    s.sleeping = true;
    stage.showProp('zzz', true);
    _log('💤', '잠들었어요');
    _say('쿨쿨… 💤');
    _after();
  }

  bool get hasMess => s.poopOnFloor || s.peeOnFloor;

  // ------------------------------------------------------------------
  // 집 꾸미기
  // ------------------------------------------------------------------

  Breed get breed => breedById(s.breedId);

  /// 견종 바꾸기 (진행 상황은 유지)
  void setBreed(String id) {
    final b = breedById(id);
    s.breedId = b.id;
    s.breed = b.name;
    s.breedChosen = true;
    stage.call('setBreed', [b.id]);
    _log('🐶', '견종을 ${josa(b.name, '으로', '로')} 정했어요');
    save();
    notifyListeners();
  }

  bool owns(String id) => id == defaultWallpaper || s.owned.contains(id);
  bool hasDecor(String id) => s.placed.contains(id);

  /// 이벤트 확률에 가구 효과 반영
  double _weight(SimEvent e) {
    var w = e.weight;
    if (e.id == 'limp') {
      if (hasDecor('stairs')) w *= 0.4;
      if (hasDecor('nonslip')) w *= 0.4;
    }
    if (e.id == 'separation' && hasDecor('nosework')) w *= 0.35;
    if (e.id == 'slipper' && hasDecor('toybox')) w *= 0.5;
    return w;
  }

  /// 구매. 성공하면 true.
  bool buy(ShopItem item) {
    if (owns(item.id)) return false;
    if (s.wallet < item.price) {
      _say('예산이 부족해요 💸', color: const Color(0xFFFFB4A8), big: true);
      return false;
    }
    s.owned.add(item.id);
    _spend(ExpenseCategory.home, item.name, item.price);
    if (item.kind == ShopKind.wallpaper) {
      s.wallpaper = item.id;
    } else {
      s.placed.add(item.id);
    }
    _log(item.emoji, '${josa(item.name, '을', '를')} 샀어요');
    _syncDecor();
    save();
    notifyListeners();
    return true;
  }

  void togglePlace(String id) {
    if (!owns(id)) return;
    if (!s.placed.remove(id)) s.placed.add(id);
    _syncDecor();
    save();
    notifyListeners();
  }

  void applyWallpaper(String id) {
    if (!owns(id)) return;
    s.wallpaper = id;
    _syncDecor();
    save();
    notifyListeners();
  }

  void _syncDecor() =>
      stage.call('setDecor', [List<String>.of(s.placed), s.wallpaper]);

  void cleanUp() {
    if (!hasMess) return;
    s.poopOnFloor = false;
    s.peeOnFloor = false;
    stage
      ..showProp('poop', false)
      ..showProp('pee', false);
    _gain({Stat.cleanliness: 8});
    _spend(ExpenseCategory.hygiene, '배변패드·탈취제', 200);
    _say(
      '실수했을 땐 혼내지 말고 조용히 치워요. 냄새가 남으면 또 같은 곳에 해요.',
      color: Colors.white,
      big: true,
    );
    _log('🧻', '실수한 곳을 치웠어요');
    _after();
  }

  void vetCheckup() {
    _wakeIfSleeping();
    final sick = s.stats[Stat.health] < 60;
    _gain({Stat.health: sick ? 30 : 5, Stat.happiness: -6});
    _spend(
      ExpenseCategory.medical,
      sick ? '진료·처방' : '건강검진',
      sick ? 48000 : 40000,
    );
    _advance(1.5, quiet: true);
    _log('🏥', sick ? '병원에서 진료를 받았어요' : '건강검진을 받았어요');
    _after();
  }

  // ------------------------------------------------------------------
  // 산책
  // ------------------------------------------------------------------

  void startWalk() {
    _wakeIfSleeping();
    if (s.stats[Stat.energy] < 15) {
      _say('너무 지쳐서 산책을 갈 수 없어요', color: Colors.white70, big: true);
      stage.play('Idle_2_HeadLow');
      return;
    }
    treatAiming = false;
    mode = SimMode.walk;
    final w = walk = WalkSession(s.simNow);
    // 방광이 찼으면 초반에, 조금 찼으면 중반에 볼일 신호
    final b = s.stats[Stat.bladder];
    if (b >= 35) {
      w.pottyAt = 0.15 + _rng.nextDouble() * 0.2;
    } else if (b >= 15 && _rng.nextDouble() < 0.6) {
      w.pottyAt = 0.45 + _rng.nextDouble() * 0.2;
    }
    w.pottyPoop = _rng.nextDouble() < 0.45;
    lastWalk = null;
    stage
      ..hideAllProps()
      ..setScene('walk')
      ..call('startLeash');
    notifyListeners();
  }

  /// 리드줄 짧게 잡기 (누르고 있는 동안)
  void setLeashShort(bool on) {
    final w = walk;
    if (w == null || w.short == on) return;
    w.short = on;
    stage.call('setLeashShort', [on]);
    notifyListeners();
  }

  void _tickWalk(double realSec) {
    final w = walk!;
    if (pendingEvent != null) return; // 이벤트 중엔 멈춤
    _tickPotty(w, realSec);
    final stopped =
        w.potty == PottyPhase.going ||
        w.potty == PottyPhase.praise ||
        w.potty == PottyPhase.cleanup;
    if (!stopped) {
      final rate = w.potty == PottyPhase.sniffing ? 0.4 : 1.0;
      w.progress = min(1, w.progress + realSec / 50 * rate);
    }
    s.stats.add(Stat.energy, -realSec * 0.18);

    // 30%, 65% 지점에서 산책 이벤트 (배변 중엔 미룸)
    const marks = [0.3, 0.65];
    if (!w.pottyActive &&
        w.marksDone < marks.length &&
        w.progress >= marks[w.marksDone]) {
      w.marksDone++;
      if (_rng.nextDouble() < 0.8) {
        final pool = _randomWalkEvents;
        _showEvent(pool[_rng.nextInt(pool.length)]);
      }
    }
    if (w.progress >= 1 && !w.pottyActive) finishWalk();
  }

  List<SimEvent> get _randomWalkEvents => walkEvents;

  // ---- 실외배변 연습 ----

  void _tickPotty(WalkSession w, double sec) {
    switch (w.potty) {
      case PottyPhase.none:
        if (w.progress >= w.pottyAt) {
          w.potty = PottyPhase.sniffing;
          w.pottyT = 0;
          stage.call('pottySniff');
          _say(
            '킁킁… 볼일 볼 자리를 찾아요! 멈춰서 기다려 주세요',
            color: const Color(0xFFFFD36B),
            big: true,
          );
        }
      case PottyPhase.sniffing:
        w.pottyT += sec;
        if (w.pottyT > 5) {
          w.pottyMissed++;
          stage.call('pottyEnd');
          _say(
            '그냥 지나쳐서 볼일을 못 봤어요. 킁킁대며 빙글 돌면 신호예요!',
            color: const Color(0xFFFFB4A8),
            big: true,
          );
          if (!w.secondChance && w.progress < 0.75) {
            w.secondChance = true;
            w.potty = PottyPhase.none;
            w.pottyAt = w.progress + 0.15;
          } else {
            w.potty = PottyPhase.done;
          }
        }
      case PottyPhase.going:
        w.pottyT += sec;
        if (w.pottyT > 2.6) {
          w.potty = PottyPhase.praise;
          w.pottyT = 0;
          w.relieved = true;
          s.stats[Stat.bladder] = 6;
          s.outdoorPotty++;
          stage.call('pottyDone', [w.pottyPoop]);
          _say(
            '다 쌌어요! 지금 바로 칭찬해 주세요 🎉',
            color: const Color(0xFFB9F6CA),
            big: true,
          );
        }
      case PottyPhase.praise:
        w.pottyT += sec;
        if (w.pottyT > 4) _finishPraise(w, skipped: true);
      case PottyPhase.cleanup:
        w.pottyT += sec;
      case PottyPhase.carry:
        if (!w.binsShown && w.progress >= w.binsAt) {
          w.binsShown = true;
          stage.call('showBins');
        }
      case PottyPhase.done:
        break;
    }
    if (w.potty != PottyPhase.none) notifyListeners();
  }

  /// "멈추고 기다리기": 냄새 맡을 때 멈춰 주면 볼일을 봐요
  void pottyStop() {
    final w = walk;
    if (w == null || w.potty != PottyPhase.sniffing) return;
    w.potty = PottyPhase.going;
    w.pottyT = 0;
    if (w.short) setLeashShort(false);
    stage.call('pottyGo', [w.pottyPoop]);
    _say('잘 기다려 줬어요. 볼일 보는 중…', color: Colors.white70);
    notifyListeners();
  }

  /// 볼일 직후 칭찬 + 간식
  void pottyPraise() {
    final w = walk;
    if (w == null || w.potty != PottyPhase.praise) return;
    _finishPraise(w, skipped: false);
  }

  /// 칭찬 타이밍에 따른 실외배변 훈련도 상승분
  double _pottyGain(WalkSession w) => w.praise == 'perfect'
      ? 12
      : w.praise == 'late'
      ? 6
      : 2;

  void _finishPraise(WalkSession w, {required bool skipped}) {
    final t = w.pottyT;
    w.praise = skipped ? 'missed' : (t <= 2 ? 'perfect' : 'late');
    w.potty = PottyPhase.done;
    final before = s.pottyTraining;
    s.pottyTraining = min(100, s.pottyTraining + _pottyGain(w));
    final gain = s.pottyTraining - before;
    if (!skipped) {
      s.stats.add(Stat.bond, w.praise == 'perfect' ? 2 : 1);
      s.stats.add(Stat.happiness, 4);
      s.stats.add(Stat.fullness, 1);
    }
    switch (w.praise) {
      case 'perfect':
        _say(
          '완벽한 타이밍! "밖에서 싸면 좋은 일이 생겨"를 배워요',
          color: const Color(0xFFB9F6CA),
          big: true,
        );
      case 'late':
        _say(
          '칭찬이 조금 늦었어요. 볼일을 마치면 1~2초 안에!',
          color: const Color(0xFFFFD36B),
          big: true,
        );
      default:
        _say(
          '칭찬을 놓쳤어요. 바로 칭찬해야 배변과 연결돼요',
          color: const Color(0xFFFFB4A8),
          big: true,
        );
    }
    _feedback.add(
      SimFeedback(
        '🚽 실외배변 훈련 +${gain.round()}',
        color: const Color(0xFFB9F6CA),
        y: 0.42,
      ),
    );
    _log(
      '🚽',
      '산책 중에 ${w.pottyPoop ? '응가' : '쉬'}를 했어요'
          '${w.praise == 'perfect' ? ' (바로 칭찬)' : ''}',
    );
    // 이제 보호자가 직접 치울 차례
    w.potty = PottyPhase.cleanup;
    w.pottyT = 0;
    stage.call('pottyCleanup', [w.pottyPoop]);
    notifyListeners();
  }

  /// 뒷처리를 안 하고 그냥 가기
  void pottySkipCleanup() {
    final w = walk;
    if (w == null || w.potty != PottyPhase.cleanup) return;
    w.skipped = true;
    w.potty = PottyPhase.done;
    s.eventsTotal++;
    s.stats.add(Stat.bond, -1);
    stage.call('pottySkip');
    _say(
      w.pottyPoop
          ? '배설물을 두고 가면 다른 사람이 밟아요. 수거는 보호자 의무예요!'
          : '쉬 냄새가 남으면 다른 강아지들도 계속 거기에 볼일을 봐요',
      color: const Color(0xFFFFB4A8),
      big: true,
    );
    _log('🙈', w.pottyPoop ? '응가를 치우지 않고 지나갔어요' : '쉬 자리를 그냥 두고 갔어요');
    notifyListeners();
  }

  void _onPicked() {
    final w = walk;
    if (w == null || w.potty != PottyPhase.cleanup) return;
    w.cleaned = true;
    w.potty = PottyPhase.carry;
    w.binsAt = min(0.95, w.progress + 0.1);
    _spend(ExpenseCategory.hygiene, '배변 봉투', 100);
    stage.call('pottyEnd');
    _say(
      '봉투로 쏙 주웠어요! 봉투 입구를 묶어 들고 가요 🛍️',
      color: const Color(0xFFB9F6CA),
      big: true,
    );
    _log('🛍️', '산책길 응가를 봉투로 주웠어요');
    notifyListeners();
  }

  void _onRinsed() {
    final w = walk;
    if (w == null || w.potty != PottyPhase.cleanup) return;
    w.cleaned = true;
    w.potty = PottyPhase.done;
    s.eventsTotal++;
    s.eventsCorrect++;
    stage.call('pottyEnd');
    _say(
      '물을 뿌려 냄새를 희석했어요. 펫티켓 만점! 💦',
      color: const Color(0xFFB9F6CA),
      big: true,
    );
    _log('💦', '쉬 자리에 물을 뿌려 정리했어요');
    notifyListeners();
  }

  void _onBinTap(String kind) {
    final w = walk;
    if (w == null || w.potty != PottyPhase.carry) return;
    switch (kind) {
      case 'pet':
        w.disposal = 'bin';
        w.potty = PottyPhase.done;
        s.eventsTotal++;
        if (w.wrongBin == 0) s.eventsCorrect++;
        s.stats.add(Stat.bond, 1);
        _say(
          '반려견 배변봉투 수거함에 쏙! 깔끔한 보호자예요 ✨',
          color: const Color(0xFFB9F6CA),
          big: true,
        );
        _log('🗑️', '배변봉투를 수거함에 버렸어요');
      case 'recycle':
        w.wrongBin++;
        _say(
          '앗! 배변봉투는 재활용이 안 돼요. 다른 곳에 버려요',
          color: const Color(0xFFFFB4A8),
          big: true,
        );
      default:
        w.wrongBin++;
        _say(
          '남의 화단이나 풀숲에 버리면 안 돼요!',
          color: const Color(0xFFFFB4A8),
          big: true,
        );
    }
    notifyListeners();
  }

  void finishWalk() {
    final w = walk;
    if (w == null) return;
    if (w.potty == PottyPhase.carry) {
      // 수거함을 못 찾았으면 집에 가져가 종량제 봉투에
      w.disposal = 'home';
      s.eventsTotal++;
      if (w.wrongBin == 0) s.eventsCorrect++;
      _log('🏠', '배변봉투를 집에 가져와 종량제 봉투에 버렸어요');
    }
    final p = w.progress;
    final minutes = (35 * p).round().clamp(5, 35);
    final gains = <Stat, double>{
      Stat.happiness: 28 * p,
      Stat.bond: 5 * p,
      Stat.health: 3 * p,
      // 볼일을 봤으면 이미 비웠고, 못 봤으면 조금만 줄어요
      Stat.bladder: w.relieved ? 0 : -15 * p,
      Stat.cleanliness: -8 * p,
      Stat.fullness: -6 * p,
    };
    if (w.pullsOk > 0) gains[Stat.bond] = gains[Stat.bond]! + w.pullsOk * 1.5;
    final applied = <Stat, double>{
      for (final e in gains.entries) e.key: s.stats.add(e.key, e.value),
    };
    if (p >= 0.5) {
      s.walks++;
      s.lastWalk = s.simNow;
    }
    _advance(minutes / 60, quiet: true);
    lastWalk = WalkResult(
      progress: p,
      gains: applied,
      minutes: minutes,
      pullsOk: w.pullsOk,
      pullsTotal: w.pullsTotal,
      relieved: w.relieved,
      praise: w.praise,
      pottyMissed: w.pottyMissed,
      pottyGain: w.relieved ? _pottyGain(w) : 0,
      poop: w.pottyPoop,
      cleaned: w.cleaned,
      skipped: w.skipped,
      disposal: w.disposal,
      wrongBin: w.wrongBin,
    );
    _log('🦮', p >= 1 ? '$minutes분 동안 산책했어요' : '산책을 일찍 끝냈어요 ($minutes분)');
    walk = null;
    _backHome();
  }

  void clearWalkResult() {
    lastWalk = null;
    notifyListeners();
  }

  // ------------------------------------------------------------------
  // 내부 도우미
  // ------------------------------------------------------------------

  void _onStage(StageEvent e) {
    switch (e.type) {
      case 'ready':
        // 저장된 상태를 3D 장면에 반영
        if (mode != SimMode.home) {
          walk = null;
          mode = SimMode.home;
        }
        stage.call('setBreed', [s.breedId]);
        _syncDecor();
        stage.setScene('home');
        {
          if (s.poopOnFloor) stage.showProp('poop', true);
          if (s.peeOnFloor) stage.showProp('pee', true);
          if (s.sleeping) stage.showProp('zzz', true);
          if (s.slipperChewed) stage.showProp('slipper', true);
        }
        _syncStage(force: true);
      case 'tapDog':
        if (mode == SimMode.home && pendingEvent == null && !treatAiming) {
          pet(x: e.x, y: e.y);
        }
      case 'animFinished':
        if (e.name == 'Eating' && mode == SimMode.home && !treatAiming) {
          stage.showProp('bowl', false);
        }
      case 'treatEaten':
        treatAiming = false;
        _treatEaten();
      case 'fetchThrown':
        ballInAir = true;
        notifyListeners();
      case 'fetchReturned':
        ballInAir = false;
        fetchCount = (e.data['count'] as num?)?.toInt() ?? fetchCount + 1;
        _feedback.add(
          SimFeedback(
            '🎾 잘 물어 왔어요! $fetchCount/$fetchGoal',
            color: const Color(0xFFB9F6CA),
            big: true,
            y: 0.3,
          ),
        );
        if (fetchCount >= fetchGoal) {
          Future.delayed(const Duration(milliseconds: 1200), finishYard);
        }
        notifyListeners();
      case 'pull':
        final w = walk;
        if (w != null) {
          w.pulling = true;
          w.pullsTotal++;
          _say(
            '앗! 강아지가 줄을 당겨요 → 짧게 잡기!',
            color: const Color(0xFFFFD36B),
            big: true,
          );
          notifyListeners();
        }
      case 'pullResult':
        final w = walk;
        if (w != null) {
          w.pulling = false;
          final ok = e.data['ok'] == true;
          if (ok) {
            w.pullsOk++;
            _say(
              '잘했어요! 당길 땐 멈추고 줄을 짧게 잡아요',
              color: const Color(0xFFB9F6CA),
              big: true,
            );
          } else {
            _say(
              '줄이 계속 팽팽했어요. 당기면 바로 짧게 잡아 주세요',
              color: const Color(0xFFFFB4A8),
              big: true,
            );
          }
          notifyListeners();
        }
      case 'bathStep':
        bathStep = (e.data['step'] as num?)?.toInt() ?? bathStep;
        bathProgress = (e.data['progress'] as num?)?.toDouble() ?? 0;
        notifyListeners();
      case 'pottyPicked':
        _onPicked();
      case 'pottyRinsed':
        _onRinsed();
      case 'cleanMiss':
        if (walk?.potty == PottyPhase.cleanup) {
          _say(
            walk!.pottyPoop ? '💩 바로 위를 탭해서 주워요' : '💧 쉬 자리를 탭해요',
            color: Colors.white70,
          );
        }
      case 'binsNear':
        if (walk?.potty == PottyPhase.carry) {
          _say(
            '앞에 쓰레기통이 보여요! 알맞은 곳을 탭해서 버려요',
            color: const Color(0xFFFFD36B),
            big: true,
          );
        }
      case 'binTap':
        _onBinTap(e.data['kind'] as String? ?? '');
      case 'binMissed':
        if (walk?.potty == PottyPhase.carry) {
          _say(
            '수거함을 지나쳤어요. 집에 가져가 종량제 봉투에 버리면 돼요',
            color: Colors.white70,
            big: true,
          );
        }
      case 'groomStep':
        groomStep = (e.data['step'] as num?)?.toInt() ?? groomStep;
        groomProgress = (e.data['progress'] as num?)?.toDouble() ?? 0;
        notifyListeners();
      case 'groomWiggle':
        groomWiggling = e.data['on'] == true;
        if (groomWiggling) {
          _say(
            '꿈틀꿈틀! 잠깐 손을 떼고 기다려요',
            color: const Color(0xFFFFD36B),
            big: true,
          );
        }
        notifyListeners();
      case 'groomNick':
        groomNicks++;
        _say(
          '앗! 움직일 때 날을 대면 다칠 수 있어요',
          color: const Color(0xFFFFB4A8),
          big: true,
        );
        notifyListeners();
      case 'groomDone':
        groomStep = groomSteps.length;
        _salonFinished((e.data['nicks'] as num?)?.toInt() ?? groomNicks);
      case 'bathDone':
        bathStep = bathSteps.length;
        _bathFinished();
    }
  }

  /// 상태에 맞는 기본 동작(서 있기 / 시무룩) 유지.
  void _syncStage({bool force = false}) {
    if (mode != SimMode.home) return;
    final st = s.stats;
    final low =
        st[Stat.energy] < 20 || st[Stat.happiness] < 30 || st[Stat.health] < 40;
    final base = s.sleeping ? 'Sleep' : (low ? 'Idle_2_HeadLow' : 'Idle');
    if (force || base != _base) {
      _base = base;
      stage.call('setBase', [base]);
    }
    // 상태에 맞는 표정 (stage.html 의 MOODS). 급한 것부터
    final mood = s.sleeping
        ? ''
        : st[Stat.health] < 40
        ? 'sad'
        : st[Stat.fullness] < 25
        ? 'hungry'
        : st[Stat.bladder] > 85
        ? 'flustered'
        : st[Stat.energy] < 20
        ? 'sleepy'
        : st[Stat.happiness] < 15
        ? 'angry'
        : st[Stat.happiness] < 30
        ? 'sulky'
        : st[Stat.happiness] > 85
        ? 'smile'
        : '';
    if (force || mood != _mood) {
      _mood = mood;
      stage.call('setMood', [mood, true]);
    }
  }

  void _gain(StatDelta d) {
    final applied = <Stat, double>{};
    for (final e in d.entries) {
      applied[e.key] = s.stats.add(e.key, e.value);
    }
    var i = 0;
    for (final e in applied.entries) {
      if (e.value.abs() < 0.5 || e.key == Stat.bladder) continue;
      final up = e.value > 0;
      _feedback.add(
        SimFeedback(
          '${e.key.emoji} ${e.key.label} ${up ? '+' : ''}${e.value.round()}',
          color: up ? const Color(0xFFB9F6CA) : const Color(0xFFFFB4A8),
          y: 0.36 + i * 0.055,
        ),
      );
      i++;
    }
  }

  void _applyDelta(StatDelta d) => _gain(d);

  void _spend(
    ExpenseCategory c,
    String title,
    int amount, {
    bool quiet = false,
  }) {
    s.expenses.add(
      Expense(at: s.simNow, category: c, title: title, amount: amount),
    );
    if (!quiet) {
      _feedback.add(
        SimFeedback(
          '💸 ${formatWon(-amount)}',
          color: const Color(0xFFFFE08A),
          x: 0.82,
          y: 0.12,
        ),
      );
    }
  }

  void _say(
    String text, {
    Color color = Colors.white,
    double? x,
    double? y,
    bool big = false,
  }) {
    _feedback.add(
      SimFeedback(text, color: color, x: x, y: y ?? 0.28, big: big),
    );
  }

  void _log(String emoji, String text) {
    s.log.add(LogEntry(at: s.simNow, emoji: emoji, text: text));
    if (s.log.length > 300) s.log.removeRange(0, s.log.length - 300);
  }

  void _after({bool saveNow = true}) {
    _syncStage();
    if (saveNow) save();
    notifyListeners();
  }

  // ------------------------------------------------------------------
  // 화면용 계산값
  // ------------------------------------------------------------------

  /// 강아지가 지금 원하는 것 (말풍선)
  String? get need {
    final st = s.stats;
    if (mode != SimMode.home || treatAiming) return null;
    if (s.sleeping) return '쿨쿨… 💤';
    if (hasMess) return '바닥에 실수를 했어요… 🧻';
    if (st[Stat.bladder] > 80) return '쉬 마려워요! 산책 가요 🚽';
    if (st[Stat.fullness] < 25) return '배고파요… 🍖';
    if (st[Stat.health] < 40) return '몸이 안 좋아요… 🏥';
    if (st[Stat.energy] < 20) return '졸려요… 😪';
    if (st[Stat.happiness] < 30) return '심심해요… 놀아 주세요 🎾';
    if (st[Stat.cleanliness] < 30) return '꼬질꼬질해요 🫧';
    return null;
  }

  String get activityTitle {
    if (mode == SimMode.walk) return '산책';
    if (mode == SimMode.yard) return '마당 놀이';
    if (mode == SimMode.bath) return '목욕';
    if (treatAiming) return '간식 주기';
    if (s.sleeping) return '낮잠';
    return '우리 집';
  }

  Readiness get readiness => Readiness.of(s);
}
