import 'dart:math';

part 'care_lexicon.dart';

/// 돌봄 자료 한 건 (assets/data/chunks.json)
class CareDoc {
  CareDoc(this.json);
  final Map<String, dynamic> json;

  String get id => json['id'] as String;
  String get type => json['type'] as String;
  String get title => json['title'] as String;
  String get text => json['text'] as String;

  /// emergency · today · soon · watch · null
  String? get urgency => json['urgency'] as String?;
  List<String> list(String key) =>
      ((json[key] as List?) ?? const []).map((e) => '$e').toList();
  Map<String, dynamic>? map(String key) => json[key] as Map<String, dynamic>?;
  List<({String title, String url})> get sources => [
        for (final s in (json['sources'] as List? ?? const []))
          (title: '${s['title']}', url: '${s['url'] ?? ''}'),
      ];
}

/// 답이 급한 정도. 병원 찾기 창을 바로 띄울지 정해요.
enum CarePop { emergency, today }

class CareResult {
  const CareResult({
    this.top,
    this.related = const [],
    this.ranked = const [],
    this.emergency = false,
    this.askFood = false,
    this.infoOnly = false,
    this.note,
    this.plant,
  });

  final CareDoc? top;
  final List<CareDoc> related;
  final List<String> ranked;
  final bool emergency;
  final bool askFood;
  final bool infoOnly;

  /// unknown_food(목록에 없는 음식) · unknown_eaten(무엇인지 모르는 걸 먹음)
  final String? note;
  final String? plant;

  CarePop? get pop => emergency
      ? CarePop.emergency
      : top?.urgency == 'today' &&
              !infoOnly &&
              !askFood &&
              note != 'unknown_eaten'
          ? CarePop.today
          : null;
}

class _Doc {
  _Doc(this.doc, this.tf, this.len, this.head, this.kws);
  final CareDoc doc;
  final Map<String, double> tf;
  final double len;
  final Set<String> head;
  final List<List<String>> kws;
}

String _normalize(String s) =>
    s.toLowerCase().replaceAll(RegExp(r'[^0-9a-z가-힣]+'), ' ').trim();

List<String> _grams(String s) {
  final out = <String>[];
  for (final w in _normalize(s).replaceAll(_stop, ' ').split(RegExp(r'\s+'))) {
    if (w.length < 2) continue;
    for (final n in const [2, 3]) {
      for (var i = 0; i + n <= w.length; i++) {
        out.add(w.substring(i, i + n));
      }
    }
  }
  return out;
}

/// 모아 둔 자료 안에서만 답을 찾는 검색 (인터넷·유료 AI 안 씀).
/// demo/chat/search.js 와 같은 규칙이라, 규칙을 고치면 두 곳을 같이 고쳐요.
class CareSearch {
  CareSearch(List<CareDoc> docs) : byId = {for (final d in docs) d.id: d} {
    for (final c in docs) {
      final tf = <String, double>{};
      var len = 0.0;
      void add(String text, double w) {
        for (final g in _grams(text)) {
          tf[g] = (tf[g] ?? 0) + w;
          len += w;
        }
      }

      final title = c.title.replaceFirst('먹으면 위험한 음식:', '');
      final kws =
          c.list('keywords').where((k) => !_genericKw.hasMatch(k)).toList();
      add(title, 4);
      add(kws.join(' '), 3);
      add(
        c.text
            .replaceFirst(RegExp(r'^# .*$', multiLine: true), '')
            .replaceFirst(RegExp(r'응급도:.*$', multiLine: true), ''),
        1,
      );
      for (final g in tf.keys) {
        _df[g] = (_df[g] ?? 0) + 1;
      }
      _docs.add(_Doc(
        c,
        tf,
        len,
        _grams('$title ${kws.join(' ')}').toSet(),
        [for (final k in kws) _grams(k)].where((g) => g.isNotEmpty).toList(),
      ));
    }
    _avg = _docs.fold(0.0, (a, d) => a + d.len) / max(1, _docs.length);
  }

  final Map<String, CareDoc> byId;
  final _docs = <_Doc>[];
  final _df = <String, int>{};
  late final double _avg;

  double _idf(String g) =>
      log(1 + (_docs.length - (_df[g] ?? 0) + 0.5) / ((_df[g] ?? 0) + 0.5));

  /// "함께 확인해 보세요"에서 자료를 바로 열 때
  CareResult open(String id) {
    final d = byId[id];
    return CareResult(top: d, emergency: d?.urgency == 'emergency');
  }

  CareResult search(String question) {
    final q = _normalize(question);
    final qg = _grams(q).toSet();
    final boost = <String, double>{};
    void add(String id, double v) => boost[id] = (boost[id] ?? 0) + v;

    for (final (re, map) in _concepts) {
      if (re.hasMatch(q)) map.forEach(add);
    }

    final ate = _ate.hasMatch(q) && !RegExp(r'(안|못)\s?먹').hasMatch(q);
    final askFood = !ate && _askFood.hasMatch(q);
    final foods = [
      for (final (id, re) in _foods)
        if (re.hasMatch(q)) id
    ];
    String? plant;
    for (final (name, re) in _plants) {
      if (plant == null && re.hasMatch(q)) plant = name;
    }
    final harmful = _harmful.hasMatch(q);
    final thing = _swallow.hasMatch(q);
    for (final id in foods) {
      add(id, ate || askFood ? 24 : 14);
    }
    if (plant != null) {
      add('kb_toxic_plants', 30);
    } else if (RegExp(r'식물|화분|화초|알로에|백합|아이비|국화|시클라멘|드라세나|디펜바키아')
        .hasMatch(q)) {
      add('kb_toxic_plants', 16);
    }
    if (harmful && (ate || askFood || RegExp(r'핥|마셨').hasMatch(q))) {
      add('sym_poison', 30);
    }
    if (ate && thing) add('sym_foreign_body', 26);
    if (ate &&
        !RegExp(r'(밥|사료|간식|풀|잔디|똥|변)(을|를|은|도)?\s?(먹|주워)').hasMatch(q)) {
      add('sym_poison', foods.isNotEmpty || thing ? 8 : 13);
    }

    final scored = [
      for (final (i, d) in _docs.indexed)
        () {
          var bm = 0.0;
          var headHit = 0;
          for (final g in qg) {
            final f = d.tf[g];
            if (f != null) {
              bm += _idf(g) *
                  (f * 2.2) /
                  (f + 1.2 * (0.25 + 0.75 * d.len / _avg));
            }
            if (d.head.contains(g)) headHit++;
          }
          var kw = 0.0;
          for (final k in d.kws) {
            final r = k.where(qg.contains).length / k.length;
            if (r >= 0.6) kw = max(kw, r * min(k.length, 8));
          }
          final b = boost[d.doc.id] ?? 0;
          return (
            i: i,
            doc: d.doc,
            score: b + kw * 1.5 + bm * 0.35,
            sure: b > 0 ||
                kw >= 2.4 ||
                (qg.isNotEmpty && headHit >= 3 && headHit / qg.length >= 0.5),
          );
        }()
    ]..sort((a, b) {
        final c = b.score.compareTo(a.score);
        return c != 0 ? c : a.i.compareTo(b.i);
      });

    var results = scored.where((r) => r.sure && r.score > 4).toList();
    final emergencyWord = _emergency.any((re) => re.hasMatch(q));
    String? note;

    // 목록에 없는 먹거리를 "먹어도 돼요?" 하고 물으면 모른다고 말해요.
    if (askFood &&
        foods.isEmpty &&
        plant == null &&
        !harmful &&
        !(results.isNotEmpty &&
            RegExp(r'^(care_|beh_|kb_)').hasMatch(results.first.doc.id) &&
            results.first.score > 14)) {
      results = [];
      note = 'unknown_food';
    }
    final firstAid = byId['kb_first_aid_general'];
    final CareDoc? top = results.isNotEmpty
        ? results.first.doc
        : (emergencyWord ? firstAid : null);

    final plantEaten =
        plant != null && (ate || RegExp(r'씹|뜯|핥').hasMatch(q));
    final infoOnly = askFood ||
        (_info.hasMatch(q) && !ate && !emergencyWord && !_distress.hasMatch(q));
    final unknownEaten = top?.id == 'sym_poison' &&
        ate &&
        foods.isEmpty &&
        !harmful &&
        !thing &&
        plant == null &&
        !_suspect.hasMatch(q) &&
        !RegExp(r'초콜|자일').hasMatch(q);
    if (unknownEaten) note = 'unknown_eaten';
    final emergency = emergencyWord ||
        plantEaten ||
        (top?.urgency == 'emergency' && !infoOnly && !unknownEaten);

    var related = results.length < 2
        ? <CareDoc>[]
        : [
            for (final r in results
                .skip(1)
                .where((r) => r.score >= results.first.score * 0.25)
                .take(2))
              r.doc
          ];
    final poison = byId['sym_poison'];
    if (top?.type == 'toxic_food' &&
        poison != null &&
        !related.contains(poison)) {
      related = [poison, ...related].take(2).toList();
    }
    if (top != null &&
        related.isEmpty &&
        emergency &&
        firstAid != null &&
        firstAid != top) {
      related = [firstAid];
    }

    return CareResult(
      top: top,
      related: related,
      ranked: [
        if (results.isEmpty && top != null) top.id,
        for (final r in results) r.doc.id
      ],
      emergency: emergency,
      askFood: askFood,
      infoOnly: infoOnly,
      note: note,
      plant: plant,
    );
  }
}
