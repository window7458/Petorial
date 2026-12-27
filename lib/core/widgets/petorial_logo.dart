import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// 발바닥 + "Petorial" 로고 (정식 로고 이미지가 나오면 바꿔요)
class PetorialLogo extends StatelessWidget {
  const PetorialLogo({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PetorialMark(size: size),
          SizedBox(width: size * 0.2),
          Text('Petorial',
              style: TextStyle(
                  fontSize: size * 0.85,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
        ],
      );
}

class PetorialMark extends StatelessWidget {
  const PetorialMark({super.key, required this.size});
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: Transform.scale(
      scale: 1.48,
      child: Image.asset('assets/welcome/factorial.png',
          excludeFromSemantics: true, filterQuality: FilterQuality.high),
    ),
  );
}
