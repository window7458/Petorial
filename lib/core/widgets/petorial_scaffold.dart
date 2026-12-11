import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import 'notification_bell.dart';

/// 공통 앱바. [showBell]이면 오른쪽에 알림 종이 붙어요.
class PetorialAppBar extends StatelessWidget implements PreferredSizeWidget {
  const PetorialAppBar({
    super.key,
    this.title,
    this.actions = const [],
    this.showBell = false,
    this.leading,
    this.bottom,
  });

  final String? title;
  final List<Widget> actions;
  final bool showBell;
  final Widget? leading;
  final PreferredSizeWidget? bottom;

  @override
  Size get preferredSize =>
      Size.fromHeight(kToolbarHeight + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) => AppBar(
        title: title == null ? null : Text(title!),
        leading: leading,
        actions: [...actions, if (showBell) const NotificationBell()],
        bottom: bottom,
      );
}

/// 공통 화면 틀: 앱바 + 본문 + (선택) 하단 버튼 영역.
/// [scrollable]이면 본문을 좌우 20px 여백의 ListView로 감싸요.
class PetorialScaffold extends StatelessWidget {
  const PetorialScaffold({
    super.key,
    this.title,
    this.appBar,
    required this.body,
    this.actions = const [],
    this.showBell = false,
    this.bottomAction,
    this.bottomNavigationBar,
    this.scrollable = false,
    this.backgroundColor,
  });

  final String? title;

  /// 앱바를 직접 넣을 때 ([title]·[actions]는 무시돼요)
  final PreferredSizeWidget? appBar;
  final Widget body;
  final List<Widget> actions;
  final bool showBell;

  /// 화면 맨 아래 고정 버튼 (Safe Area 포함)
  final Widget? bottomAction;
  final Widget? bottomNavigationBar;
  final bool scrollable;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final bar = appBar ??
        (title == null && actions.isEmpty && !showBell
            ? null
            : PetorialAppBar(title: title, actions: actions, showBell: showBell));
    return Scaffold(
      backgroundColor: backgroundColor ?? AppColors.background,
      appBar: bar,
      body: scrollable
          ? ListView(
              padding: AppSpacing.page.copyWith(
                  top: AppSpacing.sm, bottom: AppSpacing.section),
              children: [body],
            )
          : body,
      bottomNavigationBar: bottomNavigationBar ??
          (bottomAction == null
              ? null
              : SafeArea(
                  top: false,
                  minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: bottomAction!,
                )),
    );
  }
}
