import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../state/notification_center.dart';

/// 앱바 오른쪽 알림 종. 안 읽은 알림 수를 배지로 보여 주고 누르면 알림 센터로 가요.
/// A·C 화면 앱바의 actions에 그대로 넣으면 돼요.
class NotificationBell extends StatelessWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context) {
    final unread = context.select<NotificationCenter, int>((c) => c.unreadCount);
    return IconButton(
      tooltip: '알림',
      onPressed: () => context.push('/notifications'),
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text(unread > 99 ? '99+' : '$unread'),
        child: const Icon(Icons.notifications_none_rounded),
      ),
    );
  }
}
