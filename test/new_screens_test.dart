import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:petorial/app/app.dart';
import 'package:petorial/core/data/app_data.dart';
import 'package:petorial/core/data/local_store.dart';
import 'package:petorial/core/models/dog.dart';
import 'package:petorial/core/models/user_profile.dart';
import 'package:petorial/core/services/device_notifier.dart';
import 'package:petorial/features/cost/pet_cost.dart';
import 'package:petorial/features/match/breed_match.dart';
import 'package:petorial/features/simulation/controller/sim_controller.dart';
import 'package:petorial/features/simulation/data/breeds.dart';
import 'package:petorial/features/simulation/data/sim_storage.dart';
import 'package:petorial/features/simulation/models/room_photo.dart';

Future<void> _open(WidgetTester tester, String path, MemoryStore store) async {
  AppData.clear();
  tester.view.physicalSize = const Size(1080, 2160); // 360×720 폰
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(PetorialApp(
    store: store,
    device: NoopDeviceNotifier(),
    initialLocation: path,
    notificationTicker: false,
  ));
  for (var i = 0; i < 30; i++) {
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 120));
  }
}

MemoryStore _store({String mode = 'preAdoption'}) => MemoryStore({
      'core.onboardingDone': 'true',
      'core.mode': mode,
      'core.profile': '{"nickname":"테스트"}',
    });

void main() {
  setUpAll(() => initializeDateFormatting('ko'));

  for (final p in [
    '/pre/home', '/pre/report', '/pre/prep', '/pre/prep/checklist', //
    '/pre/prep/cost', '/pre/prep/health', '/pre/prep/food',
    '/pre/prep/shelter', '/match', '/chat', '/hospital', '/cost',
  ]) {
    testWidgets('$p 화면이 넘침이나 오류 없이 열려요', (tester) async {
      await _open(tester, p, _store());
      expect(tester.takeException(), isNull);
      expect(find.textContaining('불러오지 못했어요'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('급한 증상을 물으면 병원 찾기 창이 바로 떠요', (tester) async {
    await _open(tester, '/chat?q=${Uri.encodeComponent('초콜릿을 먹었어요')}', _store());
    expect(find.text('지금 바로 동물병원에 가세요'), findsWidgets);
    expect(find.text('내 위치로 찾기'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('쓴 돈을 적으면 이번 달에 더해져요', (tester) async {
    final store = _store(mode: 'postAdoption');
    await _open(tester, '/cost', store);
    await tester.tap(find.byKey(const ValueKey('cost-add')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('cost-won')), '32000');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('cost-save')));
    await tester.pumpAndSettle();
    expect(find.text('32,000원'), findsWidgets);
    expect(store.getJsonList('cost.log').single['won'], 32000);
  });

  test('우리 집 사진: 모서리는 뒤집히지 않고, 강아지를 다시 시작해도 남아요', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const r = RoomPhoto(src: 'data:image/jpeg;base64,AA==');
    expect(r.nearest(const Offset(.23, .21), 1), 0);
    final m = r.moved(0, const Offset(.95, .95));
    expect(m.wall.left, lessThan(m.wall.right));
    expect(m.wall.top, lessThan(m.wall.bottom));
    expect(m.wall.contains(m.eye), isTrue);

    final store = MemoryStore();
    final c = SimController(storage: SimStorage(store));
    await c.setRoom(m);
    await c.adopt(breedId: 'corgi', name: '빵이');
    c.dispose();
    final again = SimController(storage: SimStorage(store));
    expect(again.room!.wall, m.wall);
    await again.setRoom(null);
    expect(store.getString(SimStorage.roomKey), isNull);
    again.dispose();
  });

  test('3D 견종 20종은 모두 강아지 프로필 견종과 이어져요', () {
    expect(breeds, hasLength(20));
    for (final b in breeds) {
      expect(breedIdOf(b.name), b.id, reason: b.name);
      expect(PetCost.monthlyTotal(b.id), greaterThan(0));
    }
  });

  test('견종 추천: 산책 30분이면 활동량 많은 견종이 앞에 안 와요', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final all = await BreedTraitsInfo.loadAll();
    expect(all, hasLength(19));
    final top = BreedMatch.rank(
        all,
        {'walk': '0.4', 'shed': 'any', 'groom': 'mid', 'noise': 'mid', 'family': 'none'},
        const UserProfile(nickname: 'a'));
    expect(top.take(3).every((m) => m.info.energy! < 0.8), isTrue);
  });

  test('고른 견종은 초기화해도 그대로이고, 지우면 처음 상태로 돌아가요', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final store = MemoryStore();
    final c = SimController(storage: SimStorage(store));
    await c.adopt(breedId: 'corgi', name: '빵이');
    expect(c.living, isTrue);
    await c.reset();
    expect((c.s.breedId, c.s.dogName, c.s.breedChosen), ('corgi', '빵이', true));
    c.pause();
    expect(c.living, isFalse);
    await c.clear();
    expect(c.s.breedChosen, isFalse);
    c.dispose();
  });
}
