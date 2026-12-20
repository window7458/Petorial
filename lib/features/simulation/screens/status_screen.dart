import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../controller/sim_controller.dart';
import '../models/stat.dart';
import '../widgets/hud.dart';

/// 상태 정보: 수치별 상태와 돌봄 팁
class StatusScreen extends StatelessWidget {
  const StatusScreen({super.key, required this.c});
  final SimController c;

  static const _tips = {
    Stat.fullness: '퍼피는 하루 3~4번, 성견은 2번 나눠 주는 게 좋아요.',
    Stat.happiness: '놀이와 산책이 부족하면 문제행동(짖음·물어뜯기)이 생겨요.',
    Stat.cleanliness: '빗질은 자주, 목욕은 2~4주 간격이 적당해요.',
    Stat.energy: '강아지는 하루 12~14시간 이상 자요. 푹 쉬게 해 주세요.',
    Stat.bladder: '산책이나 배변 패드로 해결해요. 오래 참게 하면 실수를 해요.',
    Stat.health: '배고픔·더러움·스트레스가 오래가면 건강이 나빠져요.',
    Stat.bond: '쓰다듬기, 놀이, 빗질로 친해질 수 있어요.',
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('상태 정보')),
      body: ListenableBuilder(
        listenable: c,
        builder: (context, _) {
          final s = c.s;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFFC37A), PetColors.orange],
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 30,
                      backgroundColor: Colors.white,
                      child: Text('🐕', style: TextStyle(fontSize: 32)),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.dogName, style: AppTheme.display(24)),
                          Text(
                            '${s.breed} · 생후 약 ${3 + s.elapsedDays ~/ 30}개월 · 체험 ${s.day}일째',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                          BondHearts(bond: s.stats[Stat.bond], size: 18),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              for (final st in Stat.values)
                _StatRow(stat: st, value: s.stats[st], tip: _tips[st]!),
              const SizedBox(height: 8),
              _Facts(c: c),
            ],
          );
        },
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({required this.stat, required this.value, required this.tip});
  final Stat stat;
  final double value;
  final String tip;

  String get _word {
    final v = stat.higherIsWorse ? 100 - value : value;
    if (v >= 75) return '좋음';
    if (v >= 45) return '보통';
    if (v >= 25) return '주의';
    return '위험';
  }

  @override
  Widget build(BuildContext context) {
    final w = _word;
    final wc = switch (w) {
      '좋음' => PetColors.mint,
      '보통' => PetColors.orange,
      '주의' => const Color(0xFFE5A100),
      _ => Colors.redAccent,
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '${stat.emoji}  ${stat.label}',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                ),
              ),
              const Spacer(),
              Text(
                '${value.round()}',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: wc.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  w,
                  style: TextStyle(
                    color: wc,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          StatGauge(stat: stat, value: value, dark: false, height: 10),
          const SizedBox(height: 6),
          Text(
            tip,
            style: const TextStyle(
              fontSize: 12.5,
              color: Colors.black54,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _Facts extends StatelessWidget {
  const _Facts({required this.c});
  final SimController c;

  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final items = [
      ('🍖', '밥', '${s.meals}번'),
      ('🦮', '산책', '${s.walks}번'),
      ('🤚', '쓰다듬기', '${s.pets}번'),
      ('💦', '배변 실수', '${s.accidents}번'),
      ('🚽', '실외배변', '${s.pottyTraining.round()}점'),
    ];
    return Row(
      children: [
        for (final (e, l, v) in items)
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 3),
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Text(e, style: const TextStyle(fontSize: 20)),
                  const SizedBox(height: 4),
                  Text(v, style: const TextStyle(fontWeight: FontWeight.w900)),
                  Text(
                    l,
                    style: const TextStyle(fontSize: 11, color: Colors.black54),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
