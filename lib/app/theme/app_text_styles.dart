import 'package:flutter/material.dart';

import 'app_colors.dart';

/// 디자인 토큰: 글자 (Pretendard)
class AppTextStyles {
  AppTextStyles._();

  static const fontFamily = 'Pretendard';

  static const largeTitle = TextStyle(
      fontSize: 24,
      fontWeight: FontWeight.w800,
      letterSpacing: -1.1,
      color: AppColors.textPrimary,
      height: 1.3);
  static const pageTitle = TextStyle(
      fontSize: 21,
      fontWeight: FontWeight.w800,
      letterSpacing: -.9,
      color: AppColors.textPrimary,
      height: 1.3);
  static const sectionTitle = TextStyle(
      fontSize: 17,
      fontWeight: FontWeight.w700,
      letterSpacing: -.65,
      color: AppColors.textPrimary,
      height: 1.35);
  static const cardTitle = TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w600,
      letterSpacing: -.45,
      color: AppColors.textPrimary,
      height: 1.4);
  static const body = TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w400,
      color: AppColors.textPrimary,
      height: 1.5);
  static const bodySecondary = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w400,
      color: AppColors.textSecondary,
      height: 1.5);
  static const caption = TextStyle(
      fontSize: 11.5,
      fontWeight: FontWeight.w500,
      color: AppColors.textSecondary,
      height: 1.4);
  static const button = TextStyle(
      fontFamily: fontFamily, fontSize: 15, fontWeight: FontWeight.w700);
}
