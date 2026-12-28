import 'package:flutter/material.dart';

/// 펫토리얼 디자인 토큰: 색상. 화면에서 새 색을 만들지 말고 여기 값만 써요.
///
/// - 브랜드·CTA·선택된 탭: [primary] 주황 (모든 모드 공통)
/// - 입양 전 모드 보조색: [peach]
/// - 입양 후 모드 보조색: [mint]
/// - 초록·주황·빨강은 상태 표시에만 써요.
class AppColors {
  AppColors._();

  static const primary = Color(0xffff572b);
  static const primaryDark = Color(0xffb53511);
  static const primaryLight = Color(0xffffeee9);

  static const background = Color(0xffffffff);
  static const surface = Color(0xFFFFFFFF);

  static const peach = Color(0xFFFFD9B8);
  static const mint = Color(0xFFBDEBD1);

  static const textPrimary = Color(0xff161618);
  static const textSecondary = Color(0xff69696e);
  static const border = Color(0xffefeff1);

  /// 입력칸·연한 바탕, 전환 버튼과 막대의 빈 부분, 꺼진 토글
  static const field = Color(0xfff4f4f6);
  static const track = Color(0xffefeff1);
  static const trackDark = Color(0xffc9c9cf);

  static const success = Color(0xFF58B98A);
  static const warning = Color(0xFFE8A451);
  static const error = Color(0xFFE77D83);
}
