import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:petorial/app/app.dart';
import 'package:petorial/core/data/local_store.dart';
import 'package:petorial/core/services/device_notifier.dart';

Future<void> _pumpApp(WidgetTester tester, MemoryStore store,
    {String initial = '/onboarding'}) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(PetorialApp(
    store: store,
    device: NoopDeviceNotifier(),
    initialLocation: initial,
    notificationTicker: false,
  ));
  await tester.pumpAndSettle();
}

/// 3D 화면은 계속 움직여서 pumpAndSettle 대신 정해진 시간만 돌려요.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 150));
  }
}

void main() {
  setUpAll(() => initializeDateFormatting('ko'));

  testWidgets('오늘 할 일은 반려견별로 저장하고 다시 열면 체크 상태를 복원한다', (tester) async {
    final store = MemoryStore({
      'core.onboardingDone': 'true',
      'core.mode': 'postAdoption',
      'core.profile': '{"nickname":"승원"}',
      'core.dogs': '[{"id":"dub","name":"두부","breed":"말티푸","isVirtual":false}]'
    });
    await _pumpApp(tester, store, initial: '/post/home');
    await tester.ensureVisible(find.text('아침 식사'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('아침 식사'));
    await tester.pumpAndSettle();
    expect(store.getJson('tutorial.daily.dub')?['checked'], [0]);
    await tester.tap(find.text('가이드').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('홈').last);
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.text('아침 식사')).style?.decoration,
        TextDecoration.lineThrough);
    await tester.tap(find.text('아침 식사'));
    await tester.pumpAndSettle();
    expect(store.getJson('tutorial.daily.dub')?['checked'], isEmpty);
  });
  testWidgets('첫 진입: 온보딩 → 모드 선택 → 프로필 → 입양 전 홈 → 마이 → 실전 전환', (tester) async {
    final store = MemoryStore();
    await _pumpApp(tester, store);

    // 온보딩
    await tester.tap(find.text('시작하기'));
    await tester.pumpAndSettle();

    // 모드 선택
    expect(find.text('어떤 상황인가요?'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('mode-preAdoption')));
    await tester.pumpAndSettle();

    // 프로필
    expect(find.text('기본 정보 입력'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('profile-save')));
    await tester.pumpAndSettle();
    expect(find.text('닉네임을 입력해 주세요'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('nickname')), '주영');
    await tester.tap(find.byKey(const ValueKey('profile-save')));
    await tester.pumpAndSettle();

    // 입양 전 홈 + 하단 탭
    for (final t in ['홈', '양육비', '리포트', '마이']) {
      expect(find.text(t), findsWidgets);
    }

    // 마이 탭
    await tester.tap(find.text('마이').last);
    await tester.pumpAndSettle();
    expect(find.text('주영'), findsOneWidget);
    expect(find.byKey(const ValueKey('graduate')), findsOneWidget);

    // 견종 찾기: 질문 5개 → 추천 → 이름 → 시작
    await tester.tap(find.text('나와 맞는 강아지를 찾아보세요'));
    await _settle(tester);
    for (final a in [
      'walk-0.6',
      'shed-none',
      'groom-high',
      'noise-mid',
      'family-none'
    ]) {
      await tester.tap(find.byKey(ValueKey('match-$a')));
      await _settle(tester);
    }
    await tester.ensureVisible(find.byKey(const ValueKey('match-result-1')));
    await tester.tap(find.byKey(const ValueKey('match-result-1')));
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('breed-start')));
    await _settle(tester);
    await tester.enterText(find.byKey(const ValueKey('pup-name')), '초코');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('pup-start')));
    await _settle(tester);

    // 프로필의 강아지와 3D 강아지가 같은 아이예요
    final dog = store.getJsonList('core.dogs').single;
    final sim = store.getJson('sim.state')!;
    expect(dog['name'], '초코');
    expect(sim['name'], '초코');
    expect(sim['breed'], dog['breed']);
    expect(find.text('우리 집'), findsWidgets);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('마이').last);
    await _settle(tester);
    expect(find.text('초코'), findsWidgets);

    // 실전으로 넘어가기
    await tester.scrollUntilVisible(find.byKey(const ValueKey('graduate')), 150,
        scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('graduate')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('넘어가기'));
    await tester.pumpAndSettle();

    for (final t in ['홈', '로드맵', '가이드', '마이']) {
      expect(find.text(t), findsWidgets);
    }
    expect(store.getString('core.mode'), 'postAdoption');
  });

  testWidgets('설정이 끝난 사용자는 바로 모드 홈, 알림 센터·설정 열기', (tester) async {
    final store = MemoryStore({
      'core.onboardingDone': 'true',
      'core.mode': 'postAdoption',
      'core.profile': '{"nickname":"주영"}',
    });
    await _pumpApp(tester, store, initial: '/pre/home');

    // 입양 후 모드라 /pre 는 /post/home 으로 보내져요
    expect(find.text('마이'), findsOneWidget);

    await tester.tap(find.text('마이'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('알림'));
    await tester.pumpAndSettle();
    expect(find.text('알림이 없어요'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('설정'));
    await tester.pumpAndSettle();
    expect(find.text('알림 받기'), findsOneWidget);
    expect(find.text('데이터 초기화'), findsOneWidget);
  });
  testWidgets('입양 후에는 가상견 대신 실제 반려견 등록 후 첫 주 지도를 연다', (tester) async {
    final store = MemoryStore({
      'core.onboardingDone': 'true',
      'core.profile': '{"nickname":"승원"}',
      'core.mode': 'preAdoption',
      'core.dogs': '[{"id":"sim","name":"콩이","breed":"시바견","isVirtual":true}]',
    });
    await _pumpApp(tester, store, initial: '/mode');
    Future<void> press(String key) async {
      final button = find.byKey(ValueKey(key));
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    await press('mode-postAdoption');
    await tester.enterText(find.byKey(const ValueKey('dog-name')), '두부');
    await press('dog-breed');
    await tester.tap(find.text('말티즈').last);
    await tester.pumpAndSettle();
    await press('dog-save');
    expect(find.text('맞이할 준비'), findsOneWidget);
    expect(store.getJsonList('core.dogs').last['name'], '두부');
    await tester.tap(find.text('홈').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('world-preAdoption')));
    await _settle(tester);
    expect(find.text('로드맵'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('world-postAdoption')));
    await tester.pumpAndSettle();
    expect(find.text('두부의 하루'), findsOneWidget);
    await tester.tap(find.text('로드맵').last);
    await tester.pumpAndSettle();
    expect(find.text('맞이할 준비'), findsOneWidget);
    expect(store.getJsonList('core.dogs'), hasLength(2));
  });
  testWidgets('첫 실행에서 입양 후 선택 시 보호자 정보 다음 반려견을 등록한다', (tester) async {
    await _pumpApp(tester, MemoryStore(), initial: '/splash');
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await tester.tap(find.text('시작하기'));
    await tester.pumpAndSettle();
    final post = find.byKey(const ValueKey('mode-postAdoption'));
    await tester.ensureVisible(post);
    await tester.tap(post);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('nickname')), '승원');
    await tester.tap(find.byKey(const ValueKey('profile-save')));
    await tester.pumpAndSettle();
    expect(find.text('양육 로드맵 보기'), findsOneWidget);
  });
}
