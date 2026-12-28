import 'dart:math';

import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../controller/sim_controller.dart';
import '../util/josa.dart';

/// 입양 준비도: 체험 결과를 점수로 보여 줌
class ReadinessScreen extends StatelessWidget {
  const ReadinessScreen({super.key, required this.c});
  final SimController c;

  static const _icons = {
    '🍖': Icons.rice_bowl_outlined,
    '⚠️': Icons.bolt_rounded,
    '🦮': Icons.directions_walk_rounded,
    '💗': Icons.favorite_border_rounded,
    '💰': Icons.account_balance_wallet_outlined,
    '📅': Icons.event_available_outlined,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('입양 준비도')),
      body: ListenableBuilder(
        listenable: c,
        builder: (context, _) {
          final r = c.readiness;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 26,
                  horizontal: 20,
                ),
                decoration: AppTheme.card,
                child: Column(
                  children: [
                    SizedBox(
                      width: 180,
                      height: 180,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: r.total / 100),
                        duration: const Duration(milliseconds: 900),
                        curve: Curves.easeOutCubic,
                        builder: (context, v, _) => CustomPaint(
                          painter: _RingPainter(v),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  '준비도',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: Colors.black54,
                                  ),
                                ),
                                Text(
                                  '${(v * 100).round()}%',
                                  style: AppTheme.display(
                                    44,
                                    color: PetColors.brown,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      r.headline,
                      textAlign: TextAlign.center,
                      style: AppTheme.display(20, color: PetColors.brown),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${josa(c.s.dogName, '과', '와')} 함께한 ${c.s.day}일의 기록으로 계산했어요',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              for (final p in r.parts)
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: AppTheme.card,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          PetorialIconBox(
                              _icons[p.emoji] ?? Icons.pets_rounded,
                              size: 34),
                          const SizedBox(width: 10),
                          Text(
                            p.label,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${(p.score * p.weight).round()} / ${p.weight}점',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: p.score,
                          minHeight: 9,
                          backgroundColor: AppColors.track,
                          color: p.score >= 0.7
                              ? PetColors.mint
                              : (p.score >= 0.4
                                    ? PetColors.orange
                                    : Colors.redAccent),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        p.tip,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: Colors.black54,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 6),
              const Text(
                '입양 준비도는 체험 결과를 돌아보기 위한 참고 점수예요. 실제 입양 전에는 가족과 생활 패턴, 비용, 15년 이상의 책임을 함께 이야기해 보세요.',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.black45,
                  height: 1.5,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.v);
  final double v;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final stroke = size.width * 0.1;
    final r = rect.deflate(stroke / 2);
    canvas.drawArc(
      r,
      0,
      2 * pi,
      false,
      Paint()
        ..color = AppColors.track
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );
    canvas.drawArc(
      r,
      -pi / 2,
      2 * pi * v,
      false,
      Paint()
        ..color = PetColors.orange
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.v != v;
}
