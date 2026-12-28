import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import 'petorial_controls.dart';

/// 기본 카드 (라운드 20, 흰 바탕, 아주 약한 그림자). [onTap]이 있으면 눌려요.
class PetorialCard extends StatelessWidget {
  const PetorialCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = AppSpacing.cardPadding,
    this.color,
    this.selected = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? color;

  /// 선택된 카드는 주황 테두리
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color ?? AppColors.surface,
        borderRadius: AppRadius.card,
        border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.5 : 1),
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.card,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// 아이콘 + 제목 + 설명 + 화살표 한 줄 (설정·메뉴 목록)
class MenuTile extends StatelessWidget {
  const MenuTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
    this.trailing,
    this.destructive = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final color = destructive ? AppColors.error : AppColors.primary;
    return ListTile(
      onTap: onTap,
      minTileHeight: 62,
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      leading: PetorialIconBox(icon, color: color),
      horizontalTitleGap: 12,
      title: Text(title,
          style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: destructive ? AppColors.error : AppColors.textPrimary)),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: trailing ??
          (onTap == null
              ? null
              : const Icon(Icons.chevron_right_rounded,
                  color: AppColors.textSecondary)),
    );
  }
}
