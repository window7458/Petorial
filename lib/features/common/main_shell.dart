import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/navigation/tab_spec.dart';
import '../../core/widgets/widgets.dart';

/// 모드별 하단 내비게이션이 있는 바탕 화면.
/// 탭마다 화면 상태(스크롤 위치 등)가 따로 유지돼요.
class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.shell, required this.tabs});

  final StatefulNavigationShell shell;
  final List<TabSpec> tabs;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: PetorialBottomNavigation(
        currentIndex: shell.currentIndex,
        // 지금 탭을 다시 누르면 그 탭의 첫 화면으로 돌아가요.
        onTap: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
        items: [
          for (final t in tabs)
            PetorialNavItem(label: t.label, icon: t.icon, selectedIcon: t.selectedIcon),
        ],
      ),
    );
  }
}
