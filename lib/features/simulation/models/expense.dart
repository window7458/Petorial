/// 가상 지갑 지출 항목.
enum ExpenseCategory {
  setup('초기 준비', '🧺'),
  food('사료·간식', '🍖'),
  hygiene('위생·용품', '🧴'),
  medical('병원·예방', '🏥'),
  grooming('미용', '✂️'),
  home('집 꾸미기', '🛋️'),
  etc('기타', '📦');

  const ExpenseCategory(this.label, this.emoji);
  final String label;
  final String emoji;
}

class Expense {
  const Expense({
    required this.at,
    required this.category,
    required this.title,
    required this.amount,
  });

  /// 게임 속 시각
  final DateTime at;
  final ExpenseCategory category;
  final String title;
  final int amount;

  Map<String, dynamic> toJson() => {
    'at': at.millisecondsSinceEpoch,
    'c': category.name,
    't': title,
    'a': amount,
  };

  factory Expense.fromJson(Map<String, dynamic> j) => Expense(
    at: DateTime.fromMillisecondsSinceEpoch(j['at'] as int),
    category: ExpenseCategory.values.firstWhere(
      (c) => c.name == j['c'],
      orElse: () => ExpenseCategory.etc,
    ),
    title: j['t'] as String,
    amount: j['a'] as int,
  );
}

/// 돌봄 기록 한 줄.
class LogEntry {
  const LogEntry({required this.at, required this.emoji, required this.text});
  final DateTime at;
  final String emoji;
  final String text;

  Map<String, dynamic> toJson() => {
    'at': at.millisecondsSinceEpoch,
    'e': emoji,
    't': text,
  };
  factory LogEntry.fromJson(Map<String, dynamic> j) => LogEntry(
    at: DateTime.fromMillisecondsSinceEpoch(j['at'] as int),
    emoji: j['e'] as String,
    text: j['t'] as String,
  );
}

String formatWon(int won, {bool sign = false}) {
  final neg = won < 0;
  final s = won.abs().toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ',',
  );
  return '${neg ? '-' : (sign ? '+' : '')}₩$s';
}
