import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../controller/sim_controller.dart';
import '../data/breed_profiles.dart';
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
                decoration: AppTheme.card,
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: AppColors.primaryLight,
                      backgroundImage:
                          AssetImage('assets/breeds/${s.breedId}.webp'),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.dogName, style: AppTheme.display(24, color: PetColors.brown)),
                          Text(
                            '${s.breed} · 생후 약 ${3 + s.elapsedDays ~/ 30}개월 · 체험 ${s.day}일째',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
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
              _BreedCare(c: c),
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
      decoration: AppTheme.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PetorialIconBox(stat.icon, color: stat.color, size: 34),
              const SizedBox(width: 10),
              Text(
                stat.label,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
              const Spacer(),
              Text(
                '${value.round()}',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: wc.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  w,
                  style: TextStyle(
                    color: wc,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          StatGauge(
              stat: stat,
              value: value,
              dark: false,
              height: 8,
              showIcon: false),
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
      (Icons.restaurant_rounded, '밥', '${s.meals}번'),
      (Icons.directions_walk_rounded, '산책', '${s.walks}번'),
      (Icons.waving_hand_outlined, '쓰다듬기', '${s.pets}번'),
      (Icons.water_drop_outlined, '배변 실수', '${s.accidents}번'),
      (Icons.park_outlined, '실외배변', '${s.pottyTraining.round()}점'),
      (Icons.layers_outlined, '패드 훈련', '${s.padSkill.round()}점'),
    ];
    return Row(
      children: [
        for (final (e, l, v) in items)
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 3),
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: AppTheme.card,
              child: Column(
                children: [
                  Icon(e, size: 21, color: PetColors.orange),
                  const SizedBox(height: 4),
                  Text(v, style: const TextStyle(fontWeight: FontWeight.w800)),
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

/// 견종 능력치와 키우기 상태: 신뢰도·불안·비만도, 마지막 빗질·산책·두뇌 놀이
class _BreedCare extends StatelessWidget {
  const _BreedCare({required this.c});
  final SimController c;

  String _ago(DateTime? t) {
    if (t == null) return '기록 없음';
    final h = c.s.simNow.difference(t).inHours;
    if (h < 1) return '방금';
    if (h < 24) return '$h시간 전';
    return '${h ~/ 24}일 전';
  }

  @override
  Widget build(BuildContext context) {
    final s = c.s, tr = c.traits.values, p = c.profile;
    final mix = s.breedId == 'mix';
    Widget bar(String label, double v, Color color, String note) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
              const Spacer(),
              Text(
                '${v.round()}',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: v / 100,
              minHeight: 8,
              color: color,
              backgroundColor: Colors.black12,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            note,
            style: const TextStyle(fontSize: 11.5, color: Colors.black54),
          ),
        ],
      ),
    );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '🐾 ${s.breed} 키우기',
            style: AppTheme.display(17, color: PetColors.brown),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var i = 0; i < traitNames.length; i++)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: PetColors.tile,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${traitNames[i].$1} ${traitNames[i].$2} ${'●' * tr[i]}${'○' * (5 - tr[i])}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          if (mix) ...[
            const SizedBox(height: 8),
            Text(
              s.personaShown && s.mixPersona >= 0
                  ? '${mixPersonas[s.mixPersona].$1} 숨은 성격: ${mixPersonas[s.mixPersona].$2} — ${mixPersonas[s.mixPersona].$3}'
                  : '🔒 숨은 성격: 신뢰도가 60을 넘으면 알 수 있어요',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 12),
          bar(
            '🤝 신뢰도',
            s.trust,
            const Color(0xFF6CCB6F),
            '바르게 대처하면 오르고, 혼내면 떨어져요. 높을수록 말썽이 줄어요.',
          ),
          bar(
            '😰 불안',
            s.anxiety,
            const Color(0xff5382c9),
            '혼내거나 오래 혼자 두면 올라가요. 높으면 말썽이 늘어요.',
          ),
          bar(
            '⚖️ 비만도',
            s.obesity,
            const Color(0xFFF5A54A),
            s.breedId == 'dachshund' || s.breedId == 'corgi'
                ? '간식이 많으면 올라가요. 허리가 긴 견종이라 디스크 위험이 함께 커져요!'
                : '간식·과식으로 오르고 산책으로 내려가요. 50을 넘으면 건강이 떨어져요.',
          ),
          Text(
            '🪮 빗질 ${_ago(s.lastBrush)} · 🦮 산책 ${_ago(s.lastWalk)} · 🧩 두뇌 놀이 ${_ago(s.lastBrainPlay)} · 🏠 혼자 있은 지 ${c.aloneHours.round()}시간',
            style: const TextStyle(fontSize: 12, height: 1.5),
          ),
          const SizedBox(height: 10),
          Text(
            '✅ ${p.good.join(' · ')}',
            style: const TextStyle(fontSize: 12, height: 1.45),
          ),
          const SizedBox(height: 4),
          Text(
            '❌ ${p.bad.join(' · ')}',
            style: const TextStyle(
              fontSize: 12,
              height: 1.45,
              color: Colors.black54,
            ),
          ),
        ],
      ),
    );
  }
}
