import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/navigation/tab_spec.dart';
import 'tutorial_screens.dart';

/// C(승원) 담당: 입양 후 튜토리얼 & 관리 탭.
///
/// 마지막 '마이펫' 탭은 공통(B)이 붙여 줘요. 여기에는 C 탭만 넣어요.
final tutorialTabs = <TabSpec>[
  TabSpec(
    path: '/post/home',
    label: '홈',
    icon: Icons.home_outlined,
    selectedIcon: Icons.home_rounded,
    builder: (_) => const TutorialScreen(TutorialPage.home),
    routes: [
      GoRoute(
        path: 'record',
        builder: (_, __) => const TutorialScreen(TutorialPage.record),
      ),
    ],
  ),
  TabSpec(
    path: '/post/roadmap',
    label: '로드맵',
    icon: Icons.outlined_flag_rounded,
    selectedIcon: Icons.flag_rounded,
    builder: (_) => const TutorialScreen(TutorialPage.roadmap),
  ),
  TabSpec(
    path: '/post/guide',
    label: '가이드',
    icon: Icons.menu_book_outlined,
    selectedIcon: Icons.menu_book_rounded,
    builder: (_) => const TutorialScreen(TutorialPage.guide),
  ),
];
