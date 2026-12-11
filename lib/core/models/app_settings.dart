import 'app_notification.dart';

/// 사용자 설정
class AppSettings {
  const AppSettings({
    this.notificationsEnabled = true,
    this.disabledCategories = const {},
    this.allowNightAlerts = true,
    this.quietStartHour = 23,
    this.quietEndHour = 7,
  });

  final bool notificationsEnabled;
  final Set<NotificationCategory> disabledCategories;

  /// 새벽 알림 허용. 입양 전 체험의 "새벽 3시 낑낑" 같은 현실 체험 알림이에요.
  /// 끄면 [quietStartHour]~[quietEndHour] 사이 기기 알림을 보내지 않아요.
  final bool allowNightAlerts;
  final int quietStartHour;
  final int quietEndHour;

  bool isCategoryOn(NotificationCategory c) =>
      notificationsEnabled && !disabledCategories.contains(c);

  /// [time]이 방해 금지 시간인지
  bool isQuietTime(DateTime time) {
    if (allowNightAlerts) return false;
    final h = time.hour;
    if (quietStartHour == quietEndHour) return false;
    return quietStartHour < quietEndHour
        ? h >= quietStartHour && h < quietEndHour
        : h >= quietStartHour || h < quietEndHour;
  }

  AppSettings copyWith({
    bool? notificationsEnabled,
    Set<NotificationCategory>? disabledCategories,
    bool? allowNightAlerts,
    int? quietStartHour,
    int? quietEndHour,
  }) =>
      AppSettings(
        notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
        disabledCategories: disabledCategories ?? this.disabledCategories,
        allowNightAlerts: allowNightAlerts ?? this.allowNightAlerts,
        quietStartHour: quietStartHour ?? this.quietStartHour,
        quietEndHour: quietEndHour ?? this.quietEndHour,
      );

  Map<String, dynamic> toJson() => {
        'notificationsEnabled': notificationsEnabled,
        'disabledCategories': disabledCategories.map((e) => e.name).toList(),
        'allowNightAlerts': allowNightAlerts,
        'quietStartHour': quietStartHour,
        'quietEndHour': quietEndHour,
      };

  factory AppSettings.fromJson(Map<String, dynamic> j) => AppSettings(
        notificationsEnabled: j['notificationsEnabled'] as bool? ?? true,
        disabledCategories: ((j['disabledCategories'] as List?) ?? const [])
            .map((n) => NotificationCategory.values
                .where((c) => c.name == n)
                .firstOrNull)
            .whereType<NotificationCategory>()
            .toSet(),
        allowNightAlerts: j['allowNightAlerts'] as bool? ?? true,
        quietStartHour: j['quietStartHour'] as int? ?? 23,
        quietEndHour: j['quietEndHour'] as int? ?? 7,
      );
}
