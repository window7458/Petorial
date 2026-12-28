import 'package:flutter/material.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../controller/sim_controller.dart';
import '../data/sim_events.dart';
import '../models/expense.dart';
import '../models/stat.dart';

/// 돌발 이벤트 카드: 선택지 → 결과·배운 점.
class EventOverlay extends StatelessWidget {
  const EventOverlay({super.key, required this.c});
  final SimController c;

  @override
  Widget build(BuildContext context) {
    final e = c.pendingEvent!;
    final chosen = c.chosen;
    return PointerInterceptor(
      child: Container(
        color: Colors.black54,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(18),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: TweenAnimationBuilder<double>(
            key: ValueKey('${e.id}-${chosen != null}'),
            tween: Tween(begin: 0.9, end: 1),
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutBack,
            builder: (context, t, child) =>
                Transform.scale(scale: t, child: child),
            child: Material(
              color: PetColors.cream,
              borderRadius: BorderRadius.circular(26),
              clipBehavior: Clip.antiAlias,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: chosen == null
                              ? [const Color(0xFFFF8A5C), PetColors.orange]
                              : chosen.correct
                              ? [PetColors.mint, const Color(0xFF6FD3B8)]
                              : [
                                  const Color(0xff77777f),
                                  const Color(0xff9c9ca4),
                                ],
                        ),
                      ),
                      child: Row(
                        children: [
                          Text(
                            chosen == null
                                ? e.emoji
                                : (chosen.correct ? '👍' : '🤔'),
                            style: const TextStyle(fontSize: 36),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  chosen == null
                                      ? (e.walk ? '산책 중 돌발 상황!' : '돌발 상황!')
                                      : (chosen.correct
                                            ? '좋은 대처예요'
                                            : '다시 생각해 봐요'),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(e.title, style: AppTheme.display(21)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                      child: chosen == null ? _choices(e) : _result(e, chosen),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _choices(SimEvent e) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          e.body,
          style: const TextStyle(
            fontSize: 15,
            height: 1.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 14),
        for (final ch in e.choices)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _ChoiceButton(
              label: ch.label,
              cost: ch.cost,
              onTap: () => c.resolveEvent(ch),
            ),
          ),
      ],
    );
  }

  Widget _result(SimEvent e, EventChoice chosen) {
    final deltas = chosen.delta.entries
        .where((d) => d.key != Stat.bladder && d.value.abs() >= 1)
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          chosen.result,
          style: const TextStyle(
            fontSize: 15,
            height: 1.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (deltas.isNotEmpty || chosen.cost > 0) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final d in deltas)
                _Pill(
                  '${d.key.emoji} ${d.key.label} ${d.value > 0 ? '+' : ''}${d.value.round()}',
                  d.value > 0
                      ? const Color(0xFFDDF5E6)
                      : const Color(0xFFFFE1DC),
                ),
              if (chosen.cost > 0)
                _Pill('💸 ${formatWon(-chosen.cost)}', const Color(0xFFFFF0C2)),
            ],
          ),
        ],
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: PetColors.tile,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '💡 알아 두면 좋아요',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  color: PetColors.orangeDeep,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                e.lesson,
                style: const TextStyle(fontSize: 13.5, height: 1.55),
              ),
              if (e.medical) ...[
                const SizedBox(height: 8),
                const Text(
                  '※ 일반 정보이며 진단이 아니에요. 이상 증상이 있으면 꼭 동물병원에 방문하세요.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Colors.black54,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: PetColors.orange,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(19),
            ),
          ),
          onPressed: c.dismissEvent,
          child: Text('알겠어요', style: AppTheme.display(17)),
        ),
      ],
    );
  }
}

class _ChoiceButton extends StatelessWidget {
  const _ChoiceButton({
    required this.label,
    required this.cost,
    required this.onTap,
  });
  final String label;
  final int cost;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border, width: 1.5),
          ),
          child: Row(
            children: [
              const Icon(Icons.pets, size: 16, color: PetColors.orange),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.text, this.color);
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
    ),
  );
}
