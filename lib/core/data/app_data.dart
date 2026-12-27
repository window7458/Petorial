import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// 앱에 들어 있는 자료(assets/data)를 읽어요. 한 번 읽은 파일은 기억해 둬요.
class AppData {
  AppData._();

  static final _cache = <String, Future<Object?>>{};

  /// 테스트끼리 기억한 값을 나눠 쓰지 않게 비워요
  @visibleForTesting
  static void clear() => _cache.clear();

  static Future<Object?> load(String name) =>
      _cache.putIfAbsent(name, () async {
        try {
          final b = await rootBundle.load('assets/data/$name');
          return jsonDecode(utf8.decode(Uint8List.sublistView(b)));
        } catch (_) {
          _cache.remove(name); // 다음에 다시 시도할 수 있게
          rethrow;
        }
      });

  static Future<Map<String, dynamic>> map(String name) async =>
      (await load(name))! as Map<String, dynamic>;

  static Future<List<dynamic>> list(String name) async =>
      (await load(name))! as List<dynamic>;
}
