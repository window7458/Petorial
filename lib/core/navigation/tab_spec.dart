import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// 하단 탭 한 칸. A(simulation_tabs.dart)·C(tutorial_tabs.dart)가
/// 자기 탭 목록을 이 형태로 넘기면 공통 셸이 하단 내비게이션을 만들어요.
class TabSpec {
  const TabSpec({
    required this.path,
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.builder,
    this.routes = const [],
  });

  /// 탭 경로. 예: '/pre/home'
  final String path;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final WidgetBuilder builder;

  /// 이 탭 안에서 들어가는 하위 화면.
  /// 예: GoRoute(path: 'event/:id', builder: ...) → '/pre/home/event/3'
  final List<RouteBase> routes;
}
