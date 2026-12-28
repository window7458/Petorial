import 'package:flutter/widgets.dart';

/// 디자인 토큰: 간격 (기본 단위 4px)
class AppSpacing {
  AppSpacing._();

  static const double unit = 4;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double section = 24;
  static const double xxl = 32;

  /// 화면 좌우 여백 20
  static const double pageHorizontal = 20;
  static const page = EdgeInsets.symmetric(horizontal: pageHorizontal);

  /// 카드 안쪽 여백 16~20
  static const cardPadding = EdgeInsets.all(lg);

  /// 카드 사이 간격 12~16
  static const double cardGap = 12;

  static const double buttonHeight = 50;
  static const double minTouch = 48;
}

/// 디자인 토큰: 모서리
class AppRadius {
  AppRadius._();

  static const double small = 10;
  static const double medium = 16;
  static const double large = 24;
  static const double pill = 999;

  /// 기본 카드 20, 주요 버튼 19
  static const double cardValue = 20;
  static final card = BorderRadius.circular(cardValue);
  static final button = BorderRadius.circular(19);
  static final input = BorderRadius.circular(medium);
  static const sheet = BorderRadius.vertical(top: Radius.circular(large));
}

/// 디자인 토큰: 애니메이션 길이
class AppDurations {
  AppDurations._();

  static const tap = Duration(milliseconds: 150);
  static const transition = Duration(milliseconds: 250);
  static const modal = Duration(milliseconds: 250);
  static const reward = Duration(milliseconds: 650);

  /// 시스템의 "동작 줄이기" 설정이 켜져 있으면 0으로 바꿔요.
  static Duration of(BuildContext context, Duration d) =>
      MediaQuery.maybeDisableAnimationsOf(context) == true ? Duration.zero : d;
}

/// 디자인 토큰: 그림자 (아주 약하게만)
class AppShadows {
  AppShadows._();

  static const soft = [
    BoxShadow(color: Color(0x0F29243A), blurRadius: 16, offset: Offset(0, 4)),
  ];
}
