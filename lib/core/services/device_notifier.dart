import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// 기기 알림(잠금 화면·배너)을 띄우는 부분.
/// 웹과 테스트에서는 [NoopDeviceNotifier]를 써서 아무것도 하지 않아요.
abstract class DeviceNotifier {
  Future<void> init({void Function(String? payload)? onTap});
  Future<bool> requestPermission();
  Future<void> show(int id, String title, String body, {String? payload});
  Future<void> schedule(int id, String title, String body, DateTime at,
      {String? payload});
  Future<void> cancel(int id);
  Future<void> cancelAll();

  static DeviceNotifier platformDefault() =>
      kIsWeb ? NoopDeviceNotifier() : LocalDeviceNotifier();
}

class LocalDeviceNotifier implements DeviceNotifier {
  final _plugin = FlutterLocalNotificationsPlugin();

  static const _details = NotificationDetails(
    iOS: DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    ),
    android: AndroidNotificationDetails(
      'petory_default',
      'Petorial 알림',
      channelDescription: '돌봄·미션·일정 알림',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  @override
  Future<void> init({void Function(String? payload)? onTap}) async {
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Seoul'));
    await _plugin.initialize(
      const InitializationSettings(
        // 권한은 첫 실행이 아니라 알림을 켤 때 따로 물어봐요.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: (r) => onTap?.call(r.payload),
    );
  }

  @override
  Future<bool> requestPermission() async {
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) {
      return await ios.requestPermissions(
              alert: true, badge: true, sound: true) ??
          false;
    }
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    return false;
  }

  @override
  Future<void> show(int id, String title, String body, {String? payload}) =>
      _plugin.show(id, title, body, _details, payload: payload);

  @override
  Future<void> schedule(int id, String title, String body, DateTime at,
      {String? payload}) {
    return _plugin.zonedSchedule(
      id,
      title,
      body,
      tz.TZDateTime.from(at, tz.local),
      _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: payload,
    );
  }

  @override
  Future<void> cancel(int id) => _plugin.cancel(id);

  @override
  Future<void> cancelAll() => _plugin.cancelAll();
}

class NoopDeviceNotifier implements DeviceNotifier {
  @override
  Future<void> init({void Function(String? payload)? onTap}) async {}
  @override
  Future<bool> requestPermission() async => false;
  @override
  Future<void> show(int id, String title, String body,
      {String? payload}) async {}
  @override
  Future<void> schedule(int id, String title, String body, DateTime at,
      {String? payload}) async {}
  @override
  Future<void> cancel(int id) async {}
  @override
  Future<void> cancelAll() async {}
}
