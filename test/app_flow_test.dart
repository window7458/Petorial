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

void main() {
  setUpAll(() => initializeDateFormatting('ko'));

  testWidgets('첫 진입: 온보딩 → 모드 선택 → 프로필 → 입양 전 홈 → 마이 → 실전 전환',
      (tester) async {
    final store = MemoryStore();
    await _pumpApp(tester, store);

    // 온보딩
    expect(find.text('건너뛰기'), findsOneWidget);
    await tester.tap(find.text('다음'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('다음'));
    await tester.pumpAndSettle();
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
    for (final t in ['우리 집', '체험', '준비', '마이']) {
      expect(find.text(t), findsWidgets);
    }

    // 마이 탭
    await tester.tap(find.text('마이').last);
    await tester.pumpAndSettle();
    expect(find.text('주영'), findsOneWidget);
    expect(find.byKey(const ValueKey('graduate')), findsOneWidget);

    // 가상 강아지 만들기
    await tester.tap(find.text('가상 강아지를 만들어 보세요'));
    await tester.pumpAndSettle();
    expect(find.text('가상 강아지 만들기'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('dog-name')), '초코');
    await tester.ensureVisible(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButton<String>), warnIfMissed: true);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('푸들').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('dog-save')));
    await tester.pumpAndSettle();
    expect(find.text('초코'), findsOneWidget);

    // 실전으로 넘어가기
    await tester.tap(find.byKey(const ValueKey('graduate')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('넘어가기'));
    await tester.pumpAndSettle();

    for (final t in ['홈', '로드맵', '가이드', '마이펫']) {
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
    expect(find.text('마이펫'), findsOneWidget);

    await tester.tap(find.text('마이펫'));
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
}
