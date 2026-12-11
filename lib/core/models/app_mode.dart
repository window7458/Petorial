import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// 앱 모드. 하단 탭과 테마 색이 모드에 따라 바뀌어요.
enum AppMode {
  /// 입양 전 시뮬레이션 (A 담당)
  preAdoption,

  /// 입양 후 튜토리얼 & 관리 (C 담당)
  postAdoption;

  String get label => switch (this) {
        AppMode.preAdoption => '입양 전',
        AppMode.postAdoption => '입양 후',
      };

  String get title => switch (this) {
        AppMode.preAdoption => '아직 입양 전이에요',
        AppMode.postAdoption => '이미 입양했어요',
      };

  String get description => switch (this) {
        AppMode.preAdoption => '가상 강아지를 키우며 입양을 미리 체험해요',
        AppMode.postAdoption => '우리 아이와 함께하는 생활을 단계별로 배워요',
      };

  /// 모드 보조색 (입양 전 피치, 입양 후 민트). 브랜드·CTA 색은 모두 보라예요.
  Color get accent => switch (this) {
        AppMode.preAdoption => AppColors.peach,
        AppMode.postAdoption => AppColors.mint,
      };

  /// 마지막 공통 탭 이름
  String get myTabLabel => switch (this) {
        AppMode.preAdoption => '마이',
        AppMode.postAdoption => '마이펫',
      };

  String get myTabPath => switch (this) {
        AppMode.preAdoption => '/pre/my',
        AppMode.postAdoption => '/post/my',
      };

  IconData get icon => switch (this) {
        AppMode.preAdoption => Icons.sports_esports_rounded,
        AppMode.postAdoption => Icons.menu_book_rounded,
      };

  /// 모드의 첫 화면 경로
  String get homePath => switch (this) {
        AppMode.preAdoption => '/pre/home',
        AppMode.postAdoption => '/post/home',
      };

  static AppMode? fromName(String? name) {
    for (final m in AppMode.values) {
      if (m.name == name) return m;
    }
    return null;
  }
}
