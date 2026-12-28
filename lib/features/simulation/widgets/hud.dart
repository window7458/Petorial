import 'package:flutter/material.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../models/stat.dart';

/// 3D 화면 위에 올리는 흰 패널. 웹에서 iframe 이 클릭을 가로채지 않도록 PointerInterceptor 로 감쌈.
class HudPanel extends StatelessWidget {
  const HudPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(12),
    this.radius = 18,
  });
  final Widget child;
  final EdgeInsets padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return PointerInterceptor(
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: PetColors.hud,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: PetColors.hudLine),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1f000000),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: child,
      ),
    );
  }
}

/// 좌상단 현재 활동 배너 (참고 게임의 "스킨쉽", "산책" 라벨 느낌)
class ActivityBanner extends StatelessWidget {
  const ActivityBanner({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return HudPanel(
      padding: const EdgeInsets.fromLTRB(6, 6, 16, 6),
      radius: 30,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [PetColors.orange, PetColors.orangeDeep],
              ),
            ),
            child: Icon(icon, size: 21, color: Colors.white),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.display(17, color: PetColors.brown),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 작은 알약형 정보 칩 (지갑, 배속)
class HudChip extends StatelessWidget {
  const HudChip({
    super.key,
    required this.label,
    this.icon,
    this.onTap,
    this.color = PetColors.brown,
  });
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return PointerInterceptor(
      child: Material(
        color: PetColors.hud,
        shape: const StadiumBorder(side: BorderSide(color: PetColors.hudLine)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 16, color: color),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 둥근 아이콘 버튼 (메뉴 등)
class HudIconButton extends StatelessWidget {
  const HudIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.badge = false,
  });
  final IconData icon;
  final VoidCallback onTap;
  final bool badge;

  @override
  Widget build(BuildContext context) {
    return PointerInterceptor(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: PetColors.hud,
            shape: const CircleBorder(
              side: BorderSide(color: PetColors.hudLine),
            ),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: SizedBox(
                width: 40,
                height: 40,
                child: Icon(icon, color: PetColors.brown, size: 21),
              ),
            ),
          ),
          if (badge)
            const Positioned(
              right: 1,
              top: 1,
              child: CircleAvatar(radius: 5, backgroundColor: PetColors.pink),
            ),
        ],
      ),
    );
  }
}

/// 하트 5개로 친밀도 표시
class BondHearts extends StatelessWidget {
  const BondHearts({super.key, required this.bond, this.size = 15});
  final double bond;
  final double size;

  @override
  Widget build(BuildContext context) {
    final v = bond / 20; // 0~5
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 5; i++)
          Padding(
            padding: const EdgeInsets.only(right: 1),
            child: Icon(
              v >= i + 1
                  ? Icons.favorite
                  : v >= i + 0.5
                      ? Icons.favorite
                      : Icons.favorite_border,
              size: size,
              color: v >= i + 1
                  ? PetColors.pink
                  : v >= i + 0.5
                      ? PetColors.pink.withOpacity(0.5)
                      : Colors.black26,
            ),
          ),
      ],
    );
  }
}

/// 상태 게이지 한 줄
class StatGauge extends StatelessWidget {
  const StatGauge({
    super.key,
    required this.stat,
    required this.value,
    this.dark = true,
    this.height = 8,
    this.showIcon = true,
  });
  final Stat stat;
  final double value;
  final bool dark, showIcon;
  final double height;

  @override
  Widget build(BuildContext context) {
    final bad = stat.higherIsWorse ? value >= 80 : value < 25;
    return Row(
      children: [
        if (showIcon)
          SizedBox(
            width: 22,
            child: Align(
                alignment: Alignment.centerLeft,
                child: Icon(stat.icon, size: 15, color: stat.color)),
          ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(height),
            child: Stack(
              children: [
                Container(
                  height: height,
                  color: dark ? Colors.white12 : AppColors.track,
                ),
                AnimatedFractionallySizedBox(
                  duration: const Duration(milliseconds: 400),
                  widthFactor: (value / 100).clamp(0.0, 1.0),
                  child: Container(
                    height: height,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          stat.color.withOpacity(0.75),
                          bad ? const Color(0xFFFF5A5A) : stat.color,
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
