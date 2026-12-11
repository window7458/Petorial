import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// 알림 종류. 알림 센터 탭과 설정의 켜고 끄기가 이 단위로 나뉘어요.
enum NotificationCategory {
  /// 돌봄: 밥, 산책, 배변, 새벽 낑낑 같은 실제 시간 알림 (주로 A)
  care('돌봄', Icons.pets_rounded, AppColors.primary),

  /// 미션: 오늘의 미션, 퀘스트 완료·실패 (A·C)
  mission('미션', Icons.flag_rounded, AppColors.primary),

  /// 일정: 예방접종, 구충제, 병원 (주로 C)
  schedule('일정', Icons.event_rounded, AppColors.primary),

  /// 시스템: 공지, 모드 전환 안내
  system('안내', Icons.notifications_rounded, AppColors.primary);

  const NotificationCategory(this.label, this.icon, this.color);
  final String label;
  final IconData icon;
  final Color color;
}

/// 앱 안 알림 한 건. 기기 알림(푸시)을 같이 띄울지는 NotificationCenter가 정해요.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.category,
    required this.title,
    this.body = '',
    required this.createdAt,
    this.scheduledAt,
    this.read = false,
    this.route,
  });

  final String id;
  final NotificationCategory category;
  final String title;
  final String body;
  final DateTime createdAt;

  /// 예약 알림이면 울릴 시각. 이 시각 전에는 알림 센터 "예정" 쪽에 보여요.
  final DateTime? scheduledAt;
  final bool read;

  /// 누르면 이동할 경로 (예: '/post/roadmap')
  final String? route;

  /// 화면에 보여 줄 기준 시각
  DateTime get displayTime => scheduledAt ?? createdAt;

  bool isDue([DateTime? now]) =>
      scheduledAt == null || !scheduledAt!.isAfter(now ?? DateTime.now());

  AppNotification copyWith({bool? read}) => AppNotification(
        id: id,
        category: category,
        title: title,
        body: body,
        createdAt: createdAt,
        scheduledAt: scheduledAt,
        read: read ?? this.read,
        route: route,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category.name,
        'title': title,
        'body': body,
        'createdAt': createdAt.toIso8601String(),
        'scheduledAt': scheduledAt?.toIso8601String(),
        'read': read,
        'route': route,
      };

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
        id: j['id'] as String,
        category: NotificationCategory.values.firstWhere(
            (e) => e.name == j['category'],
            orElse: () => NotificationCategory.system),
        title: j['title'] as String? ?? '',
        body: j['body'] as String? ?? '',
        createdAt: DateTime.parse(j['createdAt'] as String),
        scheduledAt: j['scheduledAt'] is String
            ? DateTime.tryParse(j['scheduledAt'] as String)
            : null,
        read: j['read'] as bool? ?? false,
        route: j['route'] as String?,
      );
}
