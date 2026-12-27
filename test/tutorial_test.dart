import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:petorial/app/app.dart';
import 'package:petorial/core/data/local_store.dart';
import 'package:petorial/core/services/device_notifier.dart';
import 'package:petorial/features/tutorial/tutorial_progress.dart';

void main() {
  setUpAll(() => initializeDateFormatting('ko'));

  test('첫 주 진행도: 저장 · 다시 읽기 · 초기화 · 깨진 값', () async {
    final store = MemoryStore();
    final p = TutorialProgress(store);
    await p.toggle(0);
    await p.toggle(2);
    expect(p.next, 1);
    expect(TutorialProgress(store).done, {0, 2});
    await store.clear();
    p.reload();
    expect(p.done, isEmpty);
    expect(TutorialProgress(MemoryStore({TutorialProgress.key: 'x'})).done, isEmpty);
  });

  for (final size in const [Size(1170, 2532), Size(1125, 2001)]) {
    testWidgets('입양 후 탭: 미션 완료 → 로드맵 → 가이드 → 기록 $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final store = MemoryStore({
        'core.onboardingDone': 'true',
        'core.mode': 'postAdoption',
        'core.profile': '{"nickname":"테스트"}',
      });
      await tester.pumpWidget(PetorialApp(
        store: store,
        device: NoopDeviceNotifier(),
        initialLocation: '/post/home',
        notificationTicker: false,
      ));
      await tester.pumpAndSettle();

      expect(find.text('오늘의 돌봄'), findsOneWidget);
      await tester.ensureVisible(find.text('미션 시작하기'));
      await tester.tap(find.text('미션 시작하기'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('이 활동을 마쳤어요'), 200,
          scrollable: find.byType(Scrollable).last);
      await tester.ensureVisible(find.text('이 활동을 마쳤어요'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('이 활동을 마쳤어요'));
      await tester.pumpAndSettle();
      expect(store.getString(TutorialProgress.key), '[0]');

      await tester.tap(find.text('로드맵').last);
      await tester.pumpAndSettle();
      expect(find.text('1 / 7'), findsOneWidget);
      await tester.tap(find.text('가이드').last);
      await tester.pumpAndSettle();
      expect(find.text('자주 묻는 질문'), findsOneWidget);
      await tester.tap(find.text('홈').last);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('우리의 기록 보기  ›'), 200,
          scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(find.text('우리의 기록 보기  ›'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('우리의 기록 보기  ›'));
      await tester.pumpAndSettle();
      expect(find.text('첫 주 발자국  ·  1 / 7'), findsOneWidget);
    });
  }
}
