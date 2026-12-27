import 'package:flutter_test/flutter_test.dart';
import 'package:petorial/features/simulation/data/breed_profiles.dart';
import 'package:petorial/features/simulation/data/breeds.dart';
import 'package:petorial/features/simulation/data/sim_events.dart';
import 'package:petorial/features/simulation/models/sim_state.dart';

void main() {
  test('모든 견종에 능력치(1~5)가 있다', () {
    for (final b in breeds) {
      final p = breedProfiles[b.id];
      expect(p, isNotNull, reason: b.id);
      for (final v in p!.traits.values) {
        expect(v, inInclusiveRange(1, 5), reason: b.id);
      }
    }
  });

  test('이어지는 이벤트 id 가 모두 있다', () {
    final ids = {
      for (final e in [...homeEvents, ...walkEvents, ...breedEvents]) e.id,
    };
    expect(ids.length, homeEvents.length + walkEvents.length + breedEvents.length,
        reason: '이벤트 id 중복');
    for (final e in breedEvents) {
      for (final c in e.choices) {
        if (c.followUp != null) expect(ids, contains(c.followUp), reason: e.id);
      }
      if (e.breeds != null) {
        for (final b in e.breeds!) {
          expect(breeds.any((x) => x.id == b), isTrue, reason: '${e.id}: $b');
        }
      }
    }
  });

  test('응급은 바로 병원만 정답이다', () {
    for (final e in breedEvents.where((e) => e.kind == EventKind.emergency)) {
      final ok = e.choices.where((c) => c.correct).toList();
      expect(ok.length, 1, reason: e.id);
      expect(ok.first.label, contains('병원'), reason: e.id);
    }
  });

  test('새 상태 값도 저장/불러오기가 같다', () {
    final s = SimState.fresh(DateTime(2026, 7, 1, 9))
      ..trust = 12
      ..obesity = 33
      ..mixTraits = [1, 2, 3, 4, 5, 1, 2]
      ..learned = {'a': 2}
      ..followUps = {'x_worse': DateTime(2026, 7, 1, 12)};
    final r = SimState.fromJson(s.toJson());
    expect(r.trust, 12);
    expect(r.obesity, 33);
    expect(r.mixTraits, [1, 2, 3, 4, 5, 1, 2]);
    expect(r.learned['a'], 2);
    expect(r.followUps['x_worse'], DateTime(2026, 7, 1, 12));
  });
}
