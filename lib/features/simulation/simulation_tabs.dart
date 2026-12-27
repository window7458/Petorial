import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/navigation/tab_spec.dart';
import '../../core/widgets/widgets.dart';
import '../prep/prep_screens.dart';
import 'controller/sim_controller.dart';
import 'screens/report_screen.dart';
import 'screens/simulation_home_screen.dart';

/// A(지우) 담당: 입양 전 시뮬레이션 탭.
///
/// 마지막 '마이' 탭은 공통(B)이 붙여 줘요. 여기에는 A 탭만 넣어요.
final simulationTabs = <TabSpec>[
  TabSpec(
    path: '/pre/home',
    label: '우리 집',
    icon: Icons.home_outlined,
    selectedIcon: Icons.home_rounded,
    builder: (_) => const _HomeTab(),
  ),
  TabSpec(
    path: '/pre/report',
    label: '기록',
    icon: Icons.insights_outlined,
    selectedIcon: Icons.insights_rounded,
    builder: (_) => const NeedsDog(child: ReportScreen()),
  ),
  TabSpec(
    path: '/pre/prep',
    label: '준비',
    icon: Icons.assignment_outlined,
    selectedIcon: Icons.assignment_rounded,
    builder: (_) => const PrepScreen(),
    routes: prepRoutes,
  ),
];

class _HomeTab extends StatelessWidget {
  const _HomeTab();

  @override
  Widget build(BuildContext context) => NeedsDog(
        child: Builder(
          builder: (context) =>
              SimulationHomeScreen(controller: context.read<SimController>()),
        ),
      );
}

/// 아직 강아지를 정하지 않았으면 견종 찾기로 안내해요.
class NeedsDog extends StatelessWidget {
  const NeedsDog({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (context.select<SimController, bool>((c) => c.s.breedChosen)) {
      return child;
    }
    final t = Theme.of(context).textTheme;
    Widget dog(String id, double size) => ClipOval(
          child: Image.asset('assets/breeds/$id.webp',
              width: size, height: size, fit: BoxFit.cover),
        );
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: AppSpacing.page.copyWith(top: 24, bottom: 24),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    dog('pomeranian', 84),
                    const SizedBox(width: 10),
                    dog('corgi', 124),
                    const SizedBox(width: 10),
                    dog('beagle', 84),
                  ],
                ),
                const SizedBox(height: 28),
                Text('입양하기 전에\n먼저 같이 살아봐요',
                    textAlign: TextAlign.center, style: t.displaySmall),
                const SizedBox(height: 10),
                Text('질문 5개로 나와 맞는 견종을 찾고,\n그 아이와 실제 시간으로 지내 봐요.',
                    textAlign: TextAlign.center,
                    style: t.bodyLarge!
                        .copyWith(color: AppColors.textSecondary)),
                const SizedBox(height: 28),
                PetorialPrimaryButton(
                  key: const ValueKey('find-breed'),
                  label: '나와 맞는 견종 찾기',
                  onPressed: () => context.push('/match'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
