import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../core/navigation/tab_spec.dart';
import '../../core/widgets/widgets.dart';

/// C(승원) 담당: 입양 후 튜토리얼 & 관리 탭.
///
/// 마지막 '마이' 탭은 공통(B)이 붙여 줘요. 여기에는 C 탭만 넣어요.
/// 각 builder의 FeaturePlaceholder를 자기 화면으로 바꾸면 돼요.
final tutorialTabs = <TabSpec>[
  TabSpec(
    path: '/post/home',
    label: '홈',
    icon: Icons.home_outlined,
    selectedIcon: Icons.home_rounded,
    builder: (_) => const FeaturePlaceholder(
      title: '홈',
      owner: 'C',
      icon: Icons.home_rounded,
      color: AppColors.primary,
      items: ['오늘의 미션·실천 체크', '다가오는 건강 일정'],
    ),
  ),
  TabSpec(
    path: '/post/roadmap',
    label: '로드맵',
    icon: Icons.map_outlined,
    selectedIcon: Icons.map_rounded,
    builder: (_) => const FeaturePlaceholder(
      title: '로드맵',
      owner: 'C',
      icon: Icons.map_rounded,
      color: AppColors.primary,
      items: ['발자국 로드맵 (월드·스테이지)', '단계별 진행도'],
    ),
  ),
  TabSpec(
    path: '/post/guide',
    label: '가이드',
    icon: Icons.menu_book_outlined,
    selectedIcon: Icons.menu_book_rounded,
    builder: (_) => const FeaturePlaceholder(
      title: '가이드',
      owner: 'C',
      icon: Icons.menu_book_rounded,
      color: AppColors.primary,
      items: ['학습 콘텐츠 (설명·영상·퀴즈)', '건강 일정 (예방접종·검진)', '성장 기록 (몸무게·사진·메모)'],
    ),
  ),
];
