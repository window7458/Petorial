import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// 주요 CTA 버튼 (주황, 높이 54, 라운드 19). [loading]이면 눌리지 않아요.
class PetorialPrimaryButton extends StatelessWidget {
  const PetorialPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon,
    this.arrow = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  /// 다음 단계로 넘어가는 버튼이면 오른쪽에 화살표를 붙여요
  final bool arrow;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => FilledButton(
        onPressed: loading ? null : onPressed,
        child: _ButtonContent(
            label: label,
            icon: icon,
            arrow: arrow,
            loading: loading,
            color: Colors.white),
      );
}

/// 보조 버튼 (테두리). [destructive]면 빨간 글자.
class PetorialSecondaryButton extends StatelessWidget {
  const PetorialSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.destructive = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool destructive;

  @override
  Widget build(BuildContext context) => OutlinedButton(
        onPressed: onPressed,
        style: destructive
            ? OutlinedButton.styleFrom(foregroundColor: AppColors.error)
            : null,
        child: _ButtonContent(label: label, icon: icon),
      );
}

class _ButtonContent extends StatelessWidget {
  const _ButtonContent(
      {required this.label, this.icon, this.arrow = false, this.loading = false, this.color});

  final String label;
  final IconData? icon;
  final bool arrow, loading;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(strokeWidth: 2.4, color: color),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
        Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
        if (arrow) ...[
          const SizedBox(width: 9),
          const Icon(Icons.arrow_forward_rounded, size: 19),
        ],
      ],
    );
  }
}

/// 화면 맨 아래 고정 버튼 영역 (Safe Area 포함)
class BottomActionBar extends StatelessWidget {
  const BottomActionBar({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: child,
      );
}
