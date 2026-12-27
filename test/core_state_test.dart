import 'package:flutter_test/flutter_test.dart';
import 'package:petorial/app/router.dart';
import 'package:petorial/core/data/local_store.dart';
import 'package:petorial/core/models/app_mode.dart';
import 'package:petorial/core/models/app_notification.dart';
import 'package:petorial/core/models/app_settings.dart';
import 'package:petorial/core/models/dog.dart';
import 'package:petorial/core/models/user_profile.dart';
import 'package:petorial/core/services/device_notifier.dart';
import 'package:petorial/core/state/app_state.dart';
import 'package:petorial/core/state/notification_center.dart';

class _FakeDevice extends NoopDeviceNotifier {
  final shown = <String>[];
  final scheduled = <String>[];
  @override
  Future<void> show(int id, String title, String body,
          {String? payload}) async =>
      shown.add(title);
  @override
  Future<void> schedule(int id, String title, String body, DateTime at,
          {String? payload}) async =>
      scheduled.add(title);
}

void main() {
  test('둘째를 추가하고 첫째로 전환한 뒤 가상 양육과 재실행을 거쳐도 첫째를 유지한다', () async {
    final store = MemoryStore();
    final app = AppState(store);
    await app.setMode(AppMode.postAdoption);
    await app.addDog(const Dog(id: 'a', name: '두부', breed: '푸들'));
    await app.addDog(const Dog(id: 'b', name: '보리', breed: '진돗개'));
    expect(app.activeDog?.id, 'b');
    await app.selectDog('a');
    await app.setMode(AppMode.preAdoption);
    expect(app.activeDog, isNull);
    await app
        .addDog(const Dog(id: 'sim', name: '초코', breed: '푸들', isVirtual: true));
    await AppState(store).setMode(AppMode.postAdoption);
    expect(AppState(store).activeDog?.id, 'a');
  });

  group('AppState', () {
    test('saves and reloads setup, profile, dogs', () async {
      final store = MemoryStore();
      final s = AppState(store);
      expect(s.isSetupComplete, isFalse);

      await s.completeOnboarding();
      await s.setMode(AppMode.preAdoption);
      await s.saveProfile(const UserProfile(
          nickname: '주영', housing: HousingType.villa, wakeUpHour: 6));
      final dog = await s
          .addDog(const Dog(id: '', name: '초코', breed: '푸들', isVirtual: true));

      final again = AppState(store);
      expect(again.isSetupComplete, isTrue);
      expect(again.mode, AppMode.preAdoption);
      expect(again.profile!.housing, HousingType.villa);
      expect(again.profile!.wakeUpHour, 6);
      expect(again.dogs.single.id, dog.id);
      expect(again.activeDog!.name, '초코');
    });

    test('graduateToRealDog copies virtual dog and switches mode', () async {
      final s = AppState(MemoryStore());
      await s.setMode(AppMode.preAdoption);
      final v = await s
          .addDog(const Dog(id: '', name: '초코', breed: '푸들', isVirtual: true));

      final real = await s.graduateToRealDog(v);

      expect(s.mode, AppMode.postAdoption);
      expect(s.dogs, hasLength(2));
      expect(real.isVirtual, isFalse);
      expect(real.id, isNot(v.id));
      expect(real.adoptedAt, isNotNull);
      expect(s.activeDog!.id, real.id);
    });

    test('switching mode picks a dog that fits the mode', () async {
      final s = AppState(MemoryStore());
      await s.setMode(AppMode.postAdoption);
      final real = await s.addDog(const Dog(id: '', name: '보리', breed: '진돗개'));
      final v = await s
          .addDog(const Dog(id: '', name: '초코', breed: '푸들', isVirtual: true));
      expect(s.activeDog!.id, real.id);
      await s.setMode(AppMode.preAdoption);
      expect(s.activeDog!.id, v.id);
    });

    test('removeDog and resetAll', () async {
      final store = MemoryStore();
      final s = AppState(store);
      await s.completeOnboarding();
      final d = await s.addDog(const Dog(id: '', name: '보리', breed: '진돗개'));
      await s.removeDog(d.id);
      expect(s.dogs, isEmpty);
      expect(s.activeDog, isNull);

      await s.resetAll();
      expect(s.onboardingDone, isFalse);
      expect(store.keys, isEmpty);
    });

    test('exportData leaves out photos by default', () async {
      final s = AppState(MemoryStore());
      await s.addDog(
          const Dog(id: '', name: '보리', breed: '진돗개', photoBase64: 'AAAA'));
      expect(s.exportData(), isNot(contains('AAAA')));
      expect(s.exportData(includePhotos: true), contains('AAAA'));
    });
  });

  group('Dog', () {
    test('age and life stage', () {
      final now = DateTime(2026, 12, 12);
      final puppy =
          Dog(id: '1', name: 'a', breed: 'b', birthday: DateTime(2026, 7, 1));
      expect(puppy.ageInMonths(now), 5);
      final seniorLarge = Dog(
          id: '2',
          name: 'a',
          breed: 'b',
          size: DogSize.large,
          birthday: DateTime(2018, 1, 1));
      expect(seniorLarge.lifeStage, '노령견');
      final adultSmall = Dog(
          id: '3',
          name: 'a',
          breed: 'b',
          size: DogSize.small,
          birthday: DateTime(2018, 1, 1));
      expect(adultSmall.lifeStage, '성견');
    });
  });

  group('AppSettings', () {
    test('quiet time across midnight', () {
      const s = AppSettings(
          allowNightAlerts: false, quietStartHour: 23, quietEndHour: 7);
      expect(s.isQuietTime(DateTime(2026, 1, 1, 3)), isTrue);
      expect(s.isQuietTime(DateTime(2026, 1, 1, 23)), isTrue);
      expect(s.isQuietTime(DateTime(2026, 1, 1, 7)), isFalse);
      expect(s.isQuietTime(DateTime(2026, 1, 1, 12)), isFalse);
      expect(const AppSettings().isQuietTime(DateTime(2026, 1, 1, 3)), isFalse);
    });

    test('json round trip keeps disabled categories', () {
      const s = AppSettings(disabledCategories: {NotificationCategory.care});
      final back = AppSettings.fromJson(s.toJson());
      expect(back.isCategoryOn(NotificationCategory.care), isFalse);
      expect(back.isCategoryOn(NotificationCategory.mission), isTrue);
    });
  });

  group('NotificationCenter', () {
    test('notify, unread, mark read, persist', () async {
      final store = MemoryStore();
      final device = _FakeDevice();
      final c = NotificationCenter(store, device, tick: false);
      await c.notify(category: NotificationCategory.care, title: '밥 시간');
      await c.notify(category: NotificationCategory.mission, title: '산책 미션');
      expect(c.unreadCount, 2);
      expect(device.shown, ['밥 시간', '산책 미션']);
      expect(c.byCategory(NotificationCategory.care).single.title, '밥 시간');

      await c.markRead(c.items.first.id);
      expect(c.unreadCount, 1);
      await c.markAllRead();
      expect(c.unreadCount, 0);

      final again = NotificationCenter(store, device, tick: false);
      expect(again.items, hasLength(2));
    });

    test('future schedule is upcoming, not counted as unread', () async {
      final device = _FakeDevice();
      final c = NotificationCenter(MemoryStore(), device, tick: false);
      await c.schedule(
          category: NotificationCategory.schedule,
          title: '예방접종',
          at: DateTime.now().add(const Duration(days: 2)));
      expect(c.items, isEmpty);
      expect(c.upcoming.single.title, '예방접종');
      expect(c.unreadCount, 0);
      expect(device.scheduled, ['예방접종']);
    });

    test('disabled category stays in center but no device alert', () async {
      final device = _FakeDevice();
      final c = NotificationCenter(MemoryStore(), device,
          settings: const AppSettings(
              disabledCategories: {NotificationCategory.care}),
          tick: false);
      await c.notify(category: NotificationCategory.care, title: '밥 시간');
      expect(c.items, hasLength(1));
      expect(device.shown, isEmpty);
    });

    test('open calls route handler', () async {
      final c =
          NotificationCenter(MemoryStore(), NoopDeviceNotifier(), tick: false);
      String? opened;
      c.onOpenRoute = (r) => opened = r;
      final n = await c.notify(
          category: NotificationCategory.schedule,
          title: 'x',
          route: '/post/guide');
      await c.open(n);
      expect(opened, '/post/guide');
      expect(c.unreadCount, 0);
    });
  });

  group('setupRedirect', () {
    test('walks through setup steps in order', () async {
      final s = AppState(MemoryStore());
      expect(setupRedirect(s, '/pre/home'), Routes.onboarding);
      expect(setupRedirect(s, Routes.splash), isNull);
      await s.completeOnboarding();
      expect(setupRedirect(s, '/pre/home'), Routes.mode);
      expect(setupRedirect(s, Routes.onboarding), isNull); // 앞 단계는 허용
      await s.setMode(AppMode.postAdoption);
      expect(setupRedirect(s, '/post/home'), Routes.profileSetup);
      expect(setupRedirect(s, Routes.mode), isNull);
      await s.saveProfile(const UserProfile(nickname: 'n'));
      expect(setupRedirect(s, '/post/home'), isNull);
      expect(setupRedirect(s, '/pre/home'), '/post/home');
      expect(setupRedirect(s, Routes.profileSetup), '/post/home');
      expect(setupRedirect(s, Routes.settings), isNull);
    });
  });
}
