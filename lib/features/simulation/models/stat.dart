import 'package:flutter/material.dart';

/// 강아지 상태 수치 종류. 모두 0~100.
enum Stat {
  fullness('포만감', '🍖', Color(0xFFF5A54A), Icons.restaurant_rounded),
  happiness('기분', '😊', Color(0xFFF27BA0), Icons.sentiment_satisfied_alt_rounded),
  cleanliness('청결', '🫧', Color(0xFF5BB8F0), Icons.water_drop_rounded),
  energy('체력', '⚡', Color(0xFF6CCB6F), Icons.bolt_rounded),
  bladder('배변', '🚽', Color(0xFFE0B03C), Icons.wc_rounded),
  health('건강', '❤️‍🩹', Color(0xFFE5675C), Icons.monitor_heart_rounded),
  bond('친밀도', '💗', Color(0xFFFF6F91), Icons.favorite_rounded);

  const Stat(this.label, this.emoji, this.color, this.icon);
  final String label;
  final String emoji;
  final Color color;
  final IconData icon;

  /// 배변 욕구는 높을수록 나쁨.
  bool get higherIsWorse => this == Stat.bladder;
}

/// 상태 수치 묶음.
class DogStats {
  DogStats(Map<Stat, double> values)
    : _v = {for (final s in Stat.values) s: values[s] ?? 70};

  factory DogStats.initial() => DogStats({
    Stat.fullness: 70,
    Stat.happiness: 70,
    Stat.cleanliness: 85,
    Stat.energy: 80,
    Stat.bladder: 25,
    Stat.health: 90,
    Stat.bond: 10,
  });

  final Map<Stat, double> _v;

  double operator [](Stat s) => _v[s]!;
  void operator []=(Stat s, double value) =>
      _v[s] = value.clamp(0, 100).toDouble();

  /// 값을 더하고 실제로 바뀐 양을 돌려줌.
  double add(Stat s, double delta) {
    final before = _v[s]!;
    this[s] = before + delta;
    return _v[s]! - before;
  }

  /// 상태가 "좋은 편"인지 (배변은 반대).
  bool isOk(Stat s) => s.higherIsWorse ? this[s] < 80 : this[s] >= 35;

  Map<String, double> toJson() => {
    for (final e in _v.entries) e.key.name: e.value,
  };

  factory DogStats.fromJson(Map<String, dynamic> j) => DogStats({
    for (final s in Stat.values)
      if (j[s.name] is num) s: (j[s.name] as num).toDouble(),
  });
}

/// 이벤트/행동 결과로 적용되는 수치 변화.
typedef StatDelta = Map<Stat, double>;
