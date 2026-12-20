import 'dart:math';

final _rand = Random();

/// 겹치지 않는 짧은 id. 예: dog_lq3k9x_4821
String newId([String prefix = 'id']) =>
    '${prefix}_${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}'
    '_${_rand.nextInt(1 << 20).toRadixString(36)}';
