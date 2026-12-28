import 'package:provider/provider.dart';
import '../../core/models/app_mode.dart';
import '../../core/state/app_state.dart';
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
      body: Column(children: [
        if (shell.currentIndex == 0)
          SafeArea(
              bottom: false,
              child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
                  child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const SizedBox(
                            width: 48,
                            child: Center(
                                child: PetorialMark(size: 34))),
                        Flexible(
                            child: ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 230),
                                child: const _Worlds())),
                        if (tabs.first.path == '/pre/home')
                          IconButton(
                              tooltip: '입양 준비',
                              onPressed: () => context.push('/pre/prep'),
                              icon: const Icon(Icons.checklist_rounded))
                        else
                          const NotificationBell()
                      ]))),
        Expanded(
            child: MediaQuery.removePadding(
                context: context,
                removeTop: shell.currentIndex == 0,
                child: shell))
      ]),
      bottomNavigationBar: PetorialBottomNavigation(
        currentIndex: shell.currentIndex,
        // 지금 탭을 다시 누르면 그 탭의 첫 화면으로 돌아가요.
        onTap: (i) =>
            shell.goBranch(i, initialLocation: i == shell.currentIndex),
        items: [
          for (final t in tabs)
            PetorialNavItem(
                label: t.label, icon: t.icon, selectedIcon: t.selectedIcon),
        ],
      ),
    );
  }
}

class _Worlds extends StatelessWidget {
  const _Worlds();
  @override
  Widget build(BuildContext context) {
    final mode = context.select<AppState, AppMode?>((s) => s.mode);
    return PetorialSegmented<AppMode>(
      values: AppMode.values,
      selected: mode,
      labelOf: (m) => m.label,
      keyOf: (m) => ValueKey('world-${m.name}'),
      onChanged: (m) async {
        final state = context.read<AppState>();
        if (m == state.mode) {
          context.go(m.homePath);
          return;
        }
        await state.setMode(m);
        if (context.mounted && state.mode == m) context.go(m.homePath);
      },
    );
  }
}
