import 'package:flutter/material.dart';

/// 시·도 → 시·군·구 고르기
class RegionPicker extends StatelessWidget {
  const RegionPicker({
    super.key,
    required this.regions,
    required this.sido,
    required this.sigungu,
    required this.onChanged,
  });

  final Map<String, List<String>> regions;
  final String? sido, sigungu;
  final void Function(String? sido, String? sigungu) onChanged;

  @override
  Widget build(BuildContext context) {
    final gus = regions[sido] ?? const <String>[];
    return Row(children: [
      Expanded(
        child: DropdownButtonFormField<String>(
          key: ValueKey('sido-$sido'),
          value: regions.containsKey(sido) ? sido : null,
          isExpanded: true,
          hint: const Text('시·도'),
          items: [
            for (final r in regions.keys)
              DropdownMenuItem(
                  value: r, child: Text(r, overflow: TextOverflow.ellipsis)),
          ],
          onChanged: (v) => onChanged(v, null),
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: DropdownButtonFormField<String?>(
          key: ValueKey('gu-$sido-$sigungu'),
          value: gus.contains(sigungu) ? sigungu : null,
          isExpanded: true,
          items: [
            const DropdownMenuItem(child: Text('전체')),
            for (final g in gus)
              DropdownMenuItem(
                  value: g, child: Text(g, overflow: TextOverflow.ellipsis)),
          ],
          onChanged: sido == null ? null : (v) => onChanged(sido, v),
        ),
      ),
    ]);
  }
}
