import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:petorial/core/data/local_store.dart';
import 'package:petorial/core/widgets/petorial_bottom_navigation.dart';
import 'package:petorial/features/common/privacy_screen.dart';
import 'package:petorial/features/simulation/controller/sim_controller.dart';
import 'package:petorial/features/simulation/data/sim_storage.dart';
import 'package:petorial/features/simulation/data/walk_quests.dart';
import 'package:petorial/features/simulation/models/sim_state.dart';
import 'package:petorial/features/simulation/models/stat.dart';
import 'package:petorial/features/simulation/screens/simulation_home_screen.dart';
import 'package:petorial/features/simulation/widgets/feedback_layer.dart';

SimController _controller() {
  final c = SimController(storage: SimStorage(MemoryStore({})));
  c.s.stats[Stat.energy] = 90;
  return c;
}

Future<void> _event(SimController c, String json) async {
  c.stage.handleMessage(json);
  await Future<void>.delayed(Duration.zero);
}

Future<void> _show(WidgetTester t, SimController c, double width) async {
  t.view.physicalSize = Size(width * 3, 640 * 3);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  c.loaded = true;
  await t.pumpWidget(MaterialApp(home: SimulationHomeScreen(controller: c)));
  await t.pump(const Duration(milliseconds: 600));
}

void main() {
  setUpAll(() => initializeDateFormatting('ko'));

  test('산책 단계: 경험치가 쌓이면 오르고, 저장해도 남아요', () {
    expect(WalkLevel.of(0).level, 1);
    expect(WalkLevel.of(99).level, 1);
    expect(WalkLevel.of(100).level, 2);
    expect(WalkLevel.of(249).level, 2);
    expect(WalkLevel.of(250).level, 3);
    final s = SimState.fresh(DateTime(2026, 12, 28))..walkXp = 120;
    expect(SimState.fromJson(s.toJson()).walkXp, 120);
  });

  test('뼈다귀 5개와 줄 당김 2번을 하면 퀘스트가 끝나고 경험치를 받아요', () async {
    final c = _controller()..startWalk();
    addTearDown(c.dispose);
    for (var i = 0; i < 6; i++) {
      await _event(c, '{"type":"boneGot","x":0.5,"y":0.5}');
    }
    expect(c.walk!.quests[WalkQuest.bones], 5);
    await _event(c, '{"type":"pullResult","ok":true}');
    await _event(c, '{"type":"pullResult","ok":false}');
    expect(c.walk!.isDone(WalkQuest.leash), isFalse);
    await _event(c, '{"type":"pullResult","ok":true}');
    expect(c.walk!.questsDone, 2);
    c.walk!.progress = 1;
    c.finishWalk();
    // 뼈다귀 20 + 줄 20 + 끝까지 걷기 15
    expect(c.lastWalk!.xp, 55);
    expect(c.s.walkXp, 55);
  });

  test('잘못 눌러 바로 돌아온 산책은 결과 창 없이 취소돼요', () {
    final c = _controller()..startWalk();
    addTearDown(c.dispose);
    final before = c.s.stats[Stat.happiness];
    c.finishWalk();
    expect(c.mode, SimMode.home);
    expect(c.lastWalk, isNull);
    expect(c.s.stats[Stat.happiness], before);
  });

  test('간식: 다시 누르거나, 다른 버튼을 누르거나, 뒤로 가면 취소돼요', () {
    final c = _controller();
    addTearDown(c.dispose);
    c.giveTreat();
    expect(c.treatAiming, isTrue);
    c.giveTreat();
    expect(c.treatAiming, isFalse);
    c.giveTreat();
    c.feed();
    expect(c.treatAiming, isFalse);
    c.giveTreat();
    expect(c.goBack(), isTrue);
    expect(c.treatAiming, isFalse);
    expect(c.goBack(), isFalse);
    expect(c.s.treatsToday, 0);
  });

  test('패드 훈련: 신호 → 패드로 → 볼일 → 칭찬 → 갈기, 훈련도가 저장돼요', () async {
    final c = _controller();
    addTearDown(c.dispose);
    c.s.stats[Stat.bladder] = 60;
    c.startPadTraining();
    expect(c.padTraining!.dry, isFalse);
    expect(c.padTraining!.guided, isTrue);
    c.padPraise(); // 아직 칭찬할 때가 아니면 아무 일도 없어요
    expect(c.s.padSkill, 0);
    c.padLead();
    await _event(c, '{"type":"padArrived"}');
    expect(c.padTraining!.phase, PadPhase.going);
    c.padTraining!.phase = PadPhase.praise;
    c.padPraise();
    expect(c.s.padSkill, 12);
    c.padChange();
    expect(c.padTraining, isNull);
    expect(SimState.fromJson(c.s.toJson()).padSkill, 12);
  });

  test('패드 훈련: 안 마려우면 연습만 하고, 다른 버튼을 누르면 그만둬요', () async {
    final c = _controller();
    addTearDown(c.dispose);
    c.s.stats[Stat.bladder] = 5;
    c.startPadTraining();
    expect(c.padTraining!.dry, isTrue);
    c.feed();
    expect(c.padTraining, isNull);
    c.s.stats[Stat.bladder] = 5;
    c.startPadTraining();
    expect(c.goBack(), isTrue);
    expect(c.padTraining, isNull);
    expect(c.s.accidents, 0);
  });

  test('첫 산책에서는 볼일을 꼭 배우고, 그다음부터는 시간 제한이 있어요', () {
    final c = _controller();
    addTearDown(c.dispose);
    c.startWalk();
    expect(c.walk!.guided, isTrue);
    expect(c.walk!.pottyAt, lessThan(0.2));
    c.finishWalk();
    c.s.outdoorPotty = 1;
    c.startWalk();
    expect(c.walk!.guided, isFalse);
  });

  testWidgets('안내 말은 겹치지 않고 한 번에 하나만, 수치는 한 줄로 모여요', (t) async {
    final s = StreamController<SimFeedback>();
    await t.pumpWidget(MaterialApp(home: FeedbackLayer(stream: s.stream)));
    s
      ..add(const SimFeedback('첫 번째', big: true))
      ..add(const SimFeedback('두 번째', big: true))
      ..add(const SimFeedback('기분 +4'))
      ..add(const SimFeedback('포만감 +8'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('첫 번째'), findsNothing);
    expect(find.text('두 번째'), findsOneWidget);
    expect(find.text('기분 +4   포만감 +8'), findsOneWidget);
    expect(t.getRect(find.text('두 번째')).bottom,
        lessThan(t.getRect(find.textContaining('기분')).top));
    await t.pump(const Duration(seconds: 5));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('두 번째'), findsNothing);
    await s.close();
  });

  test('날씨를 받으면 저장되고, 비 오는 날 산책은 더 지저분해져요', () async {
    final c = _controller();
    addTearDown(c.dispose);
    expect(c.weather, isNull);
    await _event(c, '{"type":"weather","kind":"rain","temp":7}');
    expect((c.weather, c.temp), ('rain', 7));
    c.s.stats[Stat.cleanliness] = 90;
    c.startWalk();
    c.walk!.progress = 1;
    c.finishWalk();
    expect(c.lastWalk!.gains[Stat.cleanliness], closeTo(-16, .01));
  });

  test('자리를 비운 밤에는 스스로 자고, 아침 6시가 지나면 일어나요', () {
    final c = _controller();
    addTearDown(c.dispose);
    c.s
      ..simNow = DateTime(2026, 12, 28, 23)
      ..stats[Stat.energy] = 70
      ..stats[Stat.bladder] = 5;
    c.passTimeForTest(1);
    expect(c.s.sleeping, isTrue);
    c.passTimeForTest(5);
    expect(c.s.sleeping, isTrue);
    c.passTimeForTest(2);
    expect(c.s.sleeping, isFalse);
  });

  test('낮에 기운이 있으면 스스로 자지 않아요', () {
    final c = _controller();
    addTearDown(c.dispose);
    c.s.simNow = DateTime(2026, 12, 28, 13);
    c.passTimeForTest(1);
    expect(c.s.sleeping, isFalse);
  });

  test('봉투를 버리러 가는 동안에는 돌발 상황·마주침이 끼어들지 않아요', () async {
    final c = _controller();
    addTearDown(c.dispose);
    c.startWalk();
    final w = c.walk!..potty = PottyPhase.carry;
    expect(w.seekingBin, isTrue);
    await _event(c, '{"type":"binMissed"}');
    expect(w.seekingBin, isFalse);
  });

  testWidgets('개인정보 안내에 날씨 서비스로 보내는 위치가 적혀 있어요', (t) async {
    await t.pumpWidget(const MaterialApp(home: PrivacyScreen()));
    expect(find.textContaining('Open-Meteo'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  for (final w in [320.0, 360.0, 430.0]) {
    testWidgets('집·간식·산책·결과 화면이 $w 폭에서 넘치지 않아요', (t) async {
      final c = _controller();
      await _show(t, c, w);
      for (final s in Stat.values) {
        expect(find.text(s.label), findsOneWidget);
      }
      await t.tap(find.text('간식'));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('취소'), findsNWidgets(2));
      await t.tap(find.text('취소').first);
      await t.pump(const Duration(milliseconds: 300));
      expect(c.treatAiming, isFalse);
      // 아래 버튼 줄은 옆으로 밀려요
      await t.drag(find.text('놀기'), const Offset(-300, 0));
      await t.pump(const Duration(milliseconds: 600));
      expect(t.getCenter(find.text('꾸미기')).dx, lessThan(w));
      // 배변 안내 카드가 단계마다 넘치지 않아요
      c.startPadTraining();
      for (final p in PadPhase.values) {
        c.padTraining!.phase = p;
        c.notifyListeners();
        await t.pump(const Duration(milliseconds: 400));
      }
      c.stopPadTraining();
      c.startWalk();
      for (final p in PottyPhase.values.reversed) {
        c.walk!.potty = p;
        c.walk!.pottyPoop = true;
        c.notifyListeners();
        await t.pump(const Duration(milliseconds: 400));
      }
      await t.tap(find.textContaining('산책 퀘스트'));
      await t.pump(const Duration(milliseconds: 600));
      expect(find.text(WalkQuest.finish.title), findsOneWidget);
      c.walk!.progress = 1;
      c.finishWalk();
      await t.pump(const Duration(seconds: 2));
      expect(find.textContaining('Lv.1'), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      c.dispose();
      await t.pump(const Duration(seconds: 5));
    });
  }

  testWidgets('메뉴바를 옆으로 밀면 손가락 아래 탭으로 바뀌어요', (t) async {
    var i = 0;
    await t.pumpWidget(StatefulBuilder(
      builder: (_, set) => MaterialApp(
        home: Scaffold(
          bottomNavigationBar: PetorialBottomNavigation(
            currentIndex: i,
            onTap: (v) => set(() => i = v),
            items: [
              for (final l in ['홈', '로드맵', '가이드', '마이'])
                PetorialNavItem(
                    label: l, icon: Icons.home, selectedIcon: Icons.home),
            ],
          ),
        ),
      ),
    ));
    final g = await t.startGesture(t.getCenter(find.text('홈')));
    for (var k = 0; k < 10; k++) {
      await g.moveBy(const Offset(42, 0));
      await t.pump();
    }
    await g.up();
    await t.pumpAndSettle();
    expect(i, greaterThan(0));
  });
}
