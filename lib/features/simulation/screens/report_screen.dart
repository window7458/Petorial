import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/state/app_state.dart';
import '../../../core/widgets/widgets.dart';
import '../../cost/pet_cost.dart';
import '../controller/sim_controller.dart';
import '../models/stat.dart';
import '../util/format.dart';
import 'sim_menu_sheet.dart';

/// 기록 탭: 함께 지낸 결과를 한눈에. 자세한 내용은 각 화면으로 이어져요.
class ReportScreen extends StatelessWidget {
  const ReportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<SimController>();
    final dog = context.watch<AppState>().virtualDogs.firstOrNull;
    final s = c.s, r = c.readiness, t = Theme.of(context).textTheme;
    void open(SimPage p) => openSimPage(context, c, p);

    Widget card(SimPage page, String title, String value, Widget? extra) =>
        PetorialCard(
          onTap: () => open(page),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(child: Text(title, style: t.titleMedium)),
                Text(value,
                    style:
                        t.titleLarge!.copyWith(color: AppColors.primaryDark)),
                const Icon(Icons.chevron_right_rounded),
              ]),
              if (extra != null) ...[const SizedBox(height: 10), extra],
            ],
          ),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('함께한 기록')),
      body: ListView(
        padding: AppSpacing.page.copyWith(top: 8, bottom: 24),
        children: [
          PetorialCard(
            onTap: () => open(SimPage.status),
            child: Row(children: [
              DogAvatar(dog: dog, size: 68),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.dogName, style: t.titleLarge),
                    Text('${s.breed} · 함께한 지 ${s.day}일째', style: t.bodyMedium),
                    const SizedBox(height: 8),
                    Text(
                        '포만감 ${s.stats[Stat.fullness].round()} · 행복 ${s.stats[Stat.happiness].round()} · 건강 ${s.stats[Stat.health].round()}',
                        style: t.bodySmall),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ]),
          ),
          const SizedBox(height: 12),
          card(
            SimPage.readiness,
            '입양 준비도',
            '${r.total}%',
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PetorialProgressBar(value: r.total / 100),
                const SizedBox(height: 8),
                Text(r.headline, style: t.bodyMedium),
              ],
            ),
          ),
          const SizedBox(height: 12),
          card(
            SimPage.cost,
            '지금까지 쓴 돈',
            PetCost.won(s.spent),
            Text(
                '이 견종은 한 달에 약 ${PetCost.won(PetCost.monthlyTotal(s.breedId))} 들어요 (어림값)',
                style: t.bodyMedium),
          ),
          const SizedBox(height: 20),
          SectionHeader('최근 돌봄',
              actionLabel: '전체 보기', onAction: () => open(SimPage.log)),
          PetorialCard(
            child: Column(children: [
              for (final e in s.log.reversed.take(5))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: Text(e.text, style: t.bodyLarge)),
                      const SizedBox(width: 12),
                      Text(formatDateTime(e.at), style: t.bodySmall),
                    ],
                  ),
                ),
            ]),
          ),
        ],
      ),
    );
  }
}
