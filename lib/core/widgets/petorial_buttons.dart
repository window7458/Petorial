import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// 주요 CTA 버튼 (보라, 높이 52, 라운드 16). [loading]이면 눌리지 않아요.
class PetorialPrimaryButton extends StatelessWidget {
  const PetorialPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => FilledButton(
        onPressed: loading ? null : onPressed,
        child: _ButtonContent(
            label: label, icon: icon, loading: loading, color: Colors.white),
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
      {required this.label, this.icon, this.loading = false, this.color});

  final String label;
  final IconData? icon;
  final bool loading;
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
