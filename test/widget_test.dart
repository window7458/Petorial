import 'package:flutter_test/flutter_test.dart';
import 'package:petorial/features/simulation/models/readiness.dart';
import 'package:petorial/features/simulation/models/sim_state.dart';
import 'package:petorial/features/simulation/models/stat.dart';
import 'package:petorial/features/simulation/util/josa.dart';

void main() {
  test('조사 붙이기', () {
    expect(josa('콩이', '이', '가'), '콩이가');
    expect(josa('보리밥', '은', '는'), '보리밥은');
    expect(josa('Max', '과', '와'), 'Max와');
    expect(josa('토이 푸들', '으로', '로'), '토이 푸들로');
    expect(josa('시바견', '으로', '로'), '시바견으로');
  });

  test('새 시뮬레이션은 초기 비용이 있고 저장/불러오기가 같다', () {
    final s = SimState.fresh(DateTime(2026, 12, 19, 10));
    expect(s.spent, greaterThan(0));
    expect(s.wallet, s.budget - s.spent);
    final back = SimState.fromJson(s.toJson());
    expect(back.dogName, s.dogName);
    expect(back.spent, s.spent);
    expect(back.stats[Stat.fullness], s.stats[Stat.fullness]);
    s.owned.add('house');
    s.placed.add('house');
    s.wallpaper = 'mint';
    final back2 = SimState.fromJson(s.toJson());
    expect(back2.placed, ['house']);
    expect(back2.wallpaper, 'mint');
  });

  test('입양 준비도는 0~100', () {
    final s = SimState.fresh(DateTime(2026, 12, 19, 10));
    final r = Readiness.of(s);
    expect(r.total, inInclusiveRange(0, 100));
    expect(r.parts.fold<int>(0, (a, p) => a + p.weight), 100);
  });
}
