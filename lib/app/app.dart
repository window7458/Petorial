import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/data/local_store.dart';
import '../core/services/device_notifier.dart';
import '../core/state/app_state.dart';
import '../core/state/notification_center.dart';
import '../features/simulation/controller/sim_controller.dart';
import '../features/simulation/data/sim_storage.dart';
import '../features/simulation/sim_link.dart';
import '../features/tutorial/tutorial_progress.dart';
import 'router.dart';
import 'theme/app_theme.dart';

/// 앱 뿌리: 상태(Provider) + 라우터 + 테마.
///
/// A·C가 자기 상태(ChangeNotifier)를 만들면 [extraProviders]처럼
/// 아래 providers 목록에 한 줄 추가해요.
class PetorialApp extends StatefulWidget {
  const PetorialApp({
    super.key,
    required this.store,
    required this.device,
    this.initialLocation = Routes.splash,
    this.notificationTicker = true,
  });

  final LocalStore store;
  final DeviceNotifier device;
  final String initialLocation;
  final bool notificationTicker;

  @override
  State<PetorialApp> createState() => _PetorialAppState();
}

class _PetorialAppState extends State<PetorialApp> {
  late final AppState _app;
  late final NotificationCenter _notifications;
  late final TutorialProgress _tutorial;
  late final SimController _sim;
  late final SimLink _simLink;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _app = AppState(widget.store);
    _tutorial = TutorialProgress(widget.store);
    void syncPet() {
      final dog = _app.activeDog;
      if (dog == null || !dog.isVirtual) _tutorial.bind(dog?.id);
    }

    syncPet();
    _app.addListener(syncPet);
    _notifications = NotificationCenter(widget.store, widget.device,
        settings: _app.settings, tick: widget.notificationTicker);
    _sim = SimController(storage: SimStorage(widget.store));
    _simLink = SimLink(_app, _sim, _notifications);
    _router = createRouter(_app, initialLocation: widget.initialLocation);

    // 알림을 누르면 그 경로로 이동
    _notifications.onOpenRoute = _router.push;
    widget.device.init(onTap: (route) {
      if (route != null && route.isNotEmpty) _router.push(route);
    });
    // 설정이 바뀌면 알림 센터에도 알려 줘요.
    _app.addListener(() => _notifications.updateSettings(_app.settings));
  }

  @override
  void dispose() {
    _router.dispose();
    _simLink.dispose();
    _sim.dispose();
    _notifications.dispose();
    _tutorial.dispose();
    _app.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _app),
        ChangeNotifierProvider.value(value: _notifications),
        ChangeNotifierProvider.value(value: _tutorial),
        ChangeNotifierProvider.value(value: _sim),
      ],
      child: MaterialApp.router(
        title: 'Petorial',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        routerConfig: _router,
        // 손가락뿐 아니라 마우스·트랙패드로 끌어도 목록이 밀려요
        scrollBehavior: const MaterialScrollBehavior()
            .copyWith(dragDevices: PointerDeviceKind.values.toSet()),
        // 폰 글자 크기를 아주 크게 해 두어도 화면이 깨지지 않게 1.2배까지만
        builder: (context, child) => MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.2, child: child!),
        locale: const Locale('ko'),
        supportedLocales: const [Locale('ko'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
      ),
    );
  }
}
