import '../util/josa.dart';
import 'expense.dart';
import 'stat.dart';

/// 입양 전 시뮬레이션 전체 저장 상태.
class SimState {
  SimState({
    required this.dogName,
    required this.breed,
    required this.startedSim,
    required this.simNow,
    required this.lastRealUpdate,
    required this.stats,
    this.speed = 1,
    this.budget = 1000000,
    this.sleeping = false,
    this.poopOnFloor = false,
    this.peeOnFloor = false,
    this.slipperChewed = false,
    this.treatsToday = 0,
    this.treatDay = 0,
    this.lastBath,
    this.lastWalk,
    this.lastMonthlyCare,
    this.lastEventAt,
    Map<String, DateTime>? eventSeen,
    List<Expense>? expenses,
    List<LogEntry>? log,
    this.eventsCorrect = 0,
    this.eventsTotal = 0,
    this.goodHours = 0,
    this.totalHours = 0,
    this.neglectHours = 0,
    this.accidents = 0,
    this.walks = 0,
    this.pottyTraining = 0,
    this.outdoorPotty = 0,
    this.walkManners = 0,
    this.mannersQuizBest = 0,
    this.meals = 0,
    this.pets = 0,
    this.overfeeds = 0,
    List<String>? owned,
    List<String>? placed,
    this.wallpaper = 'cream',
    this.breedId = 'shiba',
    this.breedChosen = false,
  }) : eventSeen = eventSeen ?? {},
       expenses = expenses ?? [],
       owned = owned ?? [],
       placed = placed ?? [],
       log = log ?? [];

  String dogName;
  String breed;

  /// 체험을 시작한 게임 속 시각
  DateTime startedSim;

  /// 현재 게임 속 시각 (speed 배속으로 흐름)
  DateTime simNow;

  /// 마지막으로 시간을 계산한 실제 시각
  DateTime lastRealUpdate;

  /// 1 = 실제 시간, 60 = 실제 1분이 게임 1시간
  double speed;

  DogStats stats;
  int budget;
  bool sleeping;
  bool poopOnFloor;
  bool peeOnFloor;
  bool slipperChewed;
  int treatsToday;
  int treatDay;
  DateTime? lastBath;
  DateTime? lastWalk;
  DateTime? lastMonthlyCare;
  DateTime? lastEventAt;
  Map<String, DateTime> eventSeen;
  List<Expense> expenses;
  List<LogEntry> log;

  // 입양 준비도 계산용 기록
  int eventsCorrect;
  int eventsTotal;
  double goodHours;
  double totalHours;
  double neglectHours;
  int accidents;
  int walks;

  /// 실외배변 훈련도 (0~100): 높을수록 집에서 오래 참고 실수가 줄어요
  double pottyTraining;
  int outdoorPotty;

  /// 산책 예절 (0~100): 마주 오는 사람 앞에서 짧게 잡기, 다른 강아지와 예의 있게 인사하기
  double walkManners;

  /// 소파 학습 퀴즈 최고 점수 (맞힌 개수)
  int mannersQuizBest;

  /// 산책 퀘스트로 모은 경험치
  int walkXp = 0;

  /// 집 배변 패드 훈련도 (0~100): 높을수록 스스로 패드를 써요
  double padSkill = 0;
  int meals;
  int pets;
  int overfeeds;

  /// 집 꾸미기: 산 물건, 방에 놓은 물건, 벽지
  List<String> owned;
  List<String> placed;
  String wallpaper;

  /// 견종 (data/breeds.dart 의 id) · 처음에 견종을 골랐는지
  String breedId;
  bool breedChosen;

  // ---- 견종별 키우기 (breed_profiles.dart) ----
  DateTime? lastBrush;
  DateTime? lastBrainPlay;

  /// 마지막으로 돌봐 준 때 (오래 혼자 두었는지 보는 기준)
  DateTime? lastTouch;

  /// 신뢰도 0~100: 정답 대처로 오르고 혼내면 떨어짐. 믹스견은 0에서 시작
  double trust = 50;

  /// 불안 0~100: 혼내거나 오래 혼자 두면 오름. 높으면 말썽이 늘어요
  double anxiety = 10;

  /// 비만도 0~100: 간식·과식으로 오르고 산책으로 내려가요
  double obesity = 0;

  /// 말썽 이벤트별로 바르게 대처한 횟수 (많을수록 같은 말썽이 덜 나옴)
  Map<String, int> learned = {};

  /// 이어지는 이벤트 (응급을 미루면 악화): id → 나타날 때
  Map<String, DateTime> followUps = {};

  /// 남은 표시: oily(기름진 음식), treat(간식 더 줌) → 언제
  Map<String, DateTime> flags = {};

  /// 믹스견: 무작위 능력치, 숨은 성격 번호, 공개 여부, 첫 검진
  List<int>? mixTraits;
  int mixPersona = -1;
  bool personaShown = false;
  DateTime? mixCheckup;

  /// 바닥에 남은 말썽 자국: 종류 → 정도(1~3)
  Map<String, int> messes = {};

  /// 털이 쌓이는 정도 (1 이 되면 털 뭉치 한 단계)
  double furAcc = 0;

  /// 진료받을 때까지 계속 보이는 아픈 모습 (event_scenes.dart sickNames)
  String? sickness;

  int get spent => expenses.fold(0, (a, e) => a + e.amount);
  int get wallet => budget - spent;

  /// 체험 며칠째 (1부터)
  int get day => simNow.difference(startedSim).inHours ~/ 24 + 1;
  int get dayIndex => simNow.difference(startedSim).inHours ~/ 24;
  double get elapsedDays => simNow.difference(startedSim).inMinutes / (60 * 24);

  bool get isNight => simNow.hour >= 22 || simNow.hour < 6;

  factory SimState.fresh(DateTime now, {String name = '콩이'}) {
    final s = SimState(
      dogName: name,
      breed: '시바견',
      startedSim: now,
      simNow: now,
      lastRealUpdate: now,
      stats: DogStats.initial(),
      lastMonthlyCare: now,
      lastBath: now.subtract(const Duration(days: 3)),
      lastWalk: now,
    );
    // 입양 첫날 드는 기본 비용
    const setup = [
      ('켄넬·방석', 89000, ExpenseCategory.setup),
      ('밥그릇·물그릇', 18000, ExpenseCategory.setup),
      ('목줄·리드줄·배변봉투', 32000, ExpenseCategory.setup),
      ('배변패드 100매', 21000, ExpenseCategory.hygiene),
      ('퍼피 사료 2kg', 32000, ExpenseCategory.food),
      ('장난감·노즈워크', 25000, ExpenseCategory.setup),
      ('동물등록 (내장형 칩)', 20000, ExpenseCategory.medical),
      ('첫 건강검진', 45000, ExpenseCategory.medical),
    ];
    for (final (t, a, c) in setup) {
      s.expenses.add(Expense(at: now, category: c, title: t, amount: a));
    }
    s.log.add(
      LogEntry(
        at: now,
        emoji: '🏠',
        text: '${josa(s.dogName, '이', '가')} 우리 집에 왔어요!',
      ),
    );
    return s;
  }

  Map<String, dynamic> toJson() => {
    'v': 1,
    'name': dogName,
    'breed': breed,
    'startedSim': startedSim.millisecondsSinceEpoch,
    'simNow': simNow.millisecondsSinceEpoch,
    'lastReal': lastRealUpdate.millisecondsSinceEpoch,
    'speed': speed,
    'stats': stats.toJson(),
    'budget': budget,
    'sleeping': sleeping,
    'poop': poopOnFloor,
    'pee': peeOnFloor,
    'slipper': slipperChewed,
    'treats': treatsToday,
    'treatDay': treatDay,
    'lastBath': lastBath?.millisecondsSinceEpoch,
    'lastWalk': lastWalk?.millisecondsSinceEpoch,
    'lastMonthly': lastMonthlyCare?.millisecondsSinceEpoch,
    'lastEvent': lastEventAt?.millisecondsSinceEpoch,
    'seen': {
      for (final e in eventSeen.entries) e.key: e.value.millisecondsSinceEpoch,
    },
    'expenses': [for (final e in expenses) e.toJson()],
    'log': [
      for (final e in log.length > 200 ? log.sublist(log.length - 200) : log)
        e.toJson(),
    ],
    'eventsCorrect': eventsCorrect,
    'eventsTotal': eventsTotal,
    'goodHours': goodHours,
    'totalHours': totalHours,
    'neglectHours': neglectHours,
    'accidents': accidents,
    'walks': walks,
    'pottyTraining': pottyTraining,
    'outdoorPotty': outdoorPotty,
    'walkManners': walkManners,
    'mannersQuizBest': mannersQuizBest,
    'walkXp': walkXp,
    'padSkill': padSkill,
    'meals': meals,
    'pets': pets,
    'overfeeds': overfeeds,
    'owned': owned,
    'placed': placed,
    'wall': wallpaper,
    'breedId': breedId,
    'breedChosen': breedChosen,
    'lastBrush': lastBrush?.millisecondsSinceEpoch,
    'lastBrain': lastBrainPlay?.millisecondsSinceEpoch,
    'lastTouch': lastTouch?.millisecondsSinceEpoch,
    'trust': trust,
    'anxiety': anxiety,
    'obesity': obesity,
    'learned': learned,
    'followUps': {
      for (final e in followUps.entries) e.key: e.value.millisecondsSinceEpoch,
    },
    'flags': {
      for (final e in flags.entries) e.key: e.value.millisecondsSinceEpoch,
    },
    'mixTraits': mixTraits,
    'mixPersona': mixPersona,
    'personaShown': personaShown,
    'mixCheckup': mixCheckup?.millisecondsSinceEpoch,
    'messes': messes,
    'furAcc': furAcc,
    'sickness': sickness,
  };

  factory SimState.fromJson(Map<String, dynamic> j) {
    DateTime t(String k) => DateTime.fromMillisecondsSinceEpoch(j[k] as int);
    DateTime? tn(String k) =>
        j[k] == null ? null : DateTime.fromMillisecondsSinceEpoch(j[k] as int);
    double d(String k) => (j[k] as num?)?.toDouble() ?? 0;
    int i(String k) => (j[k] as num?)?.toInt() ?? 0;
    final st = SimState(
      dogName: j['name'] as String,
      breed: j['breed'] as String? ?? '시바견',
      startedSim: t('startedSim'),
      simNow: t('simNow'),
      lastRealUpdate: t('lastReal'),
      speed: d('speed') == 0 ? 1 : d('speed'),
      stats: DogStats.fromJson((j['stats'] as Map).cast<String, dynamic>()),
      budget: i('budget'),
      sleeping: j['sleeping'] == true,
      poopOnFloor: j['poop'] == true,
      peeOnFloor: j['pee'] == true,
      slipperChewed: j['slipper'] == true,
      treatsToday: i('treats'),
      treatDay: i('treatDay'),
      lastBath: tn('lastBath'),
      lastWalk: tn('lastWalk'),
      lastMonthlyCare: tn('lastMonthly'),
      lastEventAt: tn('lastEvent'),
      eventSeen: {
        for (final e in ((j['seen'] as Map?) ?? {}).entries)
          e.key as String: DateTime.fromMillisecondsSinceEpoch(e.value as int),
      },
      expenses: [
        for (final e in (j['expenses'] as List? ?? []))
          Expense.fromJson((e as Map).cast<String, dynamic>()),
      ],
      log: [
        for (final e in (j['log'] as List? ?? []))
          LogEntry.fromJson((e as Map).cast<String, dynamic>()),
      ],
      eventsCorrect: i('eventsCorrect'),
      eventsTotal: i('eventsTotal'),
      goodHours: d('goodHours'),
      totalHours: d('totalHours'),
      neglectHours: d('neglectHours'),
      accidents: i('accidents'),
      walks: i('walks'),
      pottyTraining: d('pottyTraining'),
      outdoorPotty: i('outdoorPotty'),
      walkManners: d('walkManners'),
      mannersQuizBest: i('mannersQuizBest'),
      meals: i('meals'),
      pets: i('pets'),
      overfeeds: i('overfeeds'),
      owned: [for (final e in (j['owned'] as List? ?? [])) e as String],
      placed: [for (final e in (j['placed'] as List? ?? [])) e as String],
      wallpaper: j['wall'] as String? ?? 'cream',
      breedId: j['breedId'] as String? ?? 'shiba',
      breedChosen: j['breedChosen'] == true,
    )
      ..walkXp = i('walkXp')
      ..padSkill = d('padSkill');
    Map<String, DateTime> times(String k) => {
      for (final e in ((j[k] as Map?) ?? {}).entries)
        e.key as String: DateTime.fromMillisecondsSinceEpoch(e.value as int),
    };
    return st
      ..lastBrush = tn('lastBrush')
      ..lastBrainPlay = tn('lastBrain')
      ..lastTouch = tn('lastTouch')
      ..trust = (j['trust'] as num?)?.toDouble() ?? 50
      ..anxiety = (j['anxiety'] as num?)?.toDouble() ?? 10
      ..obesity = d('obesity')
      ..learned = {
        for (final e in ((j['learned'] as Map?) ?? {}).entries)
          e.key as String: (e.value as num).toInt(),
      }
      ..followUps = times('followUps')
      ..flags = times('flags')
      ..mixTraits = (j['mixTraits'] as List?)
          ?.map((e) => (e as num).toInt())
          .toList()
      ..mixPersona = (j['mixPersona'] as num?)?.toInt() ?? -1
      ..personaShown = j['personaShown'] == true
      ..mixCheckup = tn('mixCheckup')
      ..messes = {
        for (final e in ((j['messes'] as Map?) ?? {}).entries)
          e.key as String: (e.value as num).toInt(),
      }
      ..furAcc = d('furAcc')
      ..sickness = j['sickness'] as String?;
  }
}
