import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/navigation/tab_spec.dart';
import '../../core/widgets/widgets.dart';
import 'screens/cost_report_screen.dart';
import 'controller/sim_controller.dart';
import 'screens/report_screen.dart';
import 'screens/simulation_home_screen.dart';

/// A(지우) 담당: 입양 전 시뮬레이션 탭.
///
/// 마지막 '마이' 탭은 공통(B)이 붙여 줘요. 여기에는 A 탭만 넣어요.
final simulationTabs = <TabSpec>[
  TabSpec(
    path: '/pre/home',
    label: '홈',
    icon: Icons.home_outlined,
    selectedIcon: Icons.home_rounded,
    builder: (_) => const _HomeTab(),
  ),
  TabSpec(
      path: '/pre/cost',
      label: '양육비',
      icon: Icons.account_balance_wallet_outlined,
      selectedIcon: Icons.account_balance_wallet_rounded,
      builder: (context) =>
          NeedsDog(child: CostReportScreen(c: context.read<SimController>()))),
  TabSpec(
    path: '/pre/report',
    label: '리포트',
    icon: Icons.insights_outlined,
    selectedIcon: Icons.insights_rounded,
    builder: (_) => const NeedsDog(child: ReportScreen()),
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
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: AppSpacing.page.copyWith(top: 24, bottom: 24),
            child: Column(
              children: [
                ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 500),
                    child: ClipRRect(
                        borderRadius: BorderRadius.circular(28),
                        child: AspectRatio(
                            aspectRatio: 2.05,
                            child: Image.asset('assets/welcome/before.webp',
                                fit: BoxFit.cover)))),
                const SizedBox(height: 22),
                Text('입양하기 전에\n먼저 같이 살아봐요',
                    textAlign: TextAlign.center, style: t.displaySmall),
                const SizedBox(height: 10),
                Text('질문 5개로 나와 맞는 견종을 찾고,\n그 아이와 실제 시간으로 지내 봐요.',
                    textAlign: TextAlign.center,
                    style:
                        t.bodyLarge!.copyWith(color: AppColors.textSecondary)),
                const SizedBox(height: 28),
                PetorialPrimaryButton(
                  key: const ValueKey('find-breed'),
                  label: '나와 맞는 견종 찾기',
                  arrow: true,
                  onPressed: () => context.push('/match'),
                ),
                TextButton.icon(
                    onPressed: () => context.push('/pre/prep'),
                    icon: const Icon(Icons.checklist_rounded),
                    label: const Text('입양 준비물과 예상 비용 보기')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
