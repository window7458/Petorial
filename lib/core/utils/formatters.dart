import 'package:intl/intl.dart';

/// 날짜·시간·금액 표시 형식
class Fmt {
  Fmt._();

  static final _date = DateFormat('yyyy.MM.dd');
  static final _time = DateFormat('a h:mm', 'ko');
  static final _won = NumberFormat('#,###');

  static String date(DateTime d) => _date.format(d);
  static String time(DateTime d) => _time.format(d);
  static String won(num v) => '${_won.format(v)}원';

  /// "방금", "5분 전", "어제", "3일 후" 같은 상대 시각
  static String relative(DateTime t, [DateTime? now]) {
    final n = now ?? DateTime.now();
    final diff = t.difference(n);
    final future = diff.inSeconds > 0;
    final a = diff.abs();
    String unit;
    if (a.inMinutes < 1) return future ? '곧' : '방금';
    if (a.inHours < 1) {
      unit = '${a.inMinutes}분';
    } else if (a.inDays < 1) {
      unit = '${a.inHours}시간';
    } else if (a.inDays == 1) {
      return future ? '내일' : '어제';
    } else if (a.inDays < 7) {
      unit = '${a.inDays}일';
    } else {
      return date(t);
    }
    return future ? '$unit 후' : '$unit 전';
  }

  /// D-day: 오늘이면 D-day, 지나면 D+n
  static String dday(DateTime target, [DateTime? now]) {
    final n = now ?? DateTime.now();
    final a = DateTime(target.year, target.month, target.day);
    final b = DateTime(n.year, n.month, n.day);
    final d = a.difference(b).inDays;
    if (d == 0) return 'D-day';
    return d > 0 ? 'D-$d' : 'D+${-d}';
  }

  static String hour(int h) {
    final am = h < 12;
    final hh = h % 12 == 0 ? 12 : h % 12;
    return '${am ? '오전' : '오후'} $hh시';
  }
}
