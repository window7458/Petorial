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
    'meals': meals,
    'pets': pets,
    'overfeeds': overfeeds,
    'owned': owned,
    'placed': placed,
    'wall': wallpaper,
    'breedId': breedId,
    'breedChosen': breedChosen,
  };

  factory SimState.fromJson(Map<String, dynamic> j) {
    DateTime t(String k) => DateTime.fromMillisecondsSinceEpoch(j[k] as int);
    DateTime? tn(String k) =>
        j[k] == null ? null : DateTime.fromMillisecondsSinceEpoch(j[k] as int);
    double d(String k) => (j[k] as num?)?.toDouble() ?? 0;
    int i(String k) => (j[k] as num?)?.toInt() ?? 0;
    return SimState(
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
      meals: i('meals'),
      pets: i('pets'),
      overfeeds: i('overfeeds'),
      owned: [for (final e in (j['owned'] as List? ?? [])) e as String],
      placed: [for (final e in (j['placed'] as List? ?? [])) e as String],
      wallpaper: j['wall'] as String? ?? 'cream',
      breedId: j['breedId'] as String? ?? 'shiba',
      breedChosen: j['breedChosen'] == true,
    );
  }
}
