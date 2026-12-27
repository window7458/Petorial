/// '오후 2:05'
String formatClock(DateTime t) {
  final h = t.hour;
  final ampm = h < 12 ? '오전' : '오후';
  final h12 = h % 12 == 0 ? 12 : h % 12;
  return '$ampm $h12:${t.minute.toString().padLeft(2, '0')}';
}

/// '12/19 오후 2:05'
String formatDateTime(DateTime t) => '${t.month}/${t.day} ${formatClock(t)}';
