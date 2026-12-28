import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// 하나만 고르는 칩 묶음. enum 선택지에 써요.
///
/// ```dart
/// OptionChips<HousingType>(
///   values: HousingType.values,
///   selected: housing,
///   labelOf: (v) => v.label,
///   onSelected: (v) => setState(() => housing = v),
/// )
/// ```
class OptionChips<T> extends StatelessWidget {
  const OptionChips({
    super.key,
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onSelected,
  });

  final List<T> values;
  final T? selected;
  final String Function(T) labelOf;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final v in values)
          ChoiceChip(
            label: Text(labelOf(v),
                style: TextStyle(
                    fontWeight:
                        v == selected ? FontWeight.w700 : FontWeight.w500,
                    color: v == selected ? AppColors.primaryDark : null)),
            selected: v == selected,
            showCheckmark: false,
            onSelected: (_) => onSelected(v),
          ),
      ],
    );
  }
}

/// 폼 항목 제목 + 입력 위젯
class FormFieldBlock extends StatelessWidget {
  const FormFieldBlock({super.key, required this.label, required this.child, this.hint});

  final String label;
  final String? hint;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: Theme.of(context)
                  .textTheme
                  .labelLarge
                  ?.copyWith(fontSize: 15)),
          if (hint != null) ...[
            const SizedBox(height: 2),
            Text(hint!, style: Theme.of(context).textTheme.bodySmall),
          ],
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}
