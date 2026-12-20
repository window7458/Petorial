import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/local_store.dart';
import '../models/app_notification.dart';
import '../models/app_settings.dart';
import '../services/device_notifier.dart';
import '../utils/id.dart';

/// 알림 시스템. A·C 화면에서는 이것만 부르면 돼요.
///
/// ```dart
/// // 바로 알림
/// context.read<NotificationCenter>().notify(
///   category: NotificationCategory.care,
///   title: '밥 먹을 시간이에요',
///   body: '초코가 배고파해요',
///   route: '/pre/home',
/// );
///
/// // 예약 알림 (실제 시간 기준)
/// context.read<NotificationCenter>().schedule(
///   category: NotificationCategory.schedule,
///   title: '예방접종 D-1',
///   at: DateTime(2026, 12, 14, 10),
/// );
/// ```
class NotificationCenter extends ChangeNotifier {
  NotificationCenter(this._store, this._device,
      {AppSettings? settings, bool tick = true})
      : _settings = settings ?? const AppSettings() {
    _items = _store
        .getJsonList(StoreKeys.notifications)
        .map(AppNotification.fromJson)
        .toList();
    _sort();
    if (tick) _startTicker();
  }

  final LocalStore _store;
  final DeviceNotifier _device;
  AppSettings _settings;
  List<AppNotification> _items = [];
  Timer? _ticker;

  /// 알림을 눌렀을 때 이동할 경로를 받아요 (라우터가 연결해요).
  void Function(String route)? onOpenRoute;

  /// 저장해 두는 최대 개수 (오래된 것부터 지워요)
  static const maxItems = 200;

  /// 지금까지 도착한 알림 (최신순)
  List<AppNotification> get items =>
      _items.where((n) => n.isDue()).toList(growable: false);

  /// 아직 울리지 않은 예약 알림 (가까운 순)
  List<AppNotification> get upcoming => _items
      .where((n) => !n.isDue())
      .toList()
    ..sort((a, b) => a.scheduledAt!.compareTo(b.scheduledAt!));

  List<AppNotification> byCategory(NotificationCategory? c) =>
      c == null ? items : items.where((n) => n.category == c).toList();

  int get unreadCount => items.where((n) => !n.read).length;

  /// AppState의 설정이 바뀌면 불러 줘요 (app.dart의 ProxyProvider가 해요).
  void updateSettings(AppSettings s) {
    _settings = s;
    if (!s.notificationsEnabled) unawaited(_device.cancelAll());
  }

  Future<bool> requestPermission() => _device.requestPermission();

  /// 바로 알림 한 건 추가. 앱 안 알림 센터에는 항상 남고,
  /// 설정에서 켜져 있으면 기기 알림도 띄워요.
  Future<AppNotification> notify({
    required NotificationCategory category,
    required String title,
    String body = '',
    String? route,
  }) async {
    final n = AppNotification(
      id: newId('ntf'),
      category: category,
      title: title,
      body: body,
      createdAt: DateTime.now(),
      route: route,
    );
    await _add(n);
    if (_settings.isCategoryOn(category) &&
        !_settings.isQuietTime(n.createdAt)) {
      await _device.show(_deviceId(n.id), title, body, payload: route);
    }
    return n;
  }

  /// 정해진 시각에 울리는 알림. 시각이 되면 알림 센터에 나타나요.
  Future<AppNotification> schedule({
    required NotificationCategory category,
    required String title,
    String body = '',
    required DateTime at,
    String? route,
  }) async {
    final n = AppNotification(
      id: newId('ntf'),
      category: category,
      title: title,
      body: body,
      createdAt: DateTime.now(),
      scheduledAt: at,
      route: route,
    );
    await _add(n);
    if (_settings.isCategoryOn(category) &&
        !_settings.isQuietTime(at) &&
        at.isAfter(DateTime.now())) {
      await _device.schedule(_deviceId(n.id), title, body, at, payload: route);
    }
    return n;
  }

  Future<void> markRead(String id) async {
    _items = [for (final n in _items) n.id == id ? n.copyWith(read: true) : n];
    notifyListeners();
    await _save();
  }

  Future<void> markAllRead() async {
    _items = [for (final n in _items) n.isDue() ? n.copyWith(read: true) : n];
    notifyListeners();
    await _save();
  }

  Future<void> remove(String id) async {
    _items = _items.where((n) => n.id != id).toList();
    await _device.cancel(_deviceId(id));
    notifyListeners();
    await _save();
  }

  Future<void> clearAll() async {
    _items = [];
    await _device.cancelAll();
    notifyListeners();
    await _save();
  }

  /// 알림을 눌렀을 때: 읽음 처리하고 경로가 있으면 이동
  Future<void> open(AppNotification n) async {
    await markRead(n.id);
    final r = n.route;
    if (r != null) onOpenRoute?.call(r);
  }

  /// 데이터 초기화 뒤 메모리 상태도 비워요.
  void reloadFromStore() {
    _items = _store
        .getJsonList(StoreKeys.notifications)
        .map(AppNotification.fromJson)
        .toList();
    _sort();
    notifyListeners();
  }

  Future<void> _add(AppNotification n) async {
    _items = [n, ..._items];
    _sort();
    if (_items.length > maxItems) _items = _items.sublist(0, maxItems);
    notifyListeners();
    await _save();
  }

  void _sort() =>
      _items.sort((a, b) => b.displayTime.compareTo(a.displayTime));

  Future<void> _save() => _store.setJson(
      StoreKeys.notifications, _items.map((n) => n.toJson()).toList());

  /// 예약 알림이 시각이 되면 화면(배지·목록)이 갱신되도록 1분마다 확인해요.
  void _startTicker() {
    var lastDue = items.length;
    _ticker = Timer.periodic(const Duration(minutes: 1), (_) {
      final due = items.length;
      if (due != lastDue) {
        lastDue = due;
        notifyListeners();
      }
    });
  }

  /// 기기 알림 id는 int여야 해서 문자열 id를 해시해요.
  int _deviceId(String id) => id.hashCode & 0x7fffffff;

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}
