import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';

/// 시뮬레이션 화면에서 쓰는 색 이름. 값은 앱 공통 디자인 토큰을 따라가요.
class PetColors {
  PetColors._();

  static const orange = AppColors.primary;
  static const orangeDeep = AppColors.primaryDark;
  static const cream = AppColors.background;
  static const brown = AppColors.textPrimary;
  static const purple = AppColors.primary;
  static const mint = AppColors.success;
  static const pink = Color(0xFFFF6F91);

  /// 게임 HUD 패널 (반투명 어두운 남색)
  static const hud = Color(0xE0221B2E);
  static const hudLine = Color(0x33FFFFFF);
}

class AppTheme {
  AppTheme._();

  /// 시뮬레이션 화면의 제목 글자
  static TextStyle display(
    double size, {
    Color color = Colors.white,
    FontWeight? weight,
  }) =>
      TextStyle(
        fontFamily: AppTextStyles.fontFamily,
        fontSize: size,
        color: color,
        fontWeight: weight ?? FontWeight.w800,
        height: 1.25,
      );
}
