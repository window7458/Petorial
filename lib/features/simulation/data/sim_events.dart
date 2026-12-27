import '../models/expense.dart';
import '../models/sim_state.dart';
import '../models/stat.dart';

/// 돌발 이벤트의 선택지.
class EventChoice {
  const EventChoice({
    required this.label,
    required this.result,
    this.correct = false,
    this.delta = const {},
    this.cost = 0,
    this.costCategory = ExpenseCategory.etc,
    this.costTitle,
    this.anim,
    this.trust,
    this.scold = false,
    this.followUp,
    this.followUpHours = 3,
    this.flag,
  });

  final String label;

  /// 고른 뒤 보여 줄 결과 설명
  final String result;

  /// 바람직한 대처인지 (입양 준비도에 반영)
  final bool correct;
  final StatDelta delta;
  final int cost;
  final ExpenseCategory costCategory;
  final String? costTitle;
  final String? anim;

  /// 신뢰도 변화. null 이면 정답 +4, 혼내기 -6, 그 밖 0
  final double? trust;

  /// 혼내는 선택지: 신뢰도가 떨어지고 불안이 늘지만 말썽은 줄지 않음
  final bool scold;

  /// 고르면 몇 시간 뒤 이어지는 이벤트 id (응급을 미루면 악화)
  final String? followUp;
  final double followUpHours;

  /// 고르면 남는 표시 (예: 'oily' 기름진 음식을 먹음)
  final String? flag;
}

/// 이벤트 종류: 말썽 / 건강(확률) / 응급(바로 병원만 정답) / 일반
enum EventKind { general, mischief, health, emergency }

/// 돌발 이벤트 정의.
class SimEvent {
  const SimEvent({
    required this.id,
    required this.emoji,
    required this.title,
    required this.body,
    required this.lesson,
    required this.choices,
    this.when,
    this.weight = 1,
    this.cooldownHours = 24,
    this.walk = false,
    this.medical = false,
    this.anim,
    this.prop,
    this.breeds,
    this.tags = const {},
    this.kind = EventKind.general,
    this.followOnly = false,
  });

  final String id;

  /// 이 견종들에서만 나옴 (null 이면 모두)
  final Set<String>? breeds;

  /// 발생 규칙용 표시: alone(혼자 오래), mat(빗질 거름), disc(디스크), heat(더위),
  /// pancreas(기름진 음식), steal(음식 훔치기), swallow(물건 삼킴), shy(믹스견 첫 며칠)
  final Set<String> tags;
  final EventKind kind;

  /// 다른 이벤트에서 이어질 때만 나옴 (무작위로 뽑지 않음)
  final bool followOnly;
  final String emoji;
  final String title;
  final String body;

  /// 결과 화면에서 알려 줄 배경 지식
  final String lesson;
  final List<EventChoice> choices;

  /// 발생 조건. null 이면 언제든.
  final bool Function(SimState s)? when;
  final double weight;
  final int cooldownHours;

  /// 산책 중에만 나오는 이벤트
  final bool walk;

  /// 건강 관련 정보라 "진단 아님" 안내가 필요한 이벤트
  final bool medical;

  /// 이벤트가 뜰 때 강아지 동작 / 소품
  final String? anim;
  final String? prop;
}

bool _hour(SimState s, int from, int to) {
  final h = s.simNow.hour;
  return from <= to ? (h >= from && h < to) : (h >= from || h < to);
}

/// 집에서 일어나는 돌발 이벤트
final List<SimEvent> homeEvents = [
  SimEvent(
    id: 'night_whine',
    emoji: '🌙',
    title: '새벽 3시, 낑낑거리는 소리',
    body: '자고 있는데 강아지가 계속 낑낑거려요. 어떻게 할까요?',
    when: (s) => _hour(s, 1, 5),
    weight: 3,
    anim: 'Idle_2_HeadLow',
    lesson: '어린 강아지는 방광이 작아 밤에도 배변이 필요할 수 있어요. 울 때마다 안아 주거나 놀아 주면 "울면 관심을 받는다"고 배우기 쉬워요. 조용히 필요한 것만 해결해 주는 게 좋아요.',
    choices: [
      const EventChoice(
        label: '조용히 배변 패드로 데려간 뒤 다시 재운다',
        correct: true,
        delta: {Stat.bladder: -60, Stat.energy: -5, Stat.bond: 2},
        result: '배변을 마치고 금방 다시 잠들었어요. 피곤하지만 잘 대처했어요!',
      ),
      const EventChoice(
        label: '안쓰러워서 안고 놀아 준다',
        delta: {Stat.happiness: 8, Stat.energy: -10},
        result: '강아지는 좋아했지만, 밤에 울면 놀아 준다고 배웠을지도 몰라요.',
      ),
      const EventChoice(
        label: '시끄러우니 크게 혼낸다',
        delta: {Stat.happiness: -20, Stat.bond: -6},
        result: '강아지가 겁을 먹었어요. 혼내는 건 이유를 이해시키지 못하고 불안만 키워요.',
      ),
    ],
  ),
  const SimEvent(
    id: 'chocolate',
    emoji: '🍫',
    title: '초콜릿을 먹어 버렸어요!',
    body: '식탁에 둔 초콜릿 포장지가 뜯겨 있어요. 강아지가 먹은 것 같아요.',
    cooldownHours: 24 * 7,
    medical: true,
    weight: 0.6,
    lesson: '초콜릿의 테오브로민은 강아지에게 독성이 있어요. 먹은 양·종류·체중을 확인해 바로 동물병원에 연락하세요. 집에서 억지로 토하게 하는 건 위험할 수 있어요. 초콜릿, 포도, 양파, 자일리톨은 손이 닿지 않게 두세요.',
    choices: [
      EventChoice(
        label: '먹은 양을 확인하고 바로 동물병원에 연락한다',
        correct: true,
        cost: 85000,
        costCategory: ExpenseCategory.medical,
        costTitle: '응급 진료 (초콜릿 섭취)',
        delta: {Stat.health: -5, Stat.happiness: -5},
        result: '빠르게 병원 처치를 받아 무사해요. 큰 비용이 들었지만 가장 안전한 선택이었어요.',
      ),
      EventChoice(
        label: '소금물을 먹여 토하게 한다',
        delta: {Stat.health: -30, Stat.happiness: -15},
        cost: 120000,
        costCategory: ExpenseCategory.medical,
        costTitle: '응급 진료 (소금 중독 의심)',
        result: '소금물은 오히려 염분 중독을 일으킬 수 있어요. 결국 병원에 가야 했어요.',
      ),
      EventChoice(
        label: '조금 먹었으니 괜찮겠지, 지켜본다',
        delta: {Stat.health: -35, Stat.happiness: -10},
        result: '몇 시간 뒤 구토와 떨림이 생겼어요. 섭취 직후 대처가 중요해요.',
      ),
    ],
  ),
  SimEvent(
    id: 'slipper',
    emoji: '🩴',
    title: '슬리퍼가 엉망이 됐어요',
    body: '잠깐 사이에 슬리퍼를 물어뜯어 놨어요.',
    when: (s) => s.neglectHours > 4 || s.stats[Stat.happiness] < 35,
    weight: 4,
    cooldownHours: 18,
    prop: 'slipper',
    lesson: '물어뜯기는 심심함·에너지 과잉·이갈이 때문인 경우가 많아요. 놀이와 산책이 부족하면 문제행동이 늘어요. 혼내기보다 씹어도 되는 물건을 주고 활동량을 채워 주세요.',
    choices: [
      const EventChoice(
        label: '씹는 장난감으로 바꿔 주고 같이 놀아 준다',
        correct: true,
        cost: 12000,
        costCategory: ExpenseCategory.etc,
        costTitle: '터그·덴탈 장난감',
        delta: {Stat.happiness: 15, Stat.bond: 3, Stat.energy: -8},
        anim: 'Gallop_Jump',
        result: '장난감에 푹 빠졌어요. 슬리퍼보다 재밌는 걸 찾았네요!',
      ),
      const EventChoice(
        label: '슬리퍼를 보여 주며 크게 혼낸다',
        delta: {Stat.happiness: -15, Stat.bond: -5},
        result: '강아지는 왜 혼나는지 몰라요. 시간이 지난 뒤 혼내면 행동과 연결하지 못해요.',
      ),
      const EventChoice(
        label: '새 슬리퍼를 사고 그냥 둔다',
        cost: 15000,
        costTitle: '새 슬리퍼',
        delta: {Stat.happiness: -3},
        result: '원인이 그대로라 또 물어뜯을 가능성이 높아요.',
      ),
    ],
  ),
  SimEvent(
    id: 'doorbell',
    emoji: '🔔',
    title: '택배 벨소리에 짖기 시작했어요',
    body: '초인종이 울리자 현관을 향해 계속 짖어요.',
    when: (s) => _hour(s, 9, 21) && !s.sleeping,
    anim: 'Attack',
    lesson: '짖을 때 같이 소리를 지르면 함께 짖는다고 느낄 수 있어요. 조용해진 순간을 보상하고, 벨소리에 천천히 익숙해지게 연습하면 좋아요.',
    choices: [
      const EventChoice(
        label: '조용해지는 순간 간식으로 보상한다',
        correct: true,
        delta: {Stat.happiness: 5, Stat.bond: 3, Stat.fullness: 3},
        result: '짖음이 금방 잦아들었어요. 반복하면 벨소리에 차분해질 거예요.',
      ),
      const EventChoice(
        label: '"조용히 해!" 하고 크게 소리친다',
        delta: {Stat.happiness: -8},
        result: '더 흥분해서 짖었어요. 같이 짖는 걸로 받아들였을 수 있어요.',
      ),
      const EventChoice(
        label: '안아서 달래 준다',
        delta: {Stat.happiness: 3},
        result: '잠시 멈췄지만, 짖으면 안아 준다고 배웠을 수 있어요.',
      ),
    ],
  ),
  SimEvent(
    id: 'vomit',
    emoji: '🤢',
    title: '노란 거품을 토했어요',
    body: '아침에 일어나 보니 노란 거품을 토해 놓았어요.',
    when: (s) => s.stats[Stat.fullness] < 30,
    weight: 2,
    medical: true,
    cooldownHours: 48,
    lesson: '공복 시간이 길면 위액(노란 거품)을 토하기도 해요. 급여 간격을 조절해 보고, 반복되거나 기운이 없으면 병원에서 진료를 받아야 해요.',
    choices: [
      const EventChoice(
        label: '밥 시간을 확인하고, 반복되면 병원에 간다',
        correct: true,
        delta: {Stat.fullness: 15, Stat.health: 2},
        result: '급여 간격을 나눠 주자 괜찮아졌어요. 계속 관찰해 주세요.',
      ),
      const EventChoice(
        label: '배고픈가 보다, 한꺼번에 많이 준다',
        delta: {Stat.fullness: 40, Stat.health: -8},
        result: '급하게 먹다가 또 토했어요. 양을 나누어 주는 게 좋아요.',
      ),
      const EventChoice(
        label: '그냥 넘어간다',
        delta: {Stat.health: -5},
        result: '공복 시간이 그대로라 또 토할 수 있어요.',
      ),
    ],
  ),
  SimEvent(
    id: 'separation',
    emoji: '🚪',
    title: '외출하려는데 현관에서 울어요',
    body: '출근 준비를 하자 강아지가 현관까지 따라와 낑낑거려요.',
    when: (s) => _hour(s, 7, 10),
    weight: 2,
    cooldownHours: 36,
    lesson: '외출 직전 길게 인사하면 오히려 이별을 크게 느껴요. 담담하게 나가고, 혼자 있는 시간에 할 노즈워크를 주면 분리불안 예방에 도움이 돼요.',
    choices: [
      const EventChoice(
        label: '노즈워크 장난감을 주고 담담하게 나간다',
        correct: true,
        delta: {Stat.happiness: 4, Stat.bond: 2},
        result: '간식을 찾느라 바빠서 금방 진정했어요.',
      ),
      const EventChoice(
        label: '"금방 올게~" 하고 한참 달래 준다',
        delta: {Stat.happiness: -6},
        result: '긴 인사 뒤 혼자 남으니 더 불안해졌어요.',
      ),
      const EventChoice(
        label: '울음이 그칠 때까지 외출을 미룬다',
        delta: {Stat.happiness: 2},
        result: '오늘은 지각이에요. 울면 보호자가 남는다고 배울 수 있어요.',
      ),
    ],
  ),
  const SimEvent(
    id: 'limp',
    emoji: '🦵',
    title: '다리를 절뚝거려요',
    body: '소파에서 뛰어내린 뒤 뒷다리를 살짝 들고 걸어요.',
    weight: 0.5,
    medical: true,
    cooldownHours: 24 * 10,
    anim: 'Idle_2_HeadLow',
    lesson:
        '소형견은 슬개골 탈구가 잦아요. 높은 곳에서 뛰어내리지 않게 계단·매트를 깔아 주고, 절뚝임이 계속되면 진료를 받아야 해요.',
    choices: [
      EventChoice(
        label: '동물병원에 가서 진료를 받는다',
        correct: true,
        cost: 110000,
        costCategory: ExpenseCategory.medical,
        costTitle: '정형외과 진료·X-ray',
        delta: {Stat.health: 10},
        result: '가벼운 염좌였어요. 진료비는 컸지만 원인을 알고 안심했어요.',
      ),
      EventChoice(
        label: '미끄럼 방지 매트를 깔고 하루 지켜본다',
        cost: 39000,
        costCategory: ExpenseCategory.etc,
        costTitle: '미끄럼 방지 매트',
        delta: {Stat.health: -4},
        result: '다음 날 좋아졌어요. 그래도 계속되면 꼭 진료를 받아야 해요.',
      ),
      EventChoice(
        label: '괜찮아질 거라 생각하고 산책을 나간다',
        delta: {Stat.health: -20, Stat.happiness: -10},
        result: '통증이 심해졌어요. 다친 다리로 무리하면 더 나빠질 수 있어요.',
      ),
    ],
  ),
  const SimEvent(
    id: 'vaccine',
    emoji: '💉',
    title: '예방접종 안내 문자가 왔어요',
    body: '"종합백신 2차 접종 날짜입니다" 동물병원에서 문자가 왔어요.',
    weight: 0.8,
    medical: true,
    cooldownHours: 24 * 14,
    lesson: '어린 강아지는 정해진 간격으로 여러 차례 기초 접종을 해요. 일정은 병원과 상의해 지키는 게 중요해요.',
    choices: [
      EventChoice(
        label: '예약하고 접종한다',
        correct: true,
        cost: 35000,
        costCategory: ExpenseCategory.medical,
        costTitle: '종합백신 접종',
        delta: {Stat.health: 8, Stat.happiness: -4},
        result: '주사를 맞고 조금 시무룩하지만 건강을 지켰어요.',
      ),
      EventChoice(
        label: '바쁘니까 다음 달로 미룬다',
        delta: {Stat.health: -6},
        result: '접종 간격이 벌어지면 면역이 충분히 생기지 않을 수 있어요.',
      ),
    ],
  ),
  SimEvent(
    id: 'heat_walk',
    emoji: '☀️',
    title: '한낮에 산책 가자고 졸라요',
    body: '여름 오후 2시, 리드줄을 물고 와서 산책을 졸라요.',
    when: (s) => _hour(s, 12, 16) && s.simNow.month >= 6 && s.simNow.month <= 9,
    lesson: '여름 한낮 아스팔트는 매우 뜨거워 발바닥 화상 위험이 있어요. 손등을 바닥에 7초 대 보고 뜨거우면 이른 아침이나 저녁에 나가세요.',
    choices: [
      const EventChoice(
        label: '바닥 온도를 확인하고 저녁에 나가기로 한다',
        correct: true,
        delta: {Stat.happiness: -3, Stat.bond: 2},
        result: '대신 실내에서 노즈워크를 했어요. 현명한 선택이에요.',
      ),
      const EventChoice(
        label: '원하니까 바로 나간다',
        delta: {Stat.health: -12, Stat.energy: -20},
        result: '뜨거운 바닥에 발바닥이 빨개졌어요.',
      ),
    ],
  ),
];

/// 산책 중 이벤트
final List<SimEvent> walkEvents = [
  const SimEvent(
    id: 'walk_dog',
    emoji: '🐕',
    title: '다른 강아지를 만났어요',
    body: '맞은편에서 큰 강아지가 다가와요. 우리 강아지가 꼬리를 흔들어요.',
    walk: true,
    cooldownHours: 0,
    weight: 2,
    lesson:
        '모든 강아지가 인사를 좋아하는 건 아니에요. 상대 보호자에게 먼저 물어보고, 리드줄을 짧게 잡은 채 짧게 인사시키세요.',
    choices: [
      EventChoice(
        label: '상대 보호자에게 인사해도 되는지 먼저 묻는다',
        correct: true,
        delta: {Stat.happiness: 12, Stat.bond: 2},
        result: '서로 냄새를 맡고 즐겁게 인사했어요.',
      ),
      EventChoice(
        label: '줄을 길게 풀어 마음껏 달려가게 한다',
        delta: {Stat.happiness: -8, Stat.health: -4},
        result: '상대 강아지가 놀라 으르렁거렸어요. 다치지 않아서 다행이에요.',
      ),
      EventChoice(
        label: '안아 들고 멀리 피한다',
        delta: {Stat.happiness: -2},
        result: '안전하지만, 사회화 기회는 놓쳤어요.',
      ),
    ],
  ),
  const SimEvent(
    id: 'walk_bone',
    emoji: '🍗',
    title: '길에 떨어진 닭뼈를 물었어요!',
    body: '풀숲 냄새를 맡다가 무언가를 입에 물었어요. 닭뼈예요.',
    walk: true,
    cooldownHours: 0,
    medical: true,
    lesson: '익힌 닭뼈는 날카롭게 부서져 장을 다치게 할 수 있어요. 억지로 빼앗으면 삼켜 버리기도 하니 "놔" 교육과 간식 교환을 연습해 두세요.',
    choices: [
      EventChoice(
        label: '간식을 보여 주며 "놔!" 하고 교환한다',
        correct: true,
        delta: {Stat.bond: 3, Stat.fullness: 2},
        result: '뼈를 내려놓고 간식을 받았어요. 연습의 효과예요!',
      ),
      EventChoice(
        label: '입에 손을 넣어 억지로 빼낸다',
        delta: {Stat.bond: -4, Stat.health: -6},
        result: '뺏기지 않으려다 조각을 삼켰어요. 상태를 지켜봐야 해요.',
      ),
    ],
  ),
  const SimEvent(
    id: 'walk_grass',
    emoji: '🌿',
    title: '풀을 뜯어 먹어요',
    body: '잔디를 열심히 씹어 먹고 있어요.',
    walk: true,
    cooldownHours: 0,
    weight: 0.8,
    lesson: '풀을 먹는 건 흔한 행동이지만, 공원 잔디에는 농약·제초제가 뿌려져 있을 수 있어요. 산책로에서는 풀을 먹지 않게 하는 게 안전해요.',
    choices: [
      EventChoice(
        label: '농약이 있을 수 있으니 다른 곳으로 이끈다',
        correct: true,
        delta: {Stat.happiness: -2},
        result: '아쉬워했지만 안전하게 산책을 이어 갔어요.',
      ),
      EventChoice(
        label: '자연스러운 행동이니 마음껏 먹게 둔다',
        delta: {Stat.health: -6},
        result: '집에 와서 배탈이 났어요.',
      ),
    ],
  ),
];
