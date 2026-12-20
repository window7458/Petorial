import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';

enum PetorialBadgeTone { brand, success, warning, error, neutral }

/// 작은 라벨 (예: '대표', '완료', 'D-3', '진행 중')
class PetorialBadge extends StatelessWidget {
  const PetorialBadge(this.label,
      {super.key, this.tone = PetorialBadgeTone.brand});

  final String label;
  final PetorialBadgeTone tone;

  Color get _color => switch (tone) {
        PetorialBadgeTone.brand => AppColors.primary,
        PetorialBadgeTone.success => AppColors.success,
        PetorialBadgeTone.warning => AppColors.warning,
        PetorialBadgeTone.error => AppColors.error,
        PetorialBadgeTone.neutral => AppColors.textSecondary,
      };

  @override
  Widget build(BuildContext context) {
    final c = _color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: c.withOpacity(0.12),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(label,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c)),
    );
  }
}
