import 'dart:math';
import 'dart:ui';

/// 우리 집 사진 방. 좌표는 모두 사진 안의 비율(0~1)이에요.
class RoomPhoto {
  const RoomPhoto({
    required this.src,
    this.wall = const Rect.fromLTRB(.22, .2, .78, .62),
    this.eye = const Offset(.5, .42),
  });

  /// `data:image/...;base64,...`
  final String src;

  /// 맞은편 벽
  final Rect wall;

  /// 바닥 선들이 멀리서 만나는 점 (눈높이)
  final Offset eye;

  /// 네 모서리(왼쪽 위부터 시계 방향) + 눈높이 점
  List<Offset> get handles =>
      [wall.topLeft, wall.topRight, wall.bottomRight, wall.bottomLeft, eye];

  /// [p]에서 가장 가까운 손잡이 번호. 멀면 -1
  int nearest(Offset p, double heightPerWidth) {
    var best = .16, at = -1;
    for (final (i, h) in handles.indexed) {
      final dx = h.dx - p.dx, dy = (h.dy - p.dy) * heightPerWidth;
      final d = sqrt(dx * dx + dy * dy);
      if (d < best) {
        best = d;
        at = i;
      }
    }
    return at;
  }

  RoomPhoto moved(int handle, Offset to) {
    final x = to.dx.clamp(.02, .98), y = to.dy.clamp(.02, .95);
    var l = wall.left, t = wall.top, r = wall.right, b = wall.bottom, e = eye;
    if (handle == 4) {
      e = Offset(x, y);
    } else {
      if (handle == 0 || handle == 3) {
        l = min(x, r - .1);
      } else {
        r = max(x, l + .1);
      }
      if (handle < 2) {
        t = min(y, b - .1);
      } else {
        b = max(y, t + .1);
      }
    }
    return RoomPhoto(
      src: src,
      wall: Rect.fromLTRB(l, t, r, b),
      eye: Offset(e.dx.clamp(l + .02, r - .02), e.dy.clamp(t + .02, b - .04)),
    );
  }

  Map<String, dynamic> toJson() => {
        'src': src,
        'rect': [wall.left, wall.top, wall.right, wall.bottom],
        'eye': [eye.dx, eye.dy],
      };

  factory RoomPhoto.fromJson(Map<String, dynamic> j) {
    final r = [for (final v in j['rect'] as List) (v as num).toDouble()];
    final e = [for (final v in j['eye'] as List) (v as num).toDouble()];
    return RoomPhoto(
      src: j['src'] as String,
      wall: Rect.fromLTRB(r[0], r[1], r[2], r[3]),
      eye: Offset(e[0], e[1]),
    );
  }
}
