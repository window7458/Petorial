import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';

/// 둘~넷 중 하나를 고르는 전환 버튼 (홈 위쪽 "가상 양육 / 우리 집"과 같은 모양)
class PetorialSegmented<T> extends StatelessWidget {
  const PetorialSegmented({
    super.key,
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onChanged,
    this.keyOf,
  });

  final List<T> values;
  final T? selected;
  final String Function(T) labelOf;
  final ValueChanged<T> onChanged;

  /// 칸마다 붙일 키 (테스트용)
  final Key Function(T)? keyOf;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
            color: AppColors.track, borderRadius: BorderRadius.circular(40)),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Row(children: [for (final v in values) _item(context, v)]),
        ),
      );

  Widget _item(BuildContext context, T v) {
    final on = v == selected;
    return Expanded(
      child: Semantics(
        selected: on,
        button: true,
        child: GestureDetector(
          key: keyOf?.call(v),
          behavior: HitTestBehavior.opaque,
          onTap: () => onChanged(v),
          child: AnimatedContainer(
            duration:
                AppDurations.of(context, const Duration(milliseconds: 190)),
            curve: Curves.easeOut,
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? AppColors.surface : Colors.transparent,
              borderRadius: BorderRadius.circular(32),
              boxShadow: on
                  ? const [
                      BoxShadow(
                          color: Color(0x14000000),
                          blurRadius: 6,
                          offset: Offset(0, 2))
                    ]
                  : null,
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(labelOf(v),
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: on
                          ? AppColors.textPrimary
                          : AppColors.textSecondary)),
            ),
          ),
        ),
      ),
    );
  }
}

/// 켜고 끄는 토글. [onChanged]가 null이면 흐리게 보이고 눌리지 않아요.
class PetorialSwitch extends StatelessWidget {
  const PetorialSwitch(
      {super.key, required this.value, required this.onChanged, this.label});

  final bool value;
  final ValueChanged<bool>? onChanged;

  /// 화면 읽기용 이름
  final String? label;

  @override
  Widget build(BuildContext context) {
    final d = AppDurations.of(context, const Duration(milliseconds: 190));
    return Semantics(
      toggled: value,
      enabled: onChanged != null,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: SizedBox(
          width: 56,
          height: AppSpacing.minTouch,
          child: Center(
            child: AnimatedOpacity(
              duration: d,
              opacity: onChanged == null ? .4 : 1,
              child: AnimatedContainer(
                duration: d,
                curve: Curves.easeOut,
                width: 44,
                height: 27,
                padding: const EdgeInsets.all(3.5),
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                decoration: BoxDecoration(
                  color: value ? AppColors.primary : AppColors.trackDark,
                  borderRadius: BorderRadius.circular(32),
                ),
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                          color: Color(0x26000000),
                          blurRadius: 4,
                          offset: Offset(0, 1))
                    ],
                  ),
                  child: SizedBox.square(dimension: 24),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 제목 + 설명 + 토글 한 줄. 줄 어디를 눌러도 바뀌어요.
class PetorialSwitchTile extends StatelessWidget {
  const PetorialSwitchTile({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.icon,
    this.iconColor,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Color? iconColor;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return MergeSemantics(
      child: InkWell(
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: Padding(
          padding: padding,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Row(children: [
              if (icon != null) ...[
                PetorialIconBox(icon!, color: iconColor),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: t.titleMedium),
                      if (subtitle != null) Text(subtitle!, style: t.bodySmall),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              PetorialSwitch(value: value, onChanged: onChanged),
            ]),
          ),
        ),
      ),
    );
  }
}

/// 동그란 체크 + 글. 체크하면 줄이 그어져요 ("오늘 할 일"과 같은 모양).
class PetorialCheckTile extends StatelessWidget {
  const PetorialCheckTile({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Semantics(
      checked: value,
      child: InkWell(
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 13, 16, 13),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                  value ? Icons.check_circle_rounded : Icons.circle_outlined,
                  size: 21,
                  color: value ? AppColors.primary : AppColors.trackDark),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: t.titleMedium!.copyWith(
                            color: value ? AppColors.textSecondary : null,
                            decoration:
                                value ? TextDecoration.lineThrough : null)),
                    if (subtitle != null)
                      Text(subtitle!, style: t.bodyMedium),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 연한 바탕의 둥근 아이콘 상자 (미션·메뉴 목록 앞에 붙어요)
class PetorialIconBox extends StatelessWidget {
  const PetorialIconBox(this.icon, {super.key, this.color, this.size = 35});
  final IconData icon;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.primary;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
          color: c.withAlpha(28),
          borderRadius: BorderRadius.circular(size * .34)),
      child: Icon(icon, color: c, size: size * .54),
    );
  }
}

/// 카드 안 항목 사이에 얇은 선을 넣어 줘요
List<Widget> withDividers(List<Widget> items, {double indent = 16}) => [
      for (final (i, w) in items.indexed) ...[
        if (i > 0) Divider(height: 1, indent: indent, endIndent: 16),
        w,
      ],
    ];
