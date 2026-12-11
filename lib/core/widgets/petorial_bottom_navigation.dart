import 'package:flutter/material.dart';

/// 하단 탭 한 칸
class PetorialNavItem {
  const PetorialNavItem(
      {required this.label, required this.icon, required this.selectedIcon});
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// 하단 내비게이션 (최대 4칸 권장, 선택된 탭은 보라). Safe Area는 NavigationBar가 처리해요.
class PetorialBottomNavigation extends StatelessWidget {
  const PetorialBottomNavigation({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  }) : assert(items.length >= 2 && items.length <= 5);

  final List<PetorialNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) => NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: onTap,
        destinations: [
          for (final i in items)
            NavigationDestination(
              icon: Icon(i.icon),
              selectedIcon: Icon(i.selectedIcon),
              label: i.label,
            ),
        ],
      );
}
