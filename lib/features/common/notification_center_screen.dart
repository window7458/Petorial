import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_colors.dart';
import '../../core/models/app_notification.dart';
import '../../core/state/notification_center.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/widgets.dart';

/// 알림 센터: 전체 / 돌봄 / 미션 / 일정 탭, 예정된 알림, 모두 읽음
class NotificationCenterScreen extends StatelessWidget {
  const NotificationCenterScreen({super.key});

  static const _tabs = <NotificationCategory?>[
    null,
    NotificationCategory.care,
    NotificationCategory.mission,
    NotificationCategory.schedule,
  ];

  @override
  Widget build(BuildContext context) {
    final center = context.watch<NotificationCenter>();
    return DefaultTabController(
      length: _tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('알림'),
          actions: [
            TextButton(
              onPressed: center.unreadCount == 0 ? null : center.markAllRead,
              child: const Text('모두 읽음'),
            ),
          ],
          bottom: TabBar(
            tabs: [for (final c in _tabs) Tab(text: c?.label ?? '전체')],
            labelStyle: const TextStyle(fontWeight: FontWeight.w700),
            indicatorSize: TabBarIndicatorSize.label,
          ),
        ),
        body: TabBarView(
          children: [
            for (final c in _tabs) _NotificationList(category: c),
          ],
        ),
      ),
    );
  }
}

class _NotificationList extends StatelessWidget {
  const _NotificationList({required this.category});
  final NotificationCategory? category;

  @override
  Widget build(BuildContext context) {
    final center = context.watch<NotificationCenter>();
    final items = center.byCategory(category);
    final upcoming = center.upcoming
        .where((n) => category == null || n.category == category)
        .toList();

    if (items.isEmpty && upcoming.isEmpty) {
      return const PetorialEmptyState(
        icon: Icons.notifications_off_outlined,
        title: '알림이 없어요',
        message: '돌봄 시간, 미션, 건강 일정이 생기면 여기에 모여요',
      );
    }

    return ListView(
      padding: const EdgeInsets.only(top: 8, bottom: 24),
      children: [
        if (upcoming.isNotEmpty) ...[
          const _GroupLabel('예정'),
          for (final n in upcoming) _NotificationTile(n: n, upcoming: true),
          const SizedBox(height: 8),
        ],
        if (items.isNotEmpty) ...[
          if (upcoming.isNotEmpty) const _GroupLabel('도착'),
          for (final n in items) _NotificationTile(n: n),
        ],
      ],
    );
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
        child: Text(text,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary)),
      );
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.n, this.upcoming = false});

  final AppNotification n;
  final bool upcoming;

  @override
  Widget build(BuildContext context) {
    final center = context.read<NotificationCenter>();
    final unread = !n.read && !upcoming;
    return Dismissible(
      key: ValueKey(n.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        color: AppColors.error,
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      ),
      onDismissed: (_) => center.remove(n.id),
      child: Material(
        color: unread ? n.category.color.withOpacity(0.06) : Colors.transparent,
        child: ListTile(
          onTap: upcoming ? null : () => center.open(n),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
          leading: CircleAvatar(
            backgroundColor: n.category.color.withOpacity(0.14),
            child: Icon(n.category.icon, color: n.category.color, size: 20),
          ),
          title: Text(
            n.title,
            style: TextStyle(
              fontWeight: unread ? FontWeight.w700 : FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (n.body.isNotEmpty) Text(n.body),
              const SizedBox(height: 2),
              Text(
                upcoming
                    ? '${Fmt.date(n.displayTime)} ${Fmt.time(n.displayTime)} 예정'
                    : '${n.category.label} · ${Fmt.relative(n.displayTime)}',
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ],
          ),
          trailing: unread
              ? Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                      color: n.category.color, shape: BoxShape.circle),
                )
              : null,
        ),
      ),
    );
  }
}
