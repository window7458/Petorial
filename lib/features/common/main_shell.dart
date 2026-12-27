import '../../core/widgets/notification_bell.dart';
import 'package:provider/provider.dart';
import '../../core/models/app_mode.dart';
import '../../core/state/app_state.dart';
import '../../app/theme/app_colors.dart';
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
    return DecoratedBox(
        decoration: BoxDecoration(
            color: const Color(0xffefeff1),
            borderRadius: BorderRadius.circular(40)),
        child: Padding(
            padding: const EdgeInsets.all(4),
            child: Row(children: [
              for (final m in AppMode.values)
                Expanded(
                    child: Semantics(
                        selected: m == mode,
                        button: true,
                        child: GestureDetector(
                            key: ValueKey('world-${m.name}'),
                            behavior: HitTestBehavior.opaque,
                            onTap: () async {
                              final state = context.read<AppState>();
                              if (m == state.mode) {
                                context.go(m.homePath);
                                return;
                              }
                              await state.setMode(m);
                              if (context.mounted && state.mode == m) {
                                context.go(m.homePath);
                              }
                            },
                            child: AnimatedContainer(
                                duration: const Duration(milliseconds: 190),
                                curve: Curves.easeOut,
                                padding: const EdgeInsets.symmetric(
                                    vertical: 10, horizontal: 4),
                                decoration: BoxDecoration(
                                    color: m == mode
                                        ? Colors.white
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(32),
                                    boxShadow: m == mode
                                        ? const [
                                            BoxShadow(
                                                color: Color(0x14000000),
                                                blurRadius: 6,
                                                offset: Offset(0, 2))
                                          ]
                                        : null),
                                child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(m.label,
                                              style: TextStyle(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w800,
                                                  color: m == mode
                                                      ? AppColors.textPrimary
                                                      : AppColors
                                                          .textSecondary))
                                        ]))))))
            ])));
  }
}
