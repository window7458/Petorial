import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// 진행률 막대 (0.0~1.0). 상태 게이지(배고픔·기분 등)에도 써요.
/// [label]을 주면 위에 이름과 퍼센트가 나와요.
class PetorialProgressBar extends StatelessWidget {
  const PetorialProgressBar({
    super.key,
    required this.value,
    this.label,
    this.color,
    this.height = 8,
  });

  final double value;
  final String? label;

  /// 기본 보라. 상태를 나타낼 때만 success·warning·error를 넣어요.
  final Color? color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(0.0, 1.0);
    final bar = ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: LinearProgressIndicator(
        value: v,
        minHeight: height,
        color: color ?? AppColors.primary,
        backgroundColor: AppColors.primaryLight,
      ),
    );
    if (label == null) return bar;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Expanded(child: Text(label!, style: Theme.of(context).textTheme.bodySmall)),
          Text('${(v * 100).round()}%',
              style: Theme.of(context).textTheme.bodySmall),
        ]),
        const SizedBox(height: 4),
        bar,
      ],
    );
  }
}
