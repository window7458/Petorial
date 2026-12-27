import '../features/prep/prep_screens.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/models/app_mode.dart';
import '../core/navigation/tab_spec.dart';
import '../core/state/app_state.dart';
import '../features/common/dog_form_screen.dart';
import '../features/common/dog_list_screen.dart';
import '../features/common/main_shell.dart';
import '../features/common/mode_select_screen.dart';
import '../features/common/my_screen.dart';
import '../features/common/notification_center_screen.dart';
import '../features/common/onboarding_screen.dart';
import '../features/common/profile_setup_screen.dart';
import '../features/common/settings_screen.dart';
import '../features/common/splash_screen.dart';
import '../features/care/care_chat_screen.dart';
import '../features/care/hospital_screen.dart';
import '../features/cost/cost_ledger_screen.dart';
import '../features/match/match_screen.dart';
import '../features/simulation/simulation_tabs.dart';
import '../features/tutorial/tutorial_tabs.dart';

/// 경로 모음
class Routes {
  Routes._();

  static const splash = '/splash';
  static const onboarding = '/onboarding';
  static const mode = '/mode';
  static const modeChange = '/mode/change';
  static const profileSetup = '/profile/setup';
  static const profileEdit = '/profile/edit';
  static const dogs = '/dogs';
  static const dogNew = '/dogs/new';
  static String dogEdit(String id) => '/dogs/$id/edit';
  static const notifications = '/notifications';
  static const settings = '/settings';

  /// 나와 맞는 견종 찾기 → 이름 짓기 → 가상 강아지와 시작
  static const match = '/match';

  /// 두 모드가 같이 쓰는 도구
  static const chat = '/chat';
  static const hospital = '/hospital';
  static const cost = '/cost';
}

/// 첫 진입 단계: 온보딩 → 모드 선택 → 프로필. 끝나지 않은 단계가 있으면 그 화면으로 보내요.
String? setupRedirect(AppState s, String location) {
  if (location == Routes.splash) return null;

  const setupPaths = {Routes.onboarding, Routes.mode, Routes.profileSetup};
  final String? needed = !s.onboardingDone
      ? Routes.onboarding
      : s.mode == null
          ? Routes.mode
          : s.profile == null
              ? Routes.profileSetup
              : null;

  if (needed != null) {
    // 앞 단계로 돌아가는 건 허용 (예: 프로필 화면에서 모드 다시 고르기)
    final order = [Routes.onboarding, Routes.mode, Routes.profileSetup];
    if (setupPaths.contains(location) &&
        order.indexOf(location) <= order.indexOf(needed)) {
      return null;
    }
    return needed;
  }

  // 설정이 끝났는데 첫 진입 화면으로 가면 홈으로
  if (location == Routes.mode) return null;
  if (setupPaths.contains(location)) return s.mode!.homePath;

  // 다른 모드의 탭으로 가려고 하면 지금 모드의 홈으로
  if (location.startsWith('/pre') && s.mode != AppMode.preAdoption) {
    return s.mode!.homePath;
  }
  if (location.startsWith('/post') && s.mode != AppMode.postAdoption) {
    return s.mode!.homePath;
  }
  return null;
}

StatefulShellRoute _modeShell(AppMode mode, List<TabSpec> featureTabs) {
  final tabs = [
    ...featureTabs,
    TabSpec(
      path: mode.myTabPath,
      label: mode.myTabLabel,
      icon: Icons.person_outline_rounded,
      selectedIcon: Icons.person_rounded,
      builder: (_) => const MyScreen(),
    ),
  ];
  return StatefulShellRoute.indexedStack(
    builder: (context, state, shell) => MainShell(shell: shell, tabs: tabs),
    branches: [
      for (final t in tabs)
        StatefulShellBranch(routes: [
          GoRoute(
            path: t.path,
            builder: (context, _) => t.builder(context),
            routes: t.routes,
          ),
        ]),
    ],
  );
}

GoRouter createRouter(AppState appState,
    {String initialLocation = Routes.splash}) {
  return GoRouter(
    initialLocation: initialLocation,
    refreshListenable: appState.routeSignal,
    redirect: (context, state) =>
        setupRedirect(appState, state.matchedLocation),
    routes: [
      GoRoute(path: '/', redirect: (_, __) => Routes.splash),
      GoRoute(path: Routes.splash, builder: (_, __) => const SplashScreen()),
      GoRoute(
          path: Routes.onboarding,
          builder: (_, __) => const OnboardingScreen()),
      GoRoute(path: Routes.mode, builder: (_, __) => const ModeSelectScreen()),
      GoRoute(
          path: Routes.modeChange,
          builder: (_, __) => const ModeSelectScreen(changing: true)),
      GoRoute(
          path: Routes.profileSetup,
          builder: (_, __) => const ProfileSetupScreen()),
      GoRoute(
          path: Routes.profileEdit,
          builder: (_, __) => const ProfileSetupScreen(editing: true)),
      GoRoute(path: Routes.dogs, builder: (_, __) => const DogListScreen()),
      GoRoute(
        path: Routes.dogNew,
        // 가상 강아지는 견종 찾기에서만 만들어요
        redirect: (_, s) =>
            s.uri.queryParameters['virtual'] == '1' ? Routes.match : null,
        builder: (_, s) =>
            DogFormScreen(firstAdoption: s.uri.queryParameters['first'] == '1'),
      ),
      GoRoute(
        path: '/dogs/:id/edit',
        builder: (_, s) => DogFormScreen(dogId: s.pathParameters['id']),
      ),
      GoRoute(
          path: Routes.notifications,
          builder: (_, __) => const NotificationCenterScreen()),
      GoRoute(
          path: Routes.settings, builder: (_, __) => const SettingsScreen()),
      GoRoute(path: Routes.match, builder: (_, __) => const MatchScreen()),
      GoRoute(
        path: Routes.chat,
        builder: (_, s) => CareChatScreen(question: s.uri.queryParameters['q']),
      ),
      GoRoute(
          path: Routes.hospital, builder: (_, __) => const HospitalScreen()),
      GoRoute(path: Routes.cost, builder: (_, __) => const CostLedgerScreen()),
      GoRoute(
          path: '/pre/prep',
          builder: (_, __) => const PrepScreen(),
          routes: prepRoutes),
      _modeShell(AppMode.preAdoption, simulationTabs),
      _modeShell(AppMode.postAdoption, tutorialTabs),
    ],
  );
}
