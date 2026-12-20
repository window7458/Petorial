import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import 'notification_bell.dart';

/// 아직 만들지 않은 탭 화면 자리. A·C가 자기 화면으로 바꿀 때까지 보여요.
class FeaturePlaceholder extends StatelessWidget {
  const FeaturePlaceholder({
    super.key,
    required this.title,
    required this.owner,
    required this.icon,
    this.items = const [],
    this.color,
  });

  final String title;

  /// 담당 (예: 'A', 'C')
  final String owner;
  final IconData icon;

  /// 이 화면에 들어갈 기능 목록
  final List<String> items;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: const [NotificationBell()],
      ),
      body: ListView(
        padding: AppSpacing.page.copyWith(top: 24, bottom: 24),
        children: [
          Icon(icon, size: 64, color: c),
          const SizedBox(height: 12),
          Text('$title 화면',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text('$owner 담당 · 개발 예정',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary)),
          if (items.isNotEmpty) ...[
            const SizedBox(height: 20),
            for (final i in items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(children: [
                  Icon(Icons.check_circle_outline_rounded, size: 18, color: c),
                  const SizedBox(width: 8),
                  Expanded(child: Text(i)),
                ]),
              ),
          ],
        ],
      ),
    );
  }
}
