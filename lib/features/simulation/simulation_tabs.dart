import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../core/navigation/tab_spec.dart';
import '../../core/widgets/widgets.dart';

/// A(지우) 담당: 입양 전 시뮬레이션 탭.
///
/// 마지막 '마이' 탭은 공통(B)이 붙여 줘요. 여기에는 A 탭만 넣어요.
/// 각 builder의 FeaturePlaceholder를 자기 화면으로 바꾸면 돼요.
final simulationTabs = <TabSpec>[
  TabSpec(
    path: '/pre/home',
    label: '우리 집',
    icon: Icons.home_outlined,
    selectedIcon: Icons.home_rounded,
    builder: (_) => const FeaturePlaceholder(
      title: '우리 집',
      owner: 'A',
      icon: Icons.home_rounded,
      color: AppColors.primary,
      items: ['가상 강아지 육성 (밥·놀이·수면·청소)', '상태 수치 (배고픔·행복·건강·청결)', '돌발 이벤트·선택지'],
    ),
  ),
  TabSpec(
    path: '/pre/play',
    label: '체험',
    icon: Icons.sports_esports_outlined,
    selectedIcon: Icons.sports_esports_rounded,
    builder: (_) => const FeaturePlaceholder(
      title: '체험',
      owner: 'A',
      icon: Icons.sports_esports_rounded,
      color: AppColors.primary,
      items: ['상호작용 (밥 주기·놀아 주기·씻기·재우기)', '실제 시간 돌봄 미션'],
    ),
  ),
  TabSpec(
    path: '/pre/prep',
    label: '준비',
    icon: Icons.assignment_outlined,
    selectedIcon: Icons.assignment_rounded,
    builder: (_) => const FeaturePlaceholder(
      title: '준비',
      owner: 'A',
      icon: Icons.assignment_rounded,
      color: AppColors.primary,
      items: ['비용 리포트 (가상 지갑)', '입양 준비도 평가', '나와 맞는 견종 알아보기'],
    ),
  ),
];
