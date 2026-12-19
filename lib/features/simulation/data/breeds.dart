import 'package:material_ui/material_ui.dart';

/// 견종 정보. id 는 stage.html 의 BREEDS 와 같아야 함.
/// 특성은 일반적인 경향이며 개체마다 다를 수 있음.
class Breed {
  const Breed({
    required this.id,
    required this.name,
    required this.color,
    required this.size,
    required this.weight,
    required this.shedding,
    required this.grooming,
    required this.activity,
    required this.note,
    required this.mealCost,
    required this.salonCost,
    this.energyFactor = 1,
    this.groomFactor = 1,
    this.shelter = false,
  });

  final String id;
  final String name;

  /// 카드 대표 색
  final Color color;
  final String size;
  final String weight;

  /// 1~3 (적음~많음)
  final int shedding;
  final int grooming;
  final int activity;
  final String note;

  /// 사료 1회분, 미용 1회 비용 (원)
  final int mealCost;
  final int salonCost;

  /// 심심함이 생기는 속도, 털이 더러워지는 속도 배율
  final double energyFactor;
  final double groomFactor;

  /// 보호소 입양 (유기견)
  final bool shelter;
}

const breeds = <Breed>[
  Breed(
    id: 'maltese',
    name: '말티즈',
    color: Color(0xFFF7F1EA),
    size: '소형',
    weight: '2~4kg',
    shedding: 1,
    grooming: 3,
    activity: 2,
    note: '눈물 자국과 슬개골 관리가 필요해요. 보호자와 붙어 있기를 좋아해요.',
    mealCost: 600,
    salonCost: 45000,
    energyFactor: 0.9,
    groomFactor: 1.3,
  ),
  Breed(
    id: 'poodle',
    name: '토이 푸들',
    color: Color(0xFFC0703F),
    size: '소형',
    weight: '2~4kg',
    shedding: 1,
    grooming: 3,
    activity: 3,
    note: '털이 거의 빠지지 않지만 곱슬털이 엉키기 쉬워 정기 미용이 필수예요. 영리해서 훈련을 잘 따라요.',
    mealCost: 600,
    salonCost: 55000,
    energyFactor: 1.1,
    groomFactor: 1.2,
  ),
  Breed(
    id: 'shihtzu',
    name: '시츄',
    color: Color(0xFFD7A865),
    size: '소형',
    weight: '4~7kg',
    shedding: 1,
    grooming: 3,
    activity: 1,
    note: '순하고 활동량이 적은 편이에요. 눈이 커서 눈 관리와 얼굴 털 정리가 중요해요.',
    mealCost: 700,
    salonCost: 45000,
    energyFactor: 0.8,
    groomFactor: 1.3,
  ),
  Breed(
    id: 'jindo',
    name: '진돗개',
    color: Color(0xFFEDE4D8),
    size: '중형',
    weight: '15~23kg',
    shedding: 3,
    grooming: 1,
    activity: 3,
    note: '충성심이 강하고 경계심이 있어요. 활동량이 많아 매일 충분한 산책이 필요해요.',
    mealCost: 1500,
    salonCost: 70000,
    energyFactor: 1.35,
  ),
  Breed(
    id: 'bichon',
    name: '비숑 프리제',
    color: Color(0xFFFFFCF8),
    size: '소형',
    weight: '3~6kg',
    shedding: 1,
    grooming: 3,
    activity: 2,
    note: '털 빠짐은 적지만 솜사탕 같은 털을 유지하려면 자주 빗질하고 미용해야 해요.',
    mealCost: 650,
    salonCost: 60000,
    energyFactor: 1.1,
    groomFactor: 1.35,
  ),
  Breed(
    id: 'corgi',
    name: '웰시코기',
    color: Color(0xFFE8893A),
    size: '중형',
    weight: '10~14kg',
    shedding: 3,
    grooming: 2,
    activity: 3,
    note: '다리가 짧고 허리가 길어 체중·허리 관리가 중요해요. 털이 정말 많이 빠져요.',
    mealCost: 1100,
    salonCost: 50000,
    energyFactor: 1.2,
    groomFactor: 1.1,
  ),
  Breed(
    id: 'shiba',
    name: '시바견',
    color: Color(0xFFD9652F),
    size: '중형',
    weight: '8~11kg',
    shedding: 3,
    grooming: 1,
    activity: 3,
    note: '독립적이고 고집이 있어요. 털갈이 시기에 털이 많이 빠져요.',
    mealCost: 1000,
    salonCost: 50000,
    energyFactor: 1.15,
  ),
  Breed(
    id: 'golden',
    name: '골든 리트리버',
    color: Color(0xFFE6B06A),
    size: '대형',
    weight: '25~34kg',
    shedding: 3,
    grooming: 2,
    activity: 3,
    note: '사람을 좋아하고 온순해요. 덩치가 커서 사료비·병원비가 많이 들고 넓은 공간이 필요해요.',
    mealCost: 2400,
    salonCost: 90000,
    energyFactor: 1.35,
    groomFactor: 1.15,
  ),
  Breed(
    id: 'mix',
    name: '믹스견 (보호소)',
    color: Color(0xFF3A2E28),
    size: '다양',
    weight: '개체마다 다름',
    shedding: 2,
    grooming: 2,
    activity: 2,
    note: '보호소에서 새 가족을 기다리는 아이예요. 성격과 건강 상태를 보호소와 충분히 상담하고 입양해요.',
    mealCost: 1000,
    salonCost: 50000,
    shelter: true,
  ),
];

Breed breedById(String id) =>
    breeds.firstWhere((b) => b.id == id, orElse: () => breeds[6]);
