import 'package:flutter/material.dart';

/// 펫토리얼 디자인 토큰: 색상. 화면에서 새 색을 만들지 말고 여기 값만 써요.
///
/// - 브랜드·CTA·선택된 탭: [primary] 보라 (모든 모드 공통)
/// - 입양 전 모드 보조색: [peach]
/// - 입양 후 모드 보조색: [mint]
/// - 초록·주황·빨강은 상태 표시에만 써요.
class AppColors {
  AppColors._();

  static const primary = Color(0xFF9068E8);
  static const primaryDark = Color(0xFF714BC8);
  static const primaryLight = Color(0xFFEEE7FF);

  static const background = Color(0xFFFFFCF8);
  static const surface = Color(0xFFFFFFFF);

  static const peach = Color(0xFFFFD9B8);
  static const mint = Color(0xFFBDEBD1);

  static const textPrimary = Color(0xFF29243A);
  static const textSecondary = Color(0xFF817B8E);
  static const border = Color(0xFFEAE5EF);

  static const success = Color(0xFF58B98A);
  static const warning = Color(0xFFE8A451);
  static const error = Color(0xFFE77D83);
}
