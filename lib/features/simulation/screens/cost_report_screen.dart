import 'dart:math';

import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../controller/sim_controller.dart';
import '../models/expense.dart';
import '../util/format.dart';

/// 비용 리포트: 지금까지 쓴 돈, 분류별 비율, 1년 예상 비용
class CostReportScreen extends StatefulWidget {
  const CostReportScreen({super.key, required this.c});
  final SimController c;

  @override
  State<CostReportScreen> createState() => _CostReportScreenState();
}

class _CostReportScreenState extends State<CostReportScreen> {
  SimController get c => widget.c;
  bool _list = false;

  static const _icons = {
    ExpenseCategory.setup: Icons.shopping_basket_outlined,
    ExpenseCategory.food: Icons.rice_bowl_outlined,
    ExpenseCategory.hygiene: Icons.water_drop_outlined,
    ExpenseCategory.medical: Icons.local_hospital_outlined,
    ExpenseCategory.grooming: Icons.content_cut_rounded,
    ExpenseCategory.home: Icons.chair_outlined,
    ExpenseCategory.etc: Icons.inventory_2_outlined,
  };

  static const _colors = {
    ExpenseCategory.setup: Color(0xffff572b),
    ExpenseCategory.food: Color(0xffffad55),
    ExpenseCategory.hygiene: Color(0xff5382c9),
    ExpenseCategory.medical: Color(0xffce5488),
    ExpenseCategory.grooming: Color(0xff43836b),
    ExpenseCategory.home: Color(0xff8c6842),
    ExpenseCategory.etc: Color(0xffa5a5ac),
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: ModalRoute.of(context)?.canPop == true
          ? AppBar(title: const Text('비용 리포트'))
          : const PetorialTabAppBar('양육비'),
      body: ListenableBuilder(
        listenable: c,
        builder: (context, _) {
          final s = c.s;
          final byCat = <ExpenseCategory, int>{};
          for (final e in s.expenses) {
            byCat[e.category] = (byCat[e.category] ?? 0) + e.amount;
          }
          final setup = s.expenses
              .where((e) => e.at == s.startedSim)
              .fold(0, (a, e) => a + e.amount);
          final running = s.spent - setup;
          final days = max(1.0, s.elapsedDays);
          final perDay = running / days;
          // 1년 예상 = 초기 비용 + 일상 비용 × 365 + 매달 예방약(이미 일상 비용에 일부 포함될 수 있음)
          final yearly = (setup + perDay * 365).round();
          final cats = byCat.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));
          final recent = s.expenses.reversed.take(40).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '이번 체험 총 지출',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(formatWon(s.spent), style: AppTheme.display(34, color: PetColors.brown)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _MiniStat('남은 예산', formatWon(s.wallet)),
                        _MiniStat(
                          '체험 기간',
                          '${s.elapsedDays.toStringAsFixed(1)}일',
                        ),
                        _MiniStat('하루 평균', formatWon(perDay.round())),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: AppTheme.card,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '이대로 1년 키우면?',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      formatWon(yearly),
                      style: AppTheme.display(28, color: PetColors.brown),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '초기 준비 ${formatWon(setup)} + 일상 비용 하루 ${formatWon(perDay.round())} × 365일',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '※ 체험 기록으로 계산한 추정치예요. 실제 비용은 견종·체중·지역·병원에 따라 크게 달라지고, 큰 수술비(수십~수백만 원)가 생길 수도 있어요.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Colors.black45,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              PetorialSegmented<bool>(
                values: const [false, true],
                selected: _list,
                labelOf: (v) => v ? '지출 내역' : '분류별',
                onChanged: (v) => setState(() => _list = v),
              ),
              const SizedBox(height: 12),
              if (!_list)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: AppTheme.card,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '분류별 지출',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Row(
                        children: [
                          for (final e in cats)
                            Expanded(
                              flex: max(
                                1,
                                (e.value * 1000 / max(1, s.spent)).round(),
                              ),
                              child: Container(
                                height: 14,
                                color: _colors[e.key],
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (final e in cats)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 5,
                              backgroundColor: _colors[e.key],
                            ),
                            const SizedBox(width: 8),
                            Text(
                              e.key.label,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '${(e.value * 100 / max(1, s.spent)).round()}%',
                              style: const TextStyle(color: Colors.black45),
                            ),
                            const SizedBox(width: 10),
                            SizedBox(
                              width: 92,
                              child: Text(
                                formatWon(e.value),
                                textAlign: TextAlign.right,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              if (_list)
              Container(
                decoration: AppTheme.card,
                child: Column(
                  children: [
                    for (final e in recent)
                      ListTile(
                        dense: true,
                        leading: PetorialIconBox(_icons[e.category]!,
                            color: _colors[e.category], size: 36),
                        title: Text(
                          e.title,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${e.category.label} · ${formatDateTime(e.at)}',
                        ),
                        trailing: Text(
                          formatWon(-e.amount),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: PetColors.brown,
            fontWeight: FontWeight.w800,
            fontSize: 14,
          ),
        ),
      ],
    ),
  );
}
