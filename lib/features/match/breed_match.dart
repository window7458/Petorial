import '../../core/data/app_data.dart';
import '../../core/models/user_profile.dart';
import '../simulation/data/breeds.dart';

/// 견종 특성 (AKC 견종 정보, assets/data/breeds.json). 값은 0.2~1.0
class BreedTraitsInfo {
  BreedTraitsInfo._(Map<String, dynamic> j)
      : id = j['id'] as String,
        energy = (j['e'] as num?)?.toDouble(),
        shed = (j['s'] as num?)?.toDouble(),
        groom = (j['g'] as num?)?.toDouble(),
        train = (j['t'] as num?)?.toDouble(),
        demeanor = (j['d'] as num?)?.toDouble(),
        rank = (j['rank'] as num?)?.toInt() ?? 999,
        life = _pair(j['life']),
        weight = _pair(j['w']);

  final String id;
  final double? energy, shed, groom, train, demeanor;
  final int rank;
  final (double, double)? life, weight;

  static (double, double)? _pair(Object? v) => v is List && v.length == 2
      ? ((v[0] as num).toDouble(), (v[1] as num).toDouble())
      : null;

  Breed get breed => breedById(id);

  List<(String, String)> get facts => [
        if (weight != null) ('몸무게', '${_n(weight!.$1)}~${_n(weight!.$2)}kg'),
        if (life != null) ('수명', '${_n(life!.$1)}~${_n(life!.$2)}년'),
        if (energy != null) ('활동량', energyText[energy]!),
        if (shed != null) ('털 빠짐', shedText[shed]!),
        if (groom != null) ('털 관리', groomText[groom]!),
        if (train != null) ('훈련', trainText[train]!),
      ];

  static String _n(double v) =>
      v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(1);

  /// 3D로 만날 수 있는 견종만 (믹스견은 수치가 없어 빠져요)
  static Future<List<BreedTraitsInfo>> loadAll() async {
    final all = (await AppData.map('breeds.json'))['breeds'] as List;
    return [
      for (final b in all.cast<Map<String, dynamic>>())
        if (b['id'] != null && b['id'] != 'mix') BreedTraitsInfo._(b)
    ];
  }
}

const breedSource =
    (title: 'akcdata (AKC 견종 정보)', url: 'https://github.com/tmfilho/akcdata');

final energyText = {
  0.2: '거의 누워 지내는 편', 0.4: '차분한 편', 0.6: '보통', 0.8: '많은 편', 1.0: '아주 많은 편' //
};
final shedText = {
  0.2: '적게 빠짐', 0.4: '가끔 빠짐', 0.6: '털갈이 철에 빠짐', 0.8: '자주 빠짐', 1.0: '아주 많이 빠짐' //
};
final groomText = {
  0.2: '가끔 목욕·빗질', 0.4: '주 1회 빗질', 0.6: '주 2~3회 빗질', 0.8: '매일 빗질', 1.0: '전문 미용 필요' //
};
final trainText = {
  0.2: '고집이 있는 편', 0.4: '독립적인 편', 0.6: '무난한 편', 0.8: '배우기 쉬운 편', 1.0: '잘 따르는 편' //
};
final _walkText = {
  0.4: '30분 이하', 0.6: '30분~1시간', 0.8: '1~2시간', 1.0: '2시간 넘게' //
};

class MatchQuestion {
  const MatchQuestion(this.id, this.text, this.options);
  final String id;
  final String text;
  final List<(String, String)> options;
}

/// 프로필(집·외출 시간·경험)에 없는 것만 물어봐요.
const matchQuestions = [
  MatchQuestion('walk', '하루에 산책할 수 있는 시간은요?', [
    ('0.4', '30분 이하'),
    ('0.6', '30분~1시간'),
    ('0.8', '1~2시간'),
    ('1.0', '2시간 넘게'),
  ]),
  MatchQuestion('shed', '털 빠짐은 어느 정도 괜찮아요?', [
    ('any', '많이 빠져도 괜찮아요'),
    ('some', '털갈이 정도는 괜찮아요'),
    ('none', '거의 안 빠지면 좋겠어요'),
  ]),
  MatchQuestion('groom', '털 관리에 얼마나 시간을 쓸 수 있어요?', [
    ('high', '매일 빗질하고 미용실도 다닐 수 있어요'),
    ('mid', '일주일에 몇 번 빗질할 수 있어요'),
    ('low', '손이 적게 가면 좋겠어요'),
  ]),
  MatchQuestion('noise', '짖는 소리에 얼마나 민감한 환경이에요?', [
    ('high', '이웃이 가까워 조용해야 해요'),
    ('mid', '보통이에요'),
    ('low', '크게 신경 쓰지 않아도 돼요'),
  ]),
  MatchQuestion('family', '함께 사는 가족 중에 해당하는 게 있어요?', [
    ('none', '해당 없어요'),
    ('kid', '아이가 있어요'),
    ('pet', '다른 동물이 있어요'),
    ('both', '아이와 다른 동물이 있어요'),
  ]),
];

class BreedMatch {
  const BreedMatch(this.info, this.score, this.good, this.care);
  final BreedTraitsInfo info;
  final int score;

  /// 잘 맞는 점 / 따져 볼 점 (중요한 것부터)
  final List<String> good, care;

  String get label => score >= 85
      ? '잘 맞아요'
      : score >= 65
          ? '대체로 맞아요'
          : '따져볼 점이 있어요';

  /// 100점에서 안 맞는 만큼 빼요. 비교 기준은 펫토리얼이 정한 참고용이에요.
  static BreedMatch of(
      BreedTraitsInfo b, Map<String, String> a, UserProfile p) {
    var n = 100.0;
    final good = <String>[];
    final care = <(double, String)>[];
    void cut(double v, String t) {
      if (v <= 0) return;
      n -= v;
      care.add((v, t));
    }

    final walk = double.parse(a['walk'] ?? '0.6');
    final e = b.energy;
    if (e != null) {
      final gap = e - walk;
      if (gap > 0.01) {
        cut(gap * 90,
            '활동량이 ${energyText[e]}이라, 산책 ${_walkText[walk]}으로는 부족할 수 있어요');
      } else if (gap < -0.35) {
        cut((-gap - 0.35) * 25, '활동량이 ${energyText[e]}이라 긴 산책은 힘들어할 수 있어요');
      } else {
        good.add('활동량이 ${energyText[e]}이라 산책 시간과 맞아요');
      }
    }

    final shed = a['shed'] ?? 'any';
    if (b.shed != null && shed != 'any') {
      final over = b.shed! - (shed == 'none' ? 0.2 : 0.6);
      if (over > 0.01) {
        cut(over * (shed == 'none' ? 70 : 60),
            '털 빠짐이 원하는 것보다 많을 수 있어요: ${shedText[b.shed]}');
      } else {
        good.add('털 빠짐: ${shedText[b.shed]}');
      }
    }

    final groom = a['groom'] ?? 'mid';
    if (b.groom != null) {
      final over = b.groom! - const {'low': 0.4, 'mid': 0.6, 'high': 1.0}[groom]!;
      if (over > 0.01) {
        cut(over * (groom == 'low' ? 60 : 45),
            '털 관리가 필요해요: ${groomText[b.groom]}');
      } else {
        good.add('털 관리: ${groomText[b.groom]}');
      }
    }

    final kg = b.weight?.$2;
    if (kg != null && p.housing != HousingType.house) {
      final big = p.housing == HousingType.villa
          ? (kg > 20 ? 22.0 : (kg > 10 ? 10.0 : 0.0))
          : (kg > 25 ? 10.0 : 0.0);
      if (big > 0) {
        cut(big, '몸무게가 최대 ${kg.round()}kg 정도라 지금 집에는 클 수 있어요');
      } else {
        good.add('몸무게 최대 ${kg.round()}kg 정도예요');
      }
    }

    if (p.experience == PetExperience.none && b.train != null) {
      if (b.train! < 0.6) {
        cut((0.6 - b.train!) * 50,
            '훈련할 때 ${trainText[b.train]}이라 처음이면 어려울 수 있어요');
      } else {
        good.add('훈련: ${trainText[b.train]}');
      }
    }
    if ((a['family'] ?? 'none') != 'none' &&
        b.demeanor != null &&
        b.demeanor! <= 0.4) {
      cut(8, '낯선 상대를 조심하는 성향이라 가족·동물과 천천히 친해져야 해요');
    }
    care.sort((x, y) => y.$1.compareTo(x.$1));
    return BreedMatch(
        b, n.round().clamp(0, 100), good, [for (final c in care) c.$2]);
  }

  static List<BreedMatch> rank(
      List<BreedTraitsInfo> all, Map<String, String> a, UserProfile p) {
    final out = [for (final b in all) of(b, a, p)];
    out.sort((x, y) {
      final c = y.score.compareTo(x.score);
      return c != 0 ? c : x.info.rank.compareTo(y.info.rank);
    });
    return out;
  }
}
