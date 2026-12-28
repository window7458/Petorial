import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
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

  /// 3D 화면 위 패널 (우리 집 화면의 버튼 줄과 같은 흰색)
  static const hud = Color(0xf5ffffff);
  static const hudLine = Color(0x14000000);

  /// 3D 화면 위 안내 말 (어디서나 읽히게 어두운 바탕)
  static const toast = Color(0xD9202022);

  /// 흰 화면 위 연한 칸
  static const tile = AppColors.field;
}

class AppTheme {
  AppTheme._();

  /// 흰 바탕 카드 (PetorialCard와 같은 모양)
  static final card = BoxDecoration(
    color: AppColors.surface,
    borderRadius: AppRadius.card,
    border: Border.all(color: AppColors.border),
  );

  /// 시뮬레이션 화면의 제목 글자
  static TextStyle display(
    double size, {
    Color color = Colors.white,
    FontWeight? weight,
  }) =>
      TextStyle(
        fontFamily: AppTextStyles.fontFamily,
        // 폰 화면에 맞게 큰 제목일수록 조금 더 줄여요
        fontSize: size <= 14 ? size : 14 + (size - 14) * .72,
        color: color,
        fontWeight: weight ?? FontWeight.w800,
        height: 1.25,
      );
}
