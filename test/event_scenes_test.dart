import 'package:flutter_test/flutter_test.dart';
import 'package:petorial/features/simulation/data/breed_profiles.dart';
import 'package:petorial/features/simulation/data/event_scenes.dart';
import 'package:petorial/features/simulation/data/shop_items.dart';
import 'package:petorial/features/simulation/data/sim_events.dart';

void main() {
  test('장면 표의 이벤트·해결 소품·자국·아픈 모습이 모두 실제로 있다', () {
    final ids = {for (final e in [...homeEvents, ...breedEvents]) e.id};
    for (final entry in eventScenes.entries) {
      expect(ids, contains(entry.key), reason: entry.key);
      final sc = entry.value;
      if (sc.fix != null) expect(shopItemById(sc.fix!), isNotNull, reason: sc.fix);
      if (sc.mess != null && sc.mess != 'pee') {
        expect(messNames, contains(sc.mess), reason: sc.mess);
      }
      if (sc.sick != null) expect(sickNames, contains(sc.sick), reason: sc.sick);
    }
  });
}
