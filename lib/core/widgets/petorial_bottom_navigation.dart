import 'package:flutter/material.dart';

/// 하단 탭 한 칸
class PetorialNavItem {
  const PetorialNavItem(
      {required this.label, required this.icon, required this.selectedIcon});
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// 하단 내비게이션 (최대 4칸 권장, 선택된 탭은 주황). Safe Area는 NavigationBar가 처리해요.
class PetorialBottomNavigation extends StatelessWidget {
  const PetorialBottomNavigation({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  }) : assert(items.length >= 2 && items.length <= 5);

  final List<PetorialNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) => SafeArea(
      top: false,
      child: Container(
          margin: const EdgeInsets.fromLTRB(10, 5, 10, 10),
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(42),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x22000000),
                    blurRadius: 18,
                    offset: Offset(0, 4))
              ]),
          clipBehavior: Clip.antiAlias,
          // 메뉴바 위에서 손가락을 옆으로 밀면 그 자리의 탭으로 넘어가요
          child: LayoutBuilder(builder: (context, box) => GestureDetector(
            onHorizontalDragUpdate: (d) {
              final i = (d.localPosition.dx / box.maxWidth * items.length)
                  .floor()
                  .clamp(0, items.length - 1);
              if (i != currentIndex) onTap(i);
            },
            child: NavigationBar(
            height: 58,
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            selectedIndex: currentIndex,
            onDestinationSelected: onTap,
            destinations: [
              for (final i in items)
                NavigationDestination(
                  icon: CustomPaint(
                      size: const Size.square(22),
                      painter: _TabArt(i.label, false)),
                  selectedIcon: CustomPaint(
                      size: const Size.square(22),
                      painter: _TabArt(i.label, true)),
                  label: i.label,
                ),
            ],
          )))));
}

class _TabArt extends CustomPainter {
  const _TabArt(this.label, this.on);
  final String label;
  final bool on;
  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / 28); // 28칸 기준으로 그린 그림
    final p = Paint()
      ..color = on ? const Color(0xffff572b) : const Color(0xff202022)
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.1
      ..style = PaintingStyle.stroke;
    final path = Path();
    switch (label) {
      case '홈':
        path
          ..moveTo(3, 12)
          ..lineTo(14, 2.8)
          ..lineTo(25, 12)
          ..lineTo(25, 24)
          ..lineTo(17.5, 24)
          ..lineTo(17.5, 16)
          ..lineTo(10.5, 16)
          ..lineTo(10.5, 24)
          ..lineTo(3, 24)
          ..close();
        break;
      case '로드맵':
        c.drawPath(
            Path()
              ..moveTo(14, 18)
              ..lineTo(14, 3)
              ..moveTo(9, 17)
              ..cubicTo(-6, 21, 14, 30, 23, 22)
              ..quadraticBezierTo(27, 18, 20, 17),
            p);
        path
          ..moveTo(14, 3)
          ..lineTo(25, 6.7)
          ..lineTo(14, 12)
          ..close();
        break;
      case '가이드':
        path
          ..moveTo(14, 7)
          ..quadraticBezierTo(8, 3, 2, 5)
          ..lineTo(2, 22)
          ..quadraticBezierTo(8, 20, 14, 24)
          ..quadraticBezierTo(20, 20, 26, 22)
          ..lineTo(26, 5)
          ..quadraticBezierTo(20, 3, 14, 7)
          ..close();
        c.drawLine(const Offset(14, 7), const Offset(14, 24), p);
        break;
      case '양육비':
        path
          ..moveTo(4, 8)
          ..lineTo(18, 2)
          ..lineTo(20, 8)
          ..addRRect(RRect.fromLTRBR(3, 8, 25, 24, const Radius.circular(3)));
        c.drawCircle(const Offset(20, 16), 1, p);
        break;
      case '리포트':
        for (int i = 0; i < 3; i++) {
          path.addRRect(RRect.fromLTRBR(3 + i * 8.0, 14 - i * 5.0, 8 + i * 8.0,
              24, const Radius.circular(1)));
        }
        break;
      default:
        path
          ..addOval(Rect.fromCircle(center: const Offset(14, 8), radius: 5.5))
          ..moveTo(3, 24)
          ..cubicTo(3, 12, 25, 12, 25, 24)
          ..close();
    }
    if (on) c.drawPath(path, Paint()..color = p.color);
    c.drawPath(path, p);
    if (on && label == '가이드')
      c.drawLine(
          const Offset(14, 7),
          const Offset(14, 24),
          Paint()
            ..color = Colors.white
            ..strokeWidth = 1.4);
  }

  @override
  bool shouldRepaint(_TabArt old) => old.on != on || old.label != label;
}
