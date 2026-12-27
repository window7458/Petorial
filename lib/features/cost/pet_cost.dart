import 'dart:math';

/// 양육비 계산. 웹 체험판(tools/asset3d/cost.js)과 같은 값을 써요.
///
/// 진료비는 2025년 정부 조사 전국 평균, 간식·일용품은 KB 보고서,
/// 사료 1kg 값과 미용비는 가정값이에요 (화면에도 가정이라고 적어요).
class PetCost {
  PetCost._();

  static const vetSource = (
    title: '농림축산식품부 동물병원 진료비 현황조사 (2025년 전국 평균)',
    url: 'https://www.mafra.go.kr/bbs/home/792/576236/artclView.do'
  );
  static const kbSource = (
    title: 'KB금융 2025 한국 반려동물 보고서',
    url: 'https://kbthink.com/investment/deepdive/research/250629-5.html'
  );
  static const govSource = (
    title: '2025년 반려동물 양육현황조사 (경향신문)',
    url: 'https://www.khan.co.kr/article/202602121457001'
  );

  /// 전국 평균 진료비 [5kg, 10kg, 20kg]
  static const vetFees = <String, (String, List<int>)>{
    'first': ('초진 진찰료', [9873, 10332, 11227]),
    'again': ('재진 진찰료', [7931, 8318, 9010]),
    'stay': ('입원비 (1일)', [51468, 64374, 84589]),
    'dhppl': ('종합백신', [26337]),
    'rabies': ('광견병 백신', [24803]),
    'kennel': ('켄넬코프 백신', [22666]),
    'corona': ('코로나바이러스 백신', [22266]),
    'flu': ('인플루엔자 백신', [34931]),
    'cbc': ('전혈구 검사', [35973]),
    'chem': ('혈액화학 검사', [86502]),
    'xray': ('방사선 촬영', [41026, 46234, 55451]),
    'echo': ('초음파 촬영', [58822, 64817, 77903]),
    'heart': ('심장사상충 예방 (1회)', [16542]),
    'ticks': ('외부기생충 예방 (1회)', [18927]),
    'worms': ('광범위 구충 (1회)', [3960]),
  };

  static const _monthTreat = 41860, _monthGoods = 14490;
  static const govMonth = 135000;
  static const kibblePerKg = 12000, kcalPerKg = 3500.0;
  static const mealsPerDay = 2, trimDays = 45;

  static const _kg = <String, double>{
    'shiba': 9, 'jindo': 18, 'corgi': 12, 'golden': 30, 'maltese': 3, //
    'poodle': 3, 'shihtzu': 6, 'bichon': 6, 'pomeranian': 2.5,
    'chihuahua': 2.5, 'yorkie': 3, 'dachshund': 7, 'frenchie': 11,
    'beagle': 11, 'schnauzer': 7, 'spitz': 8, 'bordercollie': 18,
    'samoyed': 23, 'labrador': 30, 'mix': 10,
  };
  static const _trim = {
    'maltese', 'poodle', 'shihtzu', 'bichon', 'yorkie', 'schnauzer' //
  };

  static double kgOf(String id) => _kg[id] ?? 10;
  static int _size(double kg) => kg < 7.5 ? 0 : (kg < 15 ? 1 : 2);

  static int vet(String key, double kg) {
    final p = vetFees[key]!.$2;
    return p.length == 1 ? p.first : p[_size(kg)];
  }

  /// 하루 사료량(g) = 1.6 × 70 × 체중^0.75 (중성화한 성견의 일반적인 식) ÷ 사료 열량
  static double gramsPerDay(double kg) =>
      1.6 * 70 * pow(kg, 0.75) / kcalPerKg * 1000;

  static int mealGrams(String id) =>
      (gramsPerDay(kgOf(id)) / mealsPerDay).round();
  static int mealWon(String id) =>
      (gramsPerDay(kgOf(id)) / 1000 * kibblePerKg / mealsPerDay).round();

  static int _hundred(num n) => (n / 100).round() * 100;

  /// 한 달(30일) 예상 비용
  static List<(String, int)> monthly(String id) {
    final kg = kgOf(id);
    return [
      ('사료', _hundred(gramsPerDay(kg) / 1000 * kibblePerKg * 30)),
      ('간식', _hundred(_monthTreat)),
      ('일용품', _hundred(_monthGoods)),
      if (_trim.contains(id))
        ('미용', _hundred([40000, 60000, 90000][_size(kg)] * 30 / trimDays)),
      ('병원·예방', _hundred(vet('heart', kg) + vet('ticks', kg))),
    ];
  }

  static int monthlyTotal(String id) =>
      monthly(id).fold(0, (a, e) => a + e.$2);

  /// 첫해에 한 번씩 드는 병원비 예시 (횟수는 병원마다 달라요)
  static int firstYear(String id) => const [
        ('first', 1), ('dhppl', 5), ('corona', 2), //
        ('kennel', 2), ('flu', 2), ('rabies', 1),
      ].fold(0, (a, e) => a + vet(e.$1, kgOf(id)) * e.$2);

  static String won(num n) => '${n.round().toString().replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+(?!\d))'),
        (_) => ',',
      )}원';
}

/// 실제로 쓴 돈의 종류
enum CostKind {
  food('사료'),
  treat('간식'),
  goods('일용품'),
  groom('미용'),
  vet('병원·예방'),
  etc('기타');

  const CostKind(this.label);
  final String label;
}
