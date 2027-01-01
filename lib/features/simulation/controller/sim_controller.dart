import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../cost/pet_cost.dart';
import '../data/breed_profiles.dart';
import '../data/breeds.dart';
import '../data/event_scenes.dart';
import '../data/shop_items.dart';
import '../data/sim_events.dart';
import '../data/sim_storage.dart';
import '../data/walk_manners.dart';
import '../data/walk_quests.dart';
import '../models/expense.dart';
import '../models/readiness.dart';
import '../models/room_photo.dart';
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
/// 집에서 하는 배변 패드 훈련
/// signal: 킁킁대며 맴돎 (패드로 데려가야 함) / leading: 패드로 가는 중 / going: 볼일 보는 중
/// praise: 칭찬 타이밍 / change: 패드 갈기
enum PadPhase { signal, leading, going, praise, change }

class PadSession {
  PadSession({required this.dry, required this.guided, required this.poop});

  /// 볼일이 마렵지 않을 때: 패드와 친해지는 연습만
  final bool dry;

  /// 처음 해 보는 훈련이면 시간 제한 없이 천천히
  final bool guided;
  final bool poop;
  PadPhase phase = PadPhase.signal;
  double t = 0;
}

enum PottyPhase { none, sniffing, going, praise, cleanup, carry, done }

/// 산책 진행 상황
class WalkSession {
  WalkSession(this.startedAt);
  final DateTime startedAt;
  double progress = 0;

  /// 강아지가 아직 안 보여서 기다린 시간(초)
  double waited = 0;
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

  /// 실외배변을 처음 해 보는 산책: 누를 때까지 기다려 줘요
  bool guided = false;

  /// 칭찬 결과: 'perfect' / 'late' / 'missed' / null(볼일 안 봄)
  String? praise;

  // 뒷처리
  bool cleaned = false; // 줍거나 물을 뿌렸는지
  bool skipped = false; // 그냥 지나감
  String? disposal; // 'bin'(배변봉투 수거함) / 'home'(집 종량제 봉투)
  int wrongBin = 0;
  double binsAt = 2;
  bool binsShown = false;
  bool binsGone = false; // 수거함을 지나침

  /// 봉투를 버리러 가는 중: 그동안은 돌발 상황·마주침이 끼어들지 않아요
  bool get seekingBin => potty == PottyPhase.carry && !binsGone;

  // 산책 예절: 마주 오는 사람(personAt) / 강아지(dogAt)
  MeetSession? meet;
  double personAt = 2;
  double dogAt = 2;
  bool personDone = false;
  bool dogDone = false;

  /// (잘했는지, 한 줄) 기록
  final List<(bool, String)> manners = [];

  /// 이번 산책의 퀘스트 → 한 만큼
  final Map<WalkQuest, int> quests = {};
  bool isDone(WalkQuest q) => (quests[q] ?? 0) >= q.goal;
  int get questsDone => quests.keys.where(isDone).length;

  bool get pottyActive =>
      potty == PottyPhase.sniffing ||
      potty == PottyPhase.going ||
      potty == PottyPhase.praise ||
      potty == PottyPhase.cleanup;
}

/// 산책 중 마주침 단계
/// person: 사람이 지나가는 중 (짧게 잡기)
/// coming → spotted(멀리서 강아지 발견) → asking(보호자에게 묻기) → reading(신호 읽기)
/// → how(다가가는 법) → approaching → sniffing(3초 인사) → again(다시 할지) → leaving
/// passing: 인사 없이 지나가기 / warned: 잘못해서 상대가 으르렁 / rush: 멈추지 않아 달려듦
enum MeetPhase {
  person,
  coming,
  spotted,
  asking,
  reading,
  how,
  approaching,
  sniffing,
  again,
  warned,
  rush,
  passing,
  leaving,
}

class MeetSession {
  MeetSession({required this.dog, this.breedId = ''});
  final bool dog;
  final String breedId;

  /// 이 만남 전까지 적힌 예절 기록 수
  int notesFrom = 0;
  MeetPhase phase = MeetPhase.coming;
  double t = 0;
  DogSignal sig = DogSignal.good;
  String look = '';
  DogSignal again = DogSignal.good;
  String againLook = '';
  bool accepted = true;
  bool second = false;

  /// 우리가 멈춰 서 있는 단계 (산책 진행이 멈춤)
  bool get hold => const {
    MeetPhase.asking,
    MeetPhase.reading,
    MeetPhase.how,
    MeetPhase.approaching,
    MeetPhase.sniffing,
    MeetPhase.again,
    MeetPhase.warned,
  }.contains(phase);

  /// 짧게 잡기 버튼을 보여 줄 단계
  bool get needsLeash => const {
    MeetPhase.person,
    MeetPhase.coming,
    MeetPhase.passing,
    MeetPhase.rush,
    MeetPhase.leaving,
  }.contains(phase);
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
    this.manners = const [],
    this.mannersGain = 0,
    this.quests = const {},
    this.xp = 0,
    this.xpBefore = 0,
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
  final List<(bool, String)> manners;
  final double mannersGain;

  /// 퀘스트 → 한 만큼, 받은 산책 경험치, 받기 전 경험치
  final Map<WalkQuest, int> quests;
  final int xp;
  final int xpBefore;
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
  SimController({required SimStorage storage}) : _storage = storage {
    _init();
  }

  final SimStorage _storage;
  final stage = DogStageController();
  final _rng = Random();
  final _feedback = StreamController<SimFeedback>.broadcast();
  final List<DateTime> _recentPets = [];

  late SimState s;
  bool loaded = false;
  SimMode mode = SimMode.home;
  WalkSession? walk;

  /// 집 배변 패드 훈련 중
  PadSession? padTraining;
  WalkResult? lastWalk;

  /// 3D 강아지가 화면에 나왔는지
  bool dogShown = false;

  /// 바깥 날씨: clear / cloud / rain / snow, 기온. 아직 모르면 null
  String? weather;
  int temp = 0;

  /// 날씨를 볼 곳. 위치를 허락하지 않았으면 서울
  (double, double) _place = (37.6, 127.0);
  double _clockSent = -9;
  DateTime _lastAction = DateTime.now();

  /// 위치를 이미 허락한 경우에만 불러요. 10km 안팎으로 뭉뚱그려서 써요
  void setPlace(double lat, double lon) {
    double r(double v) => (v * 10).round() / 10;
    _place = (r(lat), r(lon));
    if (stage.isReady) stage.call('syncWeather', [_place.$1, _place.$2]);
  }

  /// 3D 장면의 해·달을 지금 시각에 맞추고, 가끔 날씨를 새로 봐요
  void _syncSky({bool force = false}) {
    final h = s.simNow.hour + s.simNow.minute / 60;
    if (!force && (h - _clockSent).abs() < 0.08) return;
    _clockSent = h;
    stage
      ..call('setClock', [h])
      ..call('syncWeather', [_place.$1, _place.$2]);
  }

  /// 간식 던질 곳을 고르는 중
  bool treatAiming = false;

  /// 소파에서 산책 예절 공부 화면을 연 상태
  bool mannersOpen = false;

  /// 마지막으로 3D 장면에 보낸 밤 정도 (-1 = 아직 안 보냄)
  double _night = -1;

  /// 저녁(20시~새벽 5시)에 잠든 밤잠인지. 낮잠은 불을 끄지 않음
  bool _nightSleep = false;
  bool get _evening => s.simNow.hour >= 20 || s.simNow.hour < 5;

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
  bool get longCoat => const {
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

  void _init() {
    final now = DateTime.now();
    s = _storage.load() ?? SimState.fresh(now);
    room = _storage.loadRoom();
    s.lastBrush ??= s.simNow;
    s.lastBrainPlay ??= s.simNow;
    if (s.breedId == 'mix' && s.mixTraits == null) _setupMix();
    // 거실에 소파를 기본으로 놓아 줌 (소파를 누르면 산책 예절 공부)
    if (!s.owned.contains('sofa')) {
      s.owned.add('sofa');
      if (!s.placed.contains('sofa')) s.placed.add('sofa');
    }
    _stageSub = stage.events.listen(_onStage);
    loaded = true;
  }

  /// 강아지와 함께 사는 중인지 (견종을 정했고 입양 전 모드일 때만 시간이 흘러요)
  bool get living => _ticker != null;

  /// 입양 전 모드로 들어왔을 때. [catchUp]이면 앱을 꺼 둔 동안의 시간도 흘러요
  /// (다른 모드에 있던 시간은 흐르지 않은 걸로 해요).
  void resume({bool catchUp = false}) {
    if (living || !s.breedChosen) return;
    final now = DateTime.now();
    if (catchUp) {
      _catchUp(now);
    } else {
      s.lastRealUpdate = now;
    }
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) => _tick());
  }

  void pause() {
    if (!living) return;
    _ticker?.cancel();
    _ticker = null;
    save();
  }

  /// 고른 강아지와 처음부터 시작해요. 견종은 그 뒤로 바뀌지 않아요.
  Future<void> adopt({required String breedId, required String name}) async {
    final b = breedById(breedId);
    s = SimState.fresh(DateTime.now(), name: name)
      ..breedId = b.id
      ..breed = b.name;
    await reset(name: name);
    stage.call('setBreed', [b.id]);
    pause();
    resume();
    notifyListeners();
  }

  /// 우리 집 사진 방 (없으면 기본 방)
  RoomPhoto? room;

  /// 방을 바꿔요. 저장까지 됐으면 true
  Future<bool> setRoom(RoomPhoto? r) async {
    room = r;
    _syncRoom();
    notifyListeners();
    try {
      await _storage.saveRoom(r);
      return true;
    } catch (_) {
      return false; // 저장 공간이 모자라도 지금 화면에는 보여요
    }
  }

  void _syncRoom() => stage.call('setRoom', [room?.toJson()]);

  /// 강아지를 지웠을 때: 고르기 전 상태로
  Future<void> clear() async {
    pause();
    s = SimState.fresh(DateTime.now());
    walk = null;
    pendingEvent = null;
    chosen = null;
    mode = SimMode.home;
    await _storage.clear();
    room = _storage.loadRoom(); // 전체 초기화였다면 사진도 지워져 있어요
    notifyListeners();
  }

  /// 지금처럼 두면 몇 시간 뒤에 배고프고, 쉬가 마려운지 (알림 예약용)
  ({double hungry, double potty}) get hoursUntilNeed => (
        hungry: max(0, (s.stats[Stat.fullness] - 25) / 7),
        potty: max(0, (85 - s.stats[Stat.bladder]) / 10),
      );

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
      ..breedChosen = true
      ..lastBrush = DateTime.now()
      ..lastBrainPlay = DateTime.now()
      ..owned = ['sofa']
      ..placed = ['sofa'];
    if (keepBreed == 'mix') _setupMix();
    lastWalk = null;
    treatAiming = false;
    mannersOpen = false;
    mode = SimMode.home;
    walk = null;
    pendingEvent = null;
    chosen = null;
    awaySummary = null;
    stage
      ..setScene('home')
      ..hideAllProps();
    _syncDecor();
    _syncMess();
    stage.call('setSick', [null]);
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
    if (!loaded || !living) return;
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
    if (padTraining != null) _tickPad(realSec);
    _advance(realSec * s.speed / 3600);
    _syncNight();
    if (stage.isReady) _syncSky();
    if (now.difference(_lastSave).inSeconds > 15) save();
    notifyListeners();
  }

  @visibleForTesting
  void passTimeForTest(double hours) => _advance(hours, quiet: true);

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
      // 밤에는 푹 자고 아침 6시가 지나야 일어나요
      if (st[Stat.energy] >= 99 && !s.isNight) {
        s.sleeping = false;
        _log('☀️', '푹 자고 일어났어요');
        if (!quiet) _say('푹 잤어요! ☀️');
        stage.showProp('zzz', false);
      }
    } else if (!walking && _wantsSleep(quiet)) {
      // 졸리면 스스로 방석으로 가서 자요
      s.sleeping = true;
      _nightSleep = _evening;
      _log('💤', '졸려서 스스로 자러 갔어요');
      if (!quiet) {
        _say('졸려서 스스로 자러 가요 💤');
        _syncStage();
      }
    } else if (!walking) {
      st.add(Stat.energy, -4 * dt);
      st.add(Stat.fullness, -7 * dt);
      // 실외배변 훈련이 될수록 집에서 더 오래 참아요 (최대 30%)
      st.add(Stat.bladder, 10 * (1 - 0.3 * s.pottyTraining / 100) * dt);
      // 활동량이 많을수록 빨리 심심해져요
      st.add(
        Stat.happiness,
        -(hasDecor('toybox') ? 4 : 5) * (0.6 + traits.activity * 0.15) * dt,
      );
      // 오래 혼자 두면: 외로움을 많이 타는 견종일수록 기분이 떨어지고 불안해져요
      final alone = aloneHours;
      if (alone > 3) {
        final l = max(0, traits.lonely - 2);
        st.add(Stat.happiness, -l * 1.2 * dt);
        s.anxiety = min(100, s.anxiety + l * 1.5 * dt);
      } else {
        s.anxiety = max(0, s.anxiety - 0.8 * dt);
      }
    }
    // 털이 많이 빠질수록 집이 빨리 지저분해져요
    st.add(
      Stat.cleanliness,
      -(s.poopOnFloor || s.peeOnFloor
              ? 4
              : (0.8 + traits.shedding * 0.25) * breed.groomFactor) *
          dt,
    );
    // 비만: 조금씩 자연스럽게 빠지지만, 높으면 건강이 떨어져요
    s.obesity = max(0, s.obesity - 0.05 * dt);
    if (s.obesity > 50) st.add(Stat.health, -(s.obesity - 50) / 50 * dt);
    // 털이 많이 빠지는 견종은 바닥에 털 뭉치가 쌓여요
    if (!walking) {
      s.furAcc += traits.shedding * 0.03 * dt;
      if (s.furAcc >= 1) {
        s.furAcc = 0;
        final lv = s.messes['fur'] ?? 0;
        if (lv < 3) {
          s.messes['fur'] = lv + 1;
          _syncMess();
          if (!quiet && lv == 0) {
            _say('바닥에 털 뭉치가 생겼어요. 빗질하거나 눌러서 치워요', color: Colors.white70);
          }
        }
      }
    }
    // 말썽 자국이 남아 있으면 집이 지저분해요
    if (s.messes.isNotEmpty) {
      st.add(Stat.cleanliness, -0.6 * s.messes.length * dt);
    }
    // 아픈 동안은 기운이 없어요 (진료를 받으면 나아요)
    if (s.sickness != null) {
      st.add(Stat.health, -1.2 * dt);
      st.add(Stat.happiness, -0.8 * dt);
    }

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
    if (st[Stat.bladder] >= 100 &&
        !walking &&
        padTraining == null &&
        !s.sleeping &&
        _rng.nextDouble() * 100 < s.padSkill) {
      // 패드 훈련이 된 만큼 스스로 패드에 가서 봐요
      st[Stat.bladder] = 8;
      _spend(ExpenseCategory.hygiene, '배변패드', 210, quiet: quiet);
      _log('🧻', '스스로 배변 패드에 볼일을 봤어요');
      if (!quiet) {
        _say('스스로 패드에 볼일을 봤어요! 👏', color: const Color(0xFFB9F6CA), big: true);
      }
    } else if (st[Stat.bladder] >= 100 && !walking && padTraining == null) {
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
        padTraining == null &&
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

  /// 집·산책 이벤트 전체 (견종 이벤트 포함)
  List<SimEvent> get _homePool => [
    ...homeEvents,
    ...breedEvents.where((e) => !e.walk),
  ];

  SimEvent? _eventById(String id) {
    for (final e in [...homeEvents, ...walkEvents, ...breedEvents]) {
      if (e.id == id) return e;
    }
    return null;
  }

  void _maybeHomeEvent(double dt) {
    // 미뤄 둔 응급은 시간이 되면 바로 이어져요
    for (final f in s.followUps.entries.toList()) {
      if (!s.simNow.isBefore(f.value)) {
        s.followUps.remove(f.key);
        final e = _eventById(f.key);
        if (e != null) {
          _showEvent(e);
          return;
        }
      }
    }
    if (s.lastEventAt != null &&
        s.simNow.difference(s.lastEventAt!).inMinutes < 150) {
      return;
    }
    // 1시간에 평균 0.18번
    final p = 1 - exp(-0.18 * dt);
    if (_rng.nextDouble() > p) return;
    final e = _pickEvent(_homePool);
    if (e != null) _showEvent(e);
  }

  SimEvent? _pickEvent(List<SimEvent> pool) {
    final ok = pool.where((e) {
      if (e.followOnly) return false;
      if (e.breeds != null && !e.breeds!.contains(s.breedId)) return false;
      if (!_eligible(e)) return false;
      if (e.when != null && !e.when!(s)) return false;
      final seen = s.eventSeen[e.id];
      if (seen != null && s.simNow.difference(seen).inHours < e.cooldownHours) {
        return false;
      }
      return true;
    }).toList();
    ok.removeWhere((e) => _weight(e) <= 0);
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
    final sc = sceneOf(e.id);
    if (sc?.act != null && mode == SimMode.home) {
      stage.call('scene', [sc!.act]);
    } else if (e.anim != null && mode == SimMode.home) {
      stage.play(e.anim!, repetitions: 2);
    }
    if (sc != null) _applyScene(sc, e);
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
    final pool = walk != null ? _randomWalkEvents : _homePool;
    final e =
        _pickEvent(pool) ??
        pool
            .where(
              (e) => !e.followOnly && (e.breeds?.contains(s.breedId) ?? true),
            )
            .first;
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
    // 신뢰도·불안: 정답이면 오르고, 혼내면 떨어지고 불안이 커져요 (말썽은 줄지 않음)
    final dt = c.trust ?? (c.correct ? 4 : (c.scold ? -6 : 0));
    s.trust = (s.trust + dt).clamp(0, 100).toDouble();
    if (c.scold) s.anxiety = min(100, s.anxiety + 8);
    if (c.correct && e.kind == EventKind.mischief) {
      s.learned[e.id] = (s.learned[e.id] ?? 0) + 1;
      s.anxiety = max(0, s.anxiety - 3);
    }
    if (c.followUp != null) {
      s.followUps[c.followUp!] = s.simNow.add(
        Duration(minutes: (c.followUpHours * 60).round()),
      );
    }
    if (c.flag != null) s.flags[c.flag!] = s.simNow;
    if (c.flag == 'treat') s.obesity = min(100, s.obesity + 4);
    if (c.flag == 'mixCheckup') {
      s.mixCheckup = s.simNow;
      final (em, text, cost) =
          mixCheckupResults[_rng.nextInt(mixCheckupResults.length)];
      if (cost > 0) _spend(ExpenseCategory.medical, '검진 후 처방', cost);
      _log(em, '첫 검진 결과: $text');
      _say('$em 검진 결과: $text', big: true);
    }
    _checkPersona();
    if (c.anim != null) stage.play(c.anim!);
    _log(e.emoji, '${e.title} → ${c.label}');
    _resolveScene(e, c);
    save();
    notifyListeners();
  }

  void dismissEvent() {
    final e = pendingEvent;
    if (walk != null) stage.call('walkAct', [null]);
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
    _stopAiming();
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
    if (st[Stat.fullness] > 95) s.obesity = min(100, s.obesity + 4);
    _touch();
    _spend(
      ExpenseCategory.food,
      '사료 ${PetCost.mealGrams(s.breedId)}g',
      PetCost.mealWon(s.breedId),
    );
    stage.showProp('bowl', true);
    stage.play('Eating', repetitions: 3);
    _log('🍖', '밥을 먹었어요');
    _after();
  }

  /// 간식 버튼: 바닥을 탭해서 던지는 모드로
  /// 다시 누르면 취소돼요
  void giveTreat() {
    if (treatAiming) return cancelTreat();
    _wakeIfSleeping();
    if (mode != SimMode.home) return;
    treatAiming = true;
    stage.call('startTreat');
    notifyListeners();
  }

  /// 간식 던지기를 고르다가 다른 버튼을 누르면 조용히 취소
  void _stopAiming() {
    stopPadTraining();
    if (!treatAiming) return;
    treatAiming = false;
    stage.call('cancelTreat');
  }

  /// 뒤로 가기: 하던 일을 멈추고 우리 집으로. 할 일이 없으면 false
  bool goBack() {
    if (mannersOpen) {
      closeManners();
      return true;
    }
    if (lastWalk != null) {
      clearWalkResult();
      return true;
    }
    switch (mode) {
      case SimMode.walk:
        finishWalk();
      case SimMode.yard:
        finishYard();
      case SimMode.bath:
        cancelBath();
      case SimMode.salon:
        cancelSalon();
      case SimMode.home:
        if (padTraining != null) {
          stopPadTraining();
          break;
        }
        if (!treatAiming) return false;
        cancelTreat();
    }
    return true;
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
    // 던진 간식 찾기는 냄새로 찾는 두뇌 놀이이기도 해요
    _touch(brain: true);
    if (s.treatsToday > 3) {
      s.overfeeds++;
      // 간식이 많으면 살이 쪄요. 닥스훈트·코기는 허리 디스크 위험도 커져요
      s.obesity = min(100, s.obesity + 3);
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

  // ---- 집 배변 패드 훈련 ----

  /// 배변 버튼. 마려우면 진짜 훈련, 아니면 패드와 친해지기 연습
  void startPadTraining() {
    if (mode != SimMode.home) return;
    if (padTraining != null) return stopPadTraining();
    _wakeIfSleeping();
    padTraining = PadSession(
      dry: s.stats[Stat.bladder] < 20,
      guided: s.padSkill == 0,
      poop: _rng.nextDouble() < 0.4,
    );
    stage.call('padStart');
    notifyListeners();
  }

  void stopPadTraining() {
    if (padTraining == null) return;
    padTraining = null;
    stage
      ..call('padClean')
      ..call('padEnd');
    notifyListeners();
  }

  void padLead() {
    final p = padTraining;
    if (p == null || p.phase != PadPhase.signal) return;
    p.phase = PadPhase.leading;
    p.t = 0;
    stage.call('padLead', [p.dry]);
    notifyListeners();
  }

  void padPraise() {
    final p = padTraining;
    if (p == null || p.phase != PadPhase.praise) return;
    _padPraised(p, missed: false);
  }

  void padChange() {
    final p = padTraining;
    if (p == null || p.phase != PadPhase.change) return;
    _spend(ExpenseCategory.hygiene, '배변패드', 210);
    _say('새 패드로 갈았어요. 냄새가 조금 남은 패드 조각을 깔아 두면 자리를 더 잘 기억해요', big: true);
    stopPadTraining();
    _after();
  }

  void _tickPad(double sec) {
    final p = padTraining!;
    if (p.guided && p.phase != PadPhase.going) return;
    p.t += sec;
    switch (p.phase) {
      case PadPhase.signal:
        if (p.t < 10) return;
        if (p.dry) return stopPadTraining();
        // 신호를 놓치면 바닥에 실수
        stopPadTraining();
        s.stats[Stat.bladder] = 12;
        s.accidents++;
        s.padSkill = max(0, s.padSkill - 2);
        s.peeOnFloor = true;
        stage.showProp('pee', true);
        _say(
          '신호를 놓쳐 바닥에 쌌어요. 혼내지 말고 조용히 치워요',
          color: const Color(0xFFFFB4A8),
          big: true,
        );
        _log('💦', '패드로 데려가기 전에 바닥에 실수했어요');
      case PadPhase.going:
        if (p.t < 2.8) return;
        s.stats[Stat.bladder] = 6;
        stage.call('padDone', [p.poop]);
        p.phase = PadPhase.praise;
        p.t = 0;
      case PadPhase.praise:
        if (p.t > 5) _padPraised(p, missed: true);
      case PadPhase.leading:
      case PadPhase.change:
        break;
    }
    notifyListeners();
  }

  void _padPraised(PadSession p, {required bool missed}) {
    final gain = p.dry
        ? (missed ? 0.0 : 2.0)
        : missed
            ? 3.0
            : p.t <= 2.5
                ? 12.0
                : 7.0;
    final before = s.padSkill;
    s.padSkill = min(100, s.padSkill + gain);
    stage.call('setPad', [true]);
    if (!missed) {
      s.stats.add(Stat.bond, 1);
      s.stats.add(Stat.happiness, 4);
      stage.call('padPraise');
    }
    _touch();
    _say(
      missed
          ? '칭찬을 놓쳤어요. 볼일을 마치면 바로 칭찬해 주세요'
          : '잘했어! 패드 훈련 +${(s.padSkill - before).round()}',
      color: missed ? const Color(0xFFFFB4A8) : const Color(0xFFB9F6CA),
      big: true,
    );
    if (p.dry) {
      _log('🧻', '배변 패드와 친해지는 연습을 했어요');
      stopPadTraining();
    } else {
      _log('🧻', '배변 패드에 ${p.poop ? '응가' : '쉬'}를 했어요');
      p.phase = PadPhase.change;
      p.t = 0;
    }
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
      _touch(brain: true);
      if (persona == 0) _gain({Stat.happiness: 8});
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
      s.stats.add(Stat.bond, persona == 1 ? 3 : 1.5);
      s.stats.add(Stat.happiness, 3);
      _touch();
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
    _touch(brush: true);
    // 빗질하면 빠질 털을 미리 걷어 내요
    s.furAcc = max(0, s.furAcc - 0.5);
    final fur = s.messes['fur'] ?? 0;
    if (fur > 0) {
      if (fur == 1) {
        s.messes.remove('fur');
      } else {
        s.messes['fur'] = fur - 1;
      }
      _syncMess();
    }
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
    _touch();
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
    _lastAction = DateTime.now();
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
    _touch(brush: true);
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
    _stopAiming();
    if (s.sleeping) {
      _wakeIfSleeping();
      _after();
      return;
    }
    if (s.stats[Stat.energy] > 85 && !s.isNight) {
      _say('아직 안 졸려요! 놀고 싶어요', color: Colors.white70, big: true);
      stage.play('Idle_2');
      return;
    }
    s.sleeping = true;
    _nightSleep = _evening;
    stage.showProp('zzz', true);
    _log('💤', '잠들었어요');
    _say('쿨쿨… 💤');
    _after();
  }

  /// 스스로 자러 갈 때: 아주 지쳤거나, 밤 10시가 넘어 조금 졸릴 때.
  /// 돌봐 주는 중이면 40초쯤 기다렸다가 가요
  bool _wantsSleep(bool quiet) {
    final e = s.stats[Stat.energy];
    if (!(e < 12 || (s.isNight && e < 80))) return false;
    if (s.stats[Stat.bladder] > 85) return false; // 쉬가 마려우면 못 자요
    if (quiet) return true;
    return pendingEvent == null &&
        padTraining == null &&
        !treatAiming &&
        !mannersOpen &&
        lastWalk == null &&
        DateTime.now().difference(_lastAction).inSeconds > 40;
  }

  bool get hasMess => s.poopOnFloor || s.peeOnFloor || s.messes.isNotEmpty;

  // ------------------------------------------------------------------
  // 집 꾸미기
  // ------------------------------------------------------------------

  Breed get breed => breedById(s.breedId);
  BreedProfile get profile => profileOf(s.breedId);

  /// 이 강아지의 능력치 (믹스견은 입양할 때 정한 무작위 값)
  BreedTraits get traits => s.breedId == 'mix' && s.mixTraits != null
      ? BreedTraits.of(s.mixTraits!)
      : profile.traits;

  double _hoursSince(DateTime? t, {DateTime? orElse}) {
    final from = t ?? orElse ?? s.startedSim;
    return s.simNow.difference(from).inMinutes / 60;
  }

  /// 마지막으로 돌봐 준 뒤 지난 시간 (잠든 동안은 혼자 있는 걸로 치지 않음)
  double get aloneHours =>
      s.sleeping ? 0 : _hoursSince(s.lastTouch, orElse: s.simNow);

  /// 숨은 성격 (믹스견, 공개됐을 때만)
  int get persona => s.breedId == 'mix' && s.personaShown ? s.mixPersona : -1;

  /// 돌봐 주기: 혼자 있던 시간을 끝내고 신뢰가 조금씩 쌓여요
  void _touch({bool brain = false, bool brush = false}) {
    s.lastTouch = s.simNow;
    if (brain) s.lastBrainPlay = s.simNow;
    if (brush) s.lastBrush = s.simNow;
    s.trust = min(100, s.trust + (s.breedId == 'mix' ? 1.2 : 0.5));
    s.anxiety = max(0, s.anxiety - 1);
    _checkPersona();
  }

  void _checkPersona() {
    if (s.breedId != 'mix' ||
        s.personaShown ||
        s.trust < 60 ||
        s.mixPersona < 0) {
      return;
    }
    s.personaShown = true;
    final (e, name, desc) = mixPersonas[s.mixPersona];
    _log(e, '숨은 성격 공개: $name');
    _say(
      '$e 마음을 열었어요! 숨은 성격: $name',
      color: const Color(0xFFB9F6CA),
      big: true,
    );
    _feedback.add(SimFeedback(desc, color: Colors.white, y: 0.42));
  }

  /// 믹스견을 처음 데려올 때: 능력치 무작위, 신뢰도 0
  void _setupMix() {
    s.mixTraits = [for (var i = 0; i < 7; i++) 1 + _rng.nextInt(5)];
    s.mixPersona = _rng.nextInt(mixPersonas.length);
    s.personaShown = false;
    s.trust = 0;
    s.anxiety = 30;
  }

  /// 견종 바꾸기 (진행 상황은 유지)
  void setBreed(String id) {
    final b = breedById(id);
    s.breedId = b.id;
    s.breed = b.name;
    s.breedChosen = true;
    if (b.id == 'mix' && s.mixTraits == null) {
      _setupMix();
    } else if (b.id != 'mix' && s.trust < 50) {
      s.trust = 50;
    }
    stage.call('setBreed', [b.id]);
    _log('🐶', '견종을 ${josa(b.name, '으로', '로')} 정했어요');
    save();
    notifyListeners();
  }

  bool owns(String id) => id == defaultWallpaper || s.owned.contains(id);
  bool hasDecor(String id) => s.placed.contains(id);

  /// 이벤트 확률에 가구 효과 반영
  bool _flagged(String k, double hours) {
    final t = s.flags[k];
    return t != null && _hoursSince(t) <= hours;
  }

  /// 이벤트 발생 조건 (견종 능력치·돌봄 기록)
  bool _eligible(SimEvent e) {
    final tr = traits;
    if (e.tags.contains('alone') &&
        !(aloneHours >= 4 && (tr.lonely >= 4 || s.anxiety > 60))) {
      return false;
    }
    if (e.tags.contains('mat') &&
        !(tr.grooming >= 5 && _hoursSince(s.lastBrush) >= 72)) {
      return false;
    }
    if (e.tags.contains('shy') && s.trust >= 30) return false;
    if (e.tags.contains('pancreas') && !_flagged('oily', 48)) return false;
    return true;
  }

  double _weight(SimEvent e) {
    var w = e.weight;
    final tr = traits;
    final sinceWalk = _hoursSince(s.lastWalk);
    if (e.kind == EventKind.mischief) {
      w *= tr.mischief / 3;
      // 산책을 거르면 활동량 많은 견종은 말썽 2배
      if (tr.activity >= 4 && sinceWalk >= 24) w *= 2;
      // 두뇌 놀이를 3일 거르면 보더 콜리·토이 푸들은 말썽 2배
      if (const {'bordercollie', 'poodle'}.contains(s.breedId) &&
          _hoursSince(s.lastBrainPlay) >= 72) {
        w *= 2;
      }
      // 바르게 대처할수록 같은 말썽은 덜 나와요
      w *= pow(0.6, s.learned[e.id] ?? 0);
      w *= 1 + s.anxiety / 100;
      w *= 1.25 - s.trust / 200;
      if (persona == 2) w *= 0.6;
    }
    if (e.tags.contains('alone')) {
      w *= max(1, tr.lonely - 2);
      if (persona == 3) w *= 1.5;
    }
    if (e.tags.contains('disc')) w *= 1 + s.obesity / 30;
    if (e.tags.contains('jump') && hasDecor('stairs')) w *= 0.4;
    if (e.tags.contains('heat') &&
        const {'shihtzu', 'frenchie', 'samoyed'}.contains(s.breedId)) {
      w *= 2;
    }
    if (e.tags.contains('pancreas')) w = s.breedId == 'schnauzer' ? 6 : 2;
    if (e.id == 'oily_beg' && s.breedId == 'schnauzer') w *= 1.5;
    // 해결 소품이 있으면 같은 일이 덜 생겨요
    final fix = sceneOf(e.id)?.fix;
    if (fix != null && hasDecor(fix)) w *= 0.25;
    if (e.tags.contains('heat') && hasDecor('aircon')) w *= 0.6;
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
    if (s.messes.isNotEmpty) {
      final names = s.messes.keys.map((k) => messNames[k] ?? k).join(', ');
      s.messes.clear();
      s.furAcc = 0;
      _syncMess();
      _log('🧹', '$names 치웠어요');
      if (!s.poopOnFloor && !s.peeOnFloor) {
        _gain({Stat.cleanliness: 10});
        _say('깨끗해졌어요 🧹 말썽 자국은 혼내지 말고 조용히 치워요', big: true);
        _after();
        return;
      }
    }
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
    final had = s.sickness;
    if (had != null) {
      s.sickness = null;
      stage.call('setSick', [null]);
      _say('진료를 받고 나아지고 있어요 🩺', color: const Color(0xFFB9F6CA), big: true);
    }
    final sick = s.stats[Stat.health] < 60 || had != null;
    _gain({Stat.health: sick ? 30 : 5, Stat.happiness: -6});
    _spend(
      ExpenseCategory.medical,
      sick ? '진료·처방' : '건강검진',
      sick ? 48000 : 40000,
    );
    _advance(1.5, quiet: true);
    _touch();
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
    _touch();
    final mo = s.simNow.month, hr = s.simNow.hour;
    if (mo >= 6 && mo <= 9 && hr >= 11 && hr < 17) {
      final hot = const {'shihtzu', 'frenchie', 'samoyed'}.contains(s.breedId);
      _say(
        '☀️ 한낮 더위예요! 열사병 위험${hot ? '이 2배인 견종이에요' : '이 있어요'}. 아침·저녁 산책이 좋아요',
        color: const Color(0xFFFFB4A8),
        big: true,
      );
    }
    if (weather == 'rain') {
      _say('☔ 비가 와요. 다녀와서 발과 배를 꼭 말려 주세요', big: true);
    } else if (weather == 'snow' || (weather != null && temp <= 0)) {
      _say('❄️ 추운 날이에요. 제설제가 묻을 수 있어 다녀와서 발을 닦아 주세요', big: true);
    }
    final w = walk = WalkSession(s.simNow);
    // 방광이 찼으면 초반에, 조금 찼으면 중반에 볼일 신호
    final b = s.stats[Stat.bladder];
    if (b >= 35) {
      w.pottyAt = 0.15 + _rng.nextDouble() * 0.2;
    } else if (b >= 15 && _rng.nextDouble() < 0.6) {
      w.pottyAt = 0.45 + _rng.nextDouble() * 0.2;
    }
    w.pottyPoop = _rng.nextDouble() < 0.45;
    // 실외배변을 아직 못 해 봤으면, 첫 산책에서 꼭 한 번 천천히 배워요
    w.guided = s.outdoorPotty == 0;
    if (w.guided) w.pottyAt = 0.08;
    // 산책 예절 연습: 초반에 사람, 중반에 강아지와 마주침
    w.personAt = 0.18 + _rng.nextDouble() * 0.1;
    w.dogAt = 0.48 + _rng.nextDouble() * 0.1;
    for (final q in WalkQuest.values) {
      // 볼일 신호가 없는 산책에는 배변 퀘스트를 넣지 않아요
      if (q != WalkQuest.potty || w.pottyAt < 1) w.quests[q] = 0;
    }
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
    // 강아지를 받는 동안에는 산책을 시작하지 않아요 (못 받아도 20초 뒤엔 시작)
    if (!dogShown && w.waited < 20) {
      w.waited += realSec;
      return;
    }
    _tickPotty(w, realSec);
    _tickMeet(w, realSec);
    final stopped =
        w.potty == PottyPhase.going ||
        w.potty == PottyPhase.praise ||
        w.potty == PottyPhase.cleanup ||
        (w.meet?.hold ?? false);
    if (!stopped) {
      final rate = w.potty == PottyPhase.sniffing ? 0.4 : 1.0;
      w.progress = min(1, w.progress + realSec / 50 * rate);
    }
    s.stats.add(Stat.energy, -realSec * 0.18);

    // 30%, 65% 지점에서 산책 이벤트 (배변 중엔 미룸)
    const marks = [0.3, 0.65];
    if (!w.pottyActive &&
        !w.seekingBin &&
        w.meet == null &&
        w.marksDone < marks.length &&
        w.progress >= marks[w.marksDone]) {
      w.marksDone++;
      if (_rng.nextDouble() < 0.8) {
        final e = _pickEvent(_randomWalkEvents);
        if (e != null) _showEvent(e);
      }
    }
    if (w.progress >= 1 && !w.pottyActive && w.meet == null) finishWalk();
  }

  /// 산책 이벤트 (다른 강아지 만나기는 직접 하는 인사 연습으로 바뀜)
  List<SimEvent> get _randomWalkEvents => [
    ...walkEvents.where((e) => e.id != 'walk_dog'),
    ...breedEvents.where((e) => e.walk),
  ];

  // ---- 실외배변 연습 ----

  void _tickPotty(WalkSession w, double sec) {
    switch (w.potty) {
      case PottyPhase.none:
        if (w.progress >= w.pottyAt && w.meet == null) {
          w.potty = PottyPhase.sniffing;
          w.pottyT = 0;
          stage.call('pottySniff');
        }
      case PottyPhase.sniffing:
        if (!w.guided) w.pottyT += sec;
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
        }
      case PottyPhase.praise:
        if (!w.guided) w.pottyT += sec;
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
    _quest(w, WalkQuest.potty);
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
    _quest(w, WalkQuest.potty);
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

  /// 퀘스트 한 걸음. 다 하면 알려 줘요
  void _quest(WalkSession w, WalkQuest q) {
    if (!w.quests.containsKey(q) || w.isDone(q)) return;
    w.quests[q] = w.quests[q]! + 1;
    if (w.isDone(q)) {
      _say(
        '⭐ 퀘스트 완료! ${q.title}  +${q.xp}',
        color: const Color(0xFFFFD36B),
        big: true,
        y: 0.2,
      );
    }
    notifyListeners();
  }

  void finishWalk() {
    final w = walk;
    if (w == null) return;
    // 잘못 눌러 바로 돌아온 산책은 없던 일로 해요
    if (w.progress < 0.04 && !w.relieved) {
      walk = null;
      _say('산책을 취소했어요', color: Colors.white70);
      _backHome();
      return;
    }
    if (w.progress >= 1) _quest(w, WalkQuest.finish);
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
      // 비나 눈이 오면 더 지저분해져요
      Stat.cleanliness: (weather == 'rain' || weather == 'snow' ? -16 : -8) * p,
      Stat.fullness: -6 * p,
    };
    if (w.pullsOk > 0) gains[Stat.bond] = gains[Stat.bond]! + w.pullsOk * 1.5;
    s.obesity = max(0, s.obesity - 5 * p);
    _touch(brain: persona == 4);
    // 사모예드는 겨울 산책을 정말 좋아해요
    final m = s.simNow.month;
    if (s.breedId == 'samoyed' && (m == 12 || m <= 2)) {
      gains[Stat.happiness] = gains[Stat.happiness]! + 12 * p;
    }
    if (persona == 4) gains[Stat.happiness] = gains[Stat.happiness]! + 6 * p;
    // 활동량이 많은 견종은 산책 만족이 더 커요
    gains[Stat.happiness] =
        gains[Stat.happiness]! * (0.8 + traits.activity * 0.08);
    final good = w.manners.where((e) => e.$1).length;
    final bad = w.manners.length - good;
    final beforeManners = s.walkManners;
    s.walkManners = (s.walkManners + good * 3 - bad).clamp(0, 100).toDouble();
    if (good > 0) gains[Stat.bond] = gains[Stat.bond]! + good * 0.5;
    final applied = <Stat, double>{
      for (final e in gains.entries) e.key: s.stats.add(e.key, e.value),
    };
    if (p >= 0.5) {
      s.walks++;
      s.lastWalk = s.simNow;
    }
    final xpBefore = s.walkXp;
    var xp = w.quests.keys.where(w.isDone).fold(0, (a, q) => a + q.xp);
    if (w.questsDone == w.quests.length) xp += allQuestBonus;
    s.walkXp += xp;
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
      manners: List.of(w.manners),
      mannersGain: s.walkManners - beforeManners,
      quests: Map.of(w.quests),
      xp: xp,
      xpBefore: xpBefore,
    );
    _log('🦮', p >= 1 ? '$minutes분 동안 산책했어요' : '산책을 일찍 끝냈어요 ($minutes분)');
    walk = null;
    _backHome();
  }

  void clearWalkResult() {
    lastWalk = null;
    notifyListeners();
  }

  // ---- 산책 예절: 마주 오는 사람 / 강아지와 인사 ----

  void _note(WalkSession w, bool ok, String text) {
    w.manners.add((ok, text));
    _say(
      '${ok ? '👍' : '⚠️'} $text',
      color: ok ? const Color(0xFFB9F6CA) : const Color(0xFFFFB4A8),
      big: true,
    );
    notifyListeners();
  }

  void _tickMeet(WalkSession w, double sec) {
    final m = w.meet;
    if (m == null) {
      if (w.pottyActive || w.seekingBin || pendingEvent != null) return;
      if (!w.personDone && w.progress >= w.personAt) {
        w.personDone = true;
        w.meet = MeetSession(dog: false)
          ..phase = MeetPhase.person
          ..notesFrom = w.manners.length;
        stage.call('meetPerson');
        _say(
          '건너편에서 사람이 와요! 짧게 잡기를 꾹 눌러 내 옆에 붙여요',
          color: const Color(0xFFFFD36B),
          big: true,
        );
      } else if (!w.dogDone && w.progress >= w.dogAt) {
        w.dogDone = true;
        final pool = breeds.where((b) => b.id != s.breedId).toList();
        final b = pool[_rng.nextInt(pool.length)];
        final mm = w.meet = MeetSession(dog: true, breedId: b.id)
          ..notesFrom = w.manners.length;
        final r = _rng.nextDouble();
        mm.sig = r < 0.55
            ? DogSignal.good
            : r < 0.85
            ? DogSignal.uneasy
            : DogSignal.danger;
        final looks = signalLooks[mm.sig]!;
        mm.look = looks[_rng.nextInt(looks.length)];
        mm.again = _rng.nextBool() ? DogSignal.good : DogSignal.uneasy;
        mm.againLook = mm.again == DogSignal.good
            ? '둘 다 몸을 말랑하게 흔들며 다시 다가가려 해요'
            : '상대 강아지가 고개를 돌리고 보호자 쪽으로 물러나요';
        mm.accepted = _rng.nextDouble() < 0.8;
        stage.call('meetDog', [b.id]);
      }
      return;
    }
    m.t += sec;
    switch (m.phase) {
      case MeetPhase.asking:
        if (m.t > 1.4) {
          if (m.accepted) {
            m.phase = MeetPhase.reading;
            m.t = 0;
            stage.call('meetSignal', [m.sig.stageId]);
            _say('"네, 그럼요!" 상대 강아지 모습을 먼저 살펴봐요', big: true);
          } else {
            _say(
              '"죄송해요, 우리 애가 낯을 가려서요" → 괜찮아요! 짧게 잡고 지나가요',
              color: const Color(0xFFFFD36B),
              big: true,
            );
            _meetPass(m);
          }
        }
      case MeetPhase.sniffing:
        if (m.second && m.t > 2.6) {
          _meetLeave(m);
        } else if (!m.second && m.t > 5.5) {
          _note(w, false, '인사가 너무 길었어요. 3초쯤에서 "가자!" 하고 불러요');
          stage.call('meetSignal', ['growl']);
          m.phase = MeetPhase.warned;
          m.t = 0;
        }
      case MeetPhase.warned:
        if (m.t > 1.8) _meetLeave(m);
      case MeetPhase.rush:
        if (m.t > 2.2) _meetPass(m);
      default:
        break;
    }
  }

  void _meetPass(MeetSession m) {
    m.phase = MeetPhase.passing;
    m.t = 0;
    stage.call('meetPass');
    notifyListeners();
  }

  void _meetLeave(MeetSession m) {
    m.phase = MeetPhase.leaving;
    m.t = 0;
    stage.call('meetLeave');
    notifyListeners();
  }

  MeetSession? _meetAt(MeetPhase p) {
    final m = walk?.meet;
    return m != null && m.phase == p ? m : null;
  }

  /// 멀리서 멈추고 "인사해도 될까요?"
  void meetAsk() {
    final m = _meetAt(MeetPhase.spotted);
    if (m == null) return;
    m.phase = MeetPhase.asking;
    m.t = 0;
    stage.call('meetHold');
    _note(walk!, true, '멀리서 멈추고 "인사해도 될까요?" 먼저 물어봤어요');
  }

  /// 인사 없이 지나가기
  void meetSkip() {
    final m = _meetAt(MeetPhase.spotted);
    if (m == null) return;
    _note(walk!, true, '인사 없이 차분히 지나가기도 좋은 예절이에요. 짧게 잡고 지나가요');
    _meetPass(m);
  }

  /// 신호를 보고 다가갈지(true) 거리를 둘지(false)
  void meetRead(bool approach) {
    final m = _meetAt(MeetPhase.reading);
    if (m == null) return;
    final w = walk!;
    if (m.sig == DogSignal.good) {
      if (approach) {
        m.phase = MeetPhase.how;
        m.t = 0;
        _say('몸이 부드러워요. 어떻게 다가갈까요?', big: true);
        notifyListeners();
      } else {
        _note(w, true, '지나쳐도 괜찮아요. 모든 개와 인사할 필요는 없어요');
        _meetPass(m);
      }
      return;
    }
    if (approach) {
      _note(
        w,
        false,
        m.sig == DogSignal.danger
            ? '위험 신호였어요! 몸이 굳고 노려보면 바로 떨어져요'
            : '불편하다는 신호였어요. 무서워하는 강아지는 억지로 인사시키지 않아요',
      );
      stage.call('meetSignal', ['growl']);
      m.phase = MeetPhase.warned;
      m.t = 0;
    } else {
      _note(
        w,
        true,
        m.sig == DogSignal.danger
            ? '잘 읽었어요! 위험 신호엔 조용히 거리를 벌려요'
            : '잘 읽었어요! 불편해하면 거리를 두고 지나가요',
      );
      _meetPass(m);
    }
  }

  /// 반원 그리며 옆으로(true) / 정면으로 곧장(false)
  void meetHow(bool curve) {
    final m = _meetAt(MeetPhase.how);
    if (m == null) return;
    m.phase = MeetPhase.approaching;
    m.t = 0;
    stage.call('meetApproach', [curve]);
    notifyListeners();
  }

  void _meetArrived(bool curve) {
    final w = walk, m = _meetAt(MeetPhase.approaching);
    if (w == null || m == null) return;
    if (curve) {
      _note(w, true, '반원을 그리며 옆쪽으로 다가갔어요. 3초쯤 냄새 맡게 해요');
      m.phase = MeetPhase.sniffing;
      m.t = 0;
      stage.call('meetSniff');
    } else {
      _note(w, false, '정면으로 곧장 다가가면 위협으로 느껴요. 반원을 그리며 옆으로!');
      stage.call('meetSignal', ['growl']);
      m.phase = MeetPhase.warned;
      m.t = 0;
    }
  }

  /// "가자!" 하고 불러 떨어뜨리기
  void meetGo() {
    final m = _meetAt(MeetPhase.sniffing);
    if (m == null) return;
    if (m.second) {
      _meetLeave(m);
      return;
    }
    final w = walk!;
    if (m.t < 1.5) {
      _note(w, true, '조금 짧았지만 괜찮아요. 3초쯤이 딱 좋아요');
    } else {
      _note(w, true, '3초 인사 후 "가자!" 완벽해요');
    }
    m.phase = MeetPhase.again;
    m.t = 0;
    stage
      ..call('meetStay')
      ..call('meetSignal', [m.again.stageId]);
    notifyListeners();
  }

  /// 조금 더 인사(true) / 끝내기(false)
  void meetAgain(bool more) {
    final m = _meetAt(MeetPhase.again);
    if (m == null) return;
    final w = walk!;
    final both = m.again == DogSignal.good;
    if (more && both) {
      _note(w, true, '둘 다 원해서 조금 더 인사해요');
      m.second = true;
      m.phase = MeetPhase.sniffing;
      m.t = 0;
      stage.call('meetSniff');
    } else if (more) {
      _note(w, false, '한쪽이라도 피하면 인사를 끝내요');
      stage.call('meetSignal', ['growl']);
      m.phase = MeetPhase.warned;
      m.t = 0;
    } else {
      _note(w, true, both ? '기분 좋게 인사를 마무리했어요' : '한쪽이 피하면 끝내기, 잘했어요');
      _meetLeave(m);
    }
  }

  void _meetResult(String kind, {required bool ok, required bool lunge}) {
    final w = walk;
    if (w == null) return;
    if (kind == 'person') {
      _note(
        w,
        ok,
        ok
            ? '사람이 지나갈 때까지 짧게 잡아 옆에 붙였어요'
            : lunge
            ? '강아지가 사람에게 달려들었어요. 사람이 오면 짧게 잡아요'
            : '사람이 다 지나갈 때까지 짧게 잡아 주세요',
      );
    } else {
      _note(w, ok, ok ? '짧게 잡고 차분히 지나갔어요' : '지나갈 때도 짧게 잡아 거리를 둬요');
    }
  }

  // ---- 3D 상황: 말썽 자국 · 아픈 모습 · 견종 습관 · 해결 소품 ----

  void _syncMess() => stage.call('setMess', [
    [
      for (final e in s.messes.entries) [e.key, e.value],
    ],
  ]);

  String _habitKey = '';

  /// 견종 능력치를 3D 강아지의 평소 습관으로 (짖기·뛰어다니기·졸졸 따라오기·말썽 냄새·숨기)
  void _syncHabits() {
    final t = traits;
    final lonelyNow = aloneHours > 2;
    double lv(int v) => (v - 1) / 4;
    var mischief = (lv(t.mischief) * (0.6 + s.anxiety / 100)).clamp(0.0, 1.0);
    // 노즈워크 매트가 있으면 심심함을 풀어서 말썽 습관이 줄어요
    if (hasDecor('nosework')) mischief *= 0.6;
    final h = <String, Object>{
      'bark': lv(t.barking),
      'active': lv(t.activity),
      'lonely': lonelyNow ? lv(t.lonely) : 0.0,
      'mischief': mischief,
      'sniff': s.breedId == 'beagle' || persona == 4 ? 1.0 : 0.3,
      'hide': s.breedId == 'mix' && s.trust < 30,
      'howl':
          persona == 3 ||
              (lonelyNow && const {'beagle', 'samoyed'}.contains(s.breedId))
          ? 0.6
          : 0.0,
    };
    final key = h.toString();
    if (key == _habitKey) return;
    _habitKey = key;
    stage.call('setHabits', [h]);
  }

  void _applyScene(EventScene sc, SimEvent e) {
    final m = sc.mess;
    if (m != null && mode == SimMode.home) {
      if (m == 'pee') {
        s.peeOnFloor = true;
        stage.showProp('pee', true);
      } else {
        s.messes[m] = m == 'fur' ? 3 : max(1, s.messes[m] ?? 0);
        _syncMess();
      }
    }
    if (sc.sick != null && e.medical) {
      s.sickness = sc.sick;
      stage.call('setSick', [sc.sick]);
    }
    if (sc.walkAct != null && walk != null) stage.call('walkAct', [sc.walkAct]);
  }

  /// 바르게 대처하면: 자국을 치우고, 병원에 가면 낫고, 해결 소품을 설치해요
  void _resolveScene(SimEvent e, EventChoice c) {
    final sc = sceneOf(e.id);
    if (sc == null) return;
    if (!c.correct) {
      if (sc.sick != null && e.medical) {
        _feedback.add(
          SimFeedback(
            '🤒 ${sickNames[sc.sick] ?? '아파요'} · 🏥 병원 버튼으로 진료받을 수 있어요',
            color: const Color(0xFFFFB4A8),
            y: 0.42,
          ),
        );
      } else if (sc.mess != null && sc.mess != 'pee') {
        _feedback.add(
          SimFeedback(
            '🧹 ${messNames[sc.mess] ?? '자국'}이 남았어요 · 눌러서 치워요',
            color: Colors.white,
            y: 0.42,
          ),
        );
      }
      return;
    }
    if (sc.mess != null && sc.mess != 'pee' && sc.mess != 'fur') {
      s.messes.remove(sc.mess);
      _syncMess();
    }
    if (sc.mess == 'pee') {
      s.peeOnFloor = false;
      stage.showProp('pee', false);
    }
    if (sc.sick != null || e.id.endsWith('_worse')) {
      s.sickness = null;
      stage.call('setSick', [null]);
    }
    if (sc.fix != null) _installFix(sc.fix!);
  }

  /// 해결 소품 설치 (없으면 사서 놓아요)
  void _installFix(String id) {
    final item = shopItemById(id);
    if (item == null) return;
    final had = owns(id), placed = hasDecor(id);
    if (had && placed) return;
    if (!had) {
      s.owned.add(id);
      _spend(ExpenseCategory.home, '해결 소품: ${item.name}', item.price);
    }
    if (!placed) s.placed.add(id);
    _syncDecor();
    _feedback.add(
      SimFeedback(
        '🛠️ ${item.emoji} ${item.name} 설치! ${item.effect ?? ''}',
        color: const Color(0xFFB9F6CA),
        big: true,
        y: 0.36,
      ),
    );
    _log(item.emoji, '해결 소품을 설치했어요: ${item.name}');
  }

  void _cleanOne(String kind) {
    if (!s.messes.containsKey(kind)) return;
    s.messes.remove(kind);
    if (kind == 'fur') s.furAcc = 0;
    _syncMess();
    _gain({Stat.cleanliness: 4});
    _say('🧹 ${messNames[kind] ?? '자국'} 치웠어요', color: Colors.white);
    _log('🧹', '${messNames[kind] ?? kind} 치웠어요');
    _after();
  }

  // ---- 소파: 산책 예절 공부 ----

  void openManners() {
    mannersOpen = true;
    stage.call('goSofa');
    notifyListeners();
  }

  void closeManners() {
    mannersOpen = false;
    notifyListeners();
  }

  /// 퀴즈를 다 풀었을 때. 처음 맞힌 만큼 산책 예절 점수가 올라요
  void finishMannersQuiz(int correct) {
    final before = s.mannersQuizBest;
    if (correct > before) {
      s.mannersQuizBest = correct;
      final gain = (correct - before) * 2.0;
      s.walkManners = min(100, s.walkManners + gain);
      s.stats.add(Stat.bond, 1);
      _feedback.add(
        SimFeedback(
          '🐾 산책 예절 +${gain.round()}',
          color: const Color(0xFFB9F6CA),
          y: 0.42,
        ),
      );
    }
    _log('📖', '소파에서 산책 예절을 공부했어요 ($correct/${mannersQuiz.length})');
    _after();
  }

  /// 저녁에 잠들면 어두워지고, 깰 때쯤(기력 85 이상) 서서히 밝아짐. 낮잠은 그대로
  void _syncNight({bool force = false}) {
    var k = 0.0;
    if (mode == SimMode.home && s.sleeping && _nightSleep) {
      k = s.isNight
          ? 1
          : ((99 - s.stats[Stat.energy]) / 14).clamp(0.12, 1.0).toDouble();
    }
    if (force || (k - _night).abs() > 0.02 || (k == 0) != (_night == 0)) {
      _night = k;
      stage.call('setNight', [k, force]);
    }
  }

  // ------------------------------------------------------------------
  // 내부 도우미
  // ------------------------------------------------------------------

  void _onStage(StageEvent e) {
    switch (e.type) {
      case 'dogShown':
        dogShown = true;
      case 'ready':
        dogShown = false;
        padTraining = null;
        if (s.padSkill > 0) stage.call('setPad', [true]);
        // 저장된 상태를 3D 장면에 반영
        if (mode != SimMode.home) {
          walk = null;
          mode = SimMode.home;
        }
        stage.call('setBreed', [s.breedId]);
        _syncDecor();
        if (room != null) _syncRoom();
        stage.setScene('home');
        {
          if (s.poopOnFloor) stage.showProp('poop', true);
          if (s.peeOnFloor) stage.showProp('pee', true);
          if (s.sleeping) stage.showProp('zzz', true);
          if (s.slipperChewed) stage.showProp('slipper', true);
        }
        _syncStage(force: true);
        _syncMess();
        stage.call('setSick', [s.sickness]);
        _habitKey = '';
        _syncHabits();
        if (s.sleeping) _nightSleep = _evening;
        _syncNight(force: true);
        _syncSky(force: true);
      case 'weather':
        weather = e.data['kind'] as String?;
        temp = (e.data['temp'] as num?)?.toInt() ?? 0;
        notifyListeners();
      case 'padArrived':
        final p = padTraining;
        if (p != null && p.phase == PadPhase.leading) {
          p.phase = p.dry ? PadPhase.praise : PadPhase.going;
          p.t = 0;
          notifyListeners();
        }
      case 'tapMess':
        _cleanOne(e.data['kind'] as String? ?? '');
      case 'tapSofa':
        if (mode == SimMode.home &&
            pendingEvent == null &&
            padTraining == null &&
            !treatAiming) {
          openManners();
        }
      case 'meetNear':
        final m = walk?.meet;
        if (m != null && m.phase == MeetPhase.coming) {
          m.phase = MeetPhase.spotted;
          m.t = 0;
          notifyListeners();
        }
      case 'meetRush':
        final w = walk, m = w?.meet;
        if (w != null && m != null) {
          _note(w, false, '멈추지 않고 다가갔더니 강아지가 달려들었어요. 멀리서 멈추고 먼저 물어봐요');
          m.phase = MeetPhase.rush;
          m.t = 0;
        }
      case 'meetArrived':
        _meetArrived(e.data['curve'] == true);
      case 'meetResult':
        _meetResult(
          e.data['kind'] as String? ?? '',
          ok: e.data['ok'] == true,
          lunge: e.data['lunge'] == true,
        );
      case 'meetGone':
        final w = walk;
        if (w != null) {
          final m = w.meet;
          final notes = m == null ? const <(bool, String)>[] : w.manners.sublist(m.notesFrom);
          // 이번 만남에서 실수가 없었으면 퀘스트 성공
          if (notes.isNotEmpty && notes.every((n) => n.$1)) {
            _quest(w, m!.dog ? WalkQuest.friend : WalkQuest.person);
          }
          w.meet = null;
          notifyListeners();
        }
      case 'tapDog':
        if (mode == SimMode.home &&
            pendingEvent == null &&
            padTraining == null &&
            !treatAiming) {
          pet(x: e.x, y: e.y);
        }
      case 'animFinished':
        if (e.name == 'Eating' && mode == SimMode.home && !treatAiming) {
          stage.showProp('bowl', false);
        }
      case 'treatThrown':
        treatAiming = false;
        notifyListeners();
      case 'boneGot':
        final w = walk;
        if (w != null) {
          _feedback.add(SimFeedback('🦴 +1', x: e.x, y: e.y, color: const Color(0xFFFFD36B)));
          _quest(w, WalkQuest.bones);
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
            _quest(w, WalkQuest.leash);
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
          walk!.binsGone = true;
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
    _syncHabits();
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
      SimFeedback(text, color: color, x: x, y: y ?? (mode == SimMode.walk ? 0.42 : 0.28), big: big),
    );
  }

  void _log(String emoji, String text) {
    s.log.add(LogEntry(at: s.simNow, emoji: emoji, text: text));
    if (s.log.length > 300) s.log.removeRange(0, s.log.length - 300);
  }

  void _after({bool saveNow = true}) {
    _lastAction = DateTime.now();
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
    if (mode != SimMode.home || treatAiming || padTraining != null) return null;
    if (s.sleeping) return '쿨쿨… 💤';
    if (hasMess) return '바닥에 실수를 했어요… 🧻';
    if (st[Stat.bladder] > 80) return '쉬 마려워요! 산책이나 배변 패드로 🚽';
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
    if (s.sleeping) return _nightSleep ? '밤잠' : '낮잠';
    return '우리 집';
  }

  Readiness get readiness => Readiness.of(s);
}
