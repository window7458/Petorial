import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const ink = Color(0xff52351f);
const leaf = Color(0xff696d39);
const paper = Color(0xfffff5e3);
const line = Color(0xffdfcba9);
const lessons = [
  (
    '첫날',
    '쉴 자리 정하기',
    '방석 · 물그릇',
    '강아지가 혼자 쉬고 싶을 때 돌아갈 자리를 마련해요.',
    [
      '가족이 자주 오가는 통로에서 한 걸음 떨어진 곳에 방석을 놓아요.',
      '가까이에 물그릇을 두고, 강아지가 스스로 다가갈 때까지 기다려요.',
    ],
  ),
  (
    '2일차',
    '식사 자리 익히기',
    '사료 · 그릇',
    '익숙한 냄새가 나는 사료를 조용한 자리에서 건네요.',
    ['이전에 먹던 사료와 식사 시간을 확인해요.', '바닥에서 밀리지 않는 곳에 그릇을 두고 한 걸음 물러서요.'],
  ),
  (
    '3일차',
    '배변 동선 살피기',
    '배변 패드',
    '잠에서 깨거나 식사를 마친 뒤 어디로 향하는지 살펴봐요.',
    ['자리에서 일어난 강아지가 편하게 갈 수 있는 곳에 패드를 놓아요.', '패드를 사용하면 차분하게 칭찬해요.'],
  ),
  (
    '4일차',
    '이름으로 인사하기',
    '조용한 방',
    '짧은 이름 부르기로 서로의 목소리에 익숙해져요.',
    ['가까운 곳에서 이름을 한 번만 부르고 기다려요.', '쳐다보면 부드럽게 칭찬하고 다시 쉬게 해요.'],
  ),
  (
    '5일차',
    '하네스와 친해지기',
    '하네스',
    '착용에 앞서 낯선 물건을 자기 속도로 탐색하게 해요.',
    ['바닥에 하네스를 내려놓고 냄새를 맡도록 기다려요.', '강아지가 물러나면 거리를 두고 마무리해요.'],
  ),
  (
    '6일차',
    '좋아하는 놀이 찾기',
    '강아지 장난감',
    '어떤 움직임에 먼저 관심을 보이는지 관찰해요.',
    ['크기와 질감이 다른 장난감을 하나씩 보여줘요.', '먼저 다가간 장난감으로 짧게 함께 놀아요.'],
  ),
  (
    '7일차',
    '첫 주 돌아보기',
    '일주일의 기억',
    '다음 주에도 이어갈 우리 집의 작은 습관을 골라요.',
    ['가장 편안하게 쉬었던 장소와 시간을 떠올려요.', '다음 주에도 지킬 식사 자리와 쉬는 자리를 가족과 공유해요.'],
  ),
];

class TutorialShell extends StatefulWidget {
  const TutorialShell({super.key});
  @override
  State<TutorialShell> createState() => _TutorialShellState();
}

class _TutorialShellState extends State<TutorialShell> {
  int tab = 0;
  final done = <int>{};
  String name = '';
  SharedPreferences? prefs;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final store = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      prefs = store;
      name = store.getString('petName') ?? '';
      done.addAll(
        (store.getStringList('completed') ?? [])
            .map(int.tryParse)
            .whereType<int>()
            .where((i) => i >= 0 && i < lessons.length),
      );
    });
  }

  Future<void> rename() async {
    String draft = name;
    final value = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('반려견 이름'),
        content: TextFormField(
          initialValue: name,
          maxLength: 20,
          autofocus: true,
          onChanged: (v) => draft = v,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, draft.trim()),
            child: const Text('저장'),
          ),
        ],
      ),
    );
    if (value != null && mounted) {
      setState(() => name = value);
      await prefs?.setString('petName', value);
    }
  }

  Future<void> detail(int i) async {
    final lesson = lessons[i];
    final complete = done.contains(i);
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (ctx) => Scaffold(
          backgroundColor: paper,
          body: SafeArea(
            child: CustomPaint(
              painter: const Grain(),
              child: ListView(
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      heading('실천 미션', lesson.$1),
                      const Positioned(
                        left: 6,
                        top: 14,
                        child: BackButton(color: ink),
                      ),
                    ],
                  ),
                  scene([0, 0, 1, 3, 3, 2, 0][i]),
                  Padding(
                    padding: const EdgeInsets.all(23),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(lesson.$2, style: headline),
                        const SizedBox(height: 8),
                        Text(lesson.$4, style: body),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            const Icon(
                              Icons.inventory_2_outlined,
                              color: leaf,
                              size: 19,
                            ),
                            const SizedBox(width: 8),
                            Expanded(child: Text(lesson.$3, style: caption)),
                          ],
                        ),
                        const Divider(height: 38, color: line),
                        for (final (index, step) in lesson.$5.indexed)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 18),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                stamp('${index + 1}'),
                                const SizedBox(width: 12),
                                Expanded(child: Text(step, style: body)),
                              ],
                            ),
                          ),
                        action(
                          complete ? '완료 표시 취소' : '이 활동을 마쳤어요',
                          () => Navigator.pop(ctx, true),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (changed != true || !mounted) return;
    setState(() {
      if (!done.remove(i)) done.add(i);
    });
    await prefs?.setStringList(
      'completed',
      done.map((n) => n.toString()).toList(),
    );
  }

  Widget stamp(String value) => CircleAvatar(
    radius: 14,
    backgroundColor: leaf,
    child: Text(
      value,
      style: const TextStyle(
        fontFamily: 'serif',
        color: paper,
        fontWeight: FontWeight.bold,
      ),
    ),
  );
  Widget action(String text, VoidCallback tap) => FilledButton.icon(
    style: FilledButton.styleFrom(
      backgroundColor: leaf,
      foregroundColor: paper,
      minimumSize: const Size(0, 52),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    onPressed: tap,
    icon: const Icon(Icons.pets, size: 17),
    label: Text(
      text,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
    ),
  );
  Widget row(int i, {String? question}) => Column(
    children: [
      ListTile(
        contentPadding: EdgeInsets.zero,
        minVerticalPadding: 10,
        leading: sprite([6, 8, 3, 3, 8, 8, 7][i], 48, 47),
        title: Text(
          question ?? lessons[i].$2,
          style: const TextStyle(
            color: ink,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        subtitle: question == null ? Text(lessons[i].$1, style: caption) : null,
        trailing: Icon(
          done.contains(i) ? Icons.check_circle : Icons.chevron_right,
          color: leaf,
          size: 21,
        ),
        onTap: () => detail(i),
      ),
      const Divider(height: 1, color: line),
    ],
  );

  Widget home(int next) => ListView(
    children: [
      heading('오늘의 돌봄', name.isEmpty ? '입양 첫 주' : '$name의 첫 주'),
      scene(0),
      Padding(
        padding: const EdgeInsets.fromLTRB(22, 16, 22, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              done.length == 7
                  ? '첫 주 미션을 모두 마쳤어요'
                  : '${lessons[next].$1}  ·  오늘의 미션',
              style: caption,
            ),
            const SizedBox(height: 5),
            Text(lessons[next].$2, style: headline),
            const SizedBox(height: 6),
            Text(lessons[next].$4, style: body),
            const SizedBox(height: 14),
            action(
              done.length == 7 ? '마지막 활동 돌아보기' : '미션 시작하기',
              () => detail(next),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Expanded(child: Text('첫 주 여정', style: subhead)),
                TextButton(
                  onPressed: () => setState(() => tab = 1),
                  child: Text('로드맵  ${done.length}/7  ›', style: caption),
                ),
              ],
            ),
            for (int i = 0; i < 7; i++)
              if (done.length == 7 || (!done.contains(i) && i != next)) row(i),
          ],
        ),
      ),
    ],
  );
  Widget guide() => ListView(
    children: [
      heading('돌봄 가이드', '입양 첫 주'),
      scene(2),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('자주 묻는 질문', style: subhead),
            const SizedBox(height: 8),
            for (final (i, q) in [
              '첫날 어디에서 재울까요?',
              '밥그릇은 어디에 놓을까요?',
              '배변 패드는 언제 보여줄까요?',
              '이름을 불러도 반응이 없어요',
              '하네스를 낯설어해요',
              '어떤 장난감을 좋아할까요?',
            ].indexed)
              row(i, question: q),
          ],
        ),
      ),
    ],
  );
  Widget pet() => ListView(
    children: [
      heading('마이펫', '우리의 기록'),
      scene(3),
      Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(name.isEmpty ? '우리 강아지' : name, style: headline),
                ),
                IconButton(
                  onPressed: rename,
                  tooltip: '이름 수정',
                  icon: const Icon(Icons.edit_outlined, color: ink),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('첫 주 발자국  ·  ${done.length} / 7', style: caption),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (int i = 0; i < 7; i++)
                  Icon(
                    Icons.pets,
                    color: done.contains(i) ? leaf : line,
                    size: 28,
                  ),
              ],
            ),
            const Divider(height: 42, color: line),
            const Text('완료한 미션', style: subhead),
            if (done.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 15),
                child: action('첫 미션 만나기', () => detail(0)),
              ),
            for (int i = 0; i < 7; i++)
              if (done.contains(i)) row(i),
          ],
        ),
      ),
    ],
  );
  Widget map(int next) => Column(
    children: [
      Stack(
        alignment: Alignment.center,
        children: [
          heading('첫 만남의 들판', '입양 첫 주'),
          Positioned(
            right: 18,
            bottom: 10,
            child: Text('${done.length} / 7', style: subhead),
          ),
        ],
      ),
      Expanded(
        child: LayoutBuilder(
          builder: (context, box) {
            const points = [
              Offset(.29, .822),
              Offset(.69, .71),
              Offset(.58, .58),
              Offset(.36, .483),
              Offset(.59, .36),
              Offset(.84, .27),
              Offset(.63, .193),
            ];
            final w = box.maxWidth;
            final h = math.max(box.maxHeight, w * 1.57);
            final x = points[next].dx * w, y = points[next].dy * h;
            final right = x < w * .45;
            return SingleChildScrollView(
              reverse: true,
              child: SizedBox(
                height: h,
                width: w,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Image.asset('assets/meadow.png', fit: BoxFit.fill),
                    ),
                    for (final (i, point) in points.indexed)
                      Positioned(
                        left: w * point.dx - 45,
                        top: h * point.dy - 30,
                        child: stone(i, next),
                      ),
                    if (done.length < 7) ...[
                      Positioned(
                        left: right ? x + 30 : x - 106,
                        top: y - 54,
                        child: IgnorePointer(
                          child: Transform.flip(
                            flipX: right,
                            child: sprite(3, 78, 80),
                          ),
                        ),
                      ),
                      Positioned(
                        left: (w * [.08, .65, .64, .05, .11, .18, .49][next])
                            .clamp(0.0, w - 129),
                        top: y - [96, 95, 95, 96, 87, 62, 98][next],
                        child: Transform.rotate(
                          angle: -.08,
                          child: GestureDetector(
                            onTap: () => detail(next),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                sprite(4, 129, 69),
                                SizedBox(
                                  width: 92,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      lessons[next].$2.replaceFirst(' ', '\n'),
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        height: 1.15,
                                        color: ink,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    ],
  );
  Widget stone(int i, int next) {
    final active = i == next && !done.contains(i);
    final size = active ? 91.0 : 80.0 - i * 3;
    return Semantics(
      button: true,
      label: lessons[i].$2,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => detail(i),
        child: SizedBox(
          width: 90,
          height: 60,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (active)
                Container(
                  width: 65,
                  height: 30,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Color(0xffffd541),
                        spreadRadius: 17,
                        blurRadius: 15,
                      ),
                    ],
                  ),
                ),
              sprite(
                done.contains(i)
                    ? 0
                    : active
                    ? 1
                    : 2,
                size,
                size * .64,
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: Text(
                  '${i + 1}',
                  style: TextStyle(
                    fontFamily: 'serif',
                    fontWeight: FontWeight.w900,
                    fontSize: size * .34,
                    color: active ? ink : paper,
                  ),
                ),
              ),
              if (done.contains(i))
                const Positioned(
                  right: 14,
                  bottom: 11,
                  child: Icon(
                    Icons.check_circle_outline,
                    color: paper,
                    size: 18,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final next = List.generate(
      7,
      (i) => i,
    ).firstWhere((i) => !done.contains(i), orElse: () => 6);
    return Scaffold(
      backgroundColor: paper,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 590),
            child: CustomPaint(
              painter: const Grain(),
              child: Column(
                children: [
                  Expanded(
                    child: KeyedSubtree(
                      key: ValueKey(tab),
                      child: switch (tab) {
                        0 => home(next),
                        1 => map(next),
                        2 => guide(),
                        _ => pet(),
                      },
                    ),
                  ),
                  const Divider(height: 1, color: line),
                  Row(
                    children: [
                      for (final (i, item) in [
                        ('홈', Icons.home_outlined),
                        ('로드맵', Icons.map_outlined),
                        ('가이드', Icons.menu_book_rounded),
                        ('마이펫', Icons.pets),
                      ].indexed)
                        Expanded(
                          child: Semantics(
                            selected: tab == i,
                            button: true,
                            child: InkWell(
                              onTap: () => setState(() => tab = i),
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  if (tab == i)
                                    Opacity(
                                      opacity: .26,
                                      child: sprite(5, 85, 59),
                                    ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 9,
                                    ),
                                    child: Column(
                                      children: [
                                        Icon(item.$2, size: 30, color: ink),
                                        Text(
                                          item.$1,
                                          style: const TextStyle(
                                            color: ink,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const headline = TextStyle(
  fontSize: 26,
  fontWeight: FontWeight.w900,
  color: ink,
  letterSpacing: -.8,
);
const subhead = TextStyle(
  fontSize: 18,
  fontWeight: FontWeight.bold,
  color: ink,
);
const caption = TextStyle(
  fontSize: 14,
  fontWeight: FontWeight.bold,
  color: leaf,
);
const body = TextStyle(fontSize: 16, height: 1.55, color: ink);
Widget heading(String title, String subtitle) => Padding(
  padding: const EdgeInsets.only(top: 7, bottom: 6),
  child: Column(
    children: [
      const Icon(Icons.pets, color: ink, size: 18),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const RotatedBox(
            quarterTurns: 3,
            child: Icon(Icons.grass, color: leaf, size: 27),
          ),
          Flexible(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 11),
              child: Text(title, style: headline),
            ),
          ),
          const RotatedBox(
            quarterTurns: 1,
            child: Icon(Icons.grass, color: leaf, size: 27),
          ),
        ],
      ),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(width: 53, child: Divider(color: ink)),
          Stack(
            alignment: Alignment.center,
            children: [
              sprite(5, 118, 29),
              SizedBox(
                width: 88,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    subtitle,
                    style: const TextStyle(
                      color: paper,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 53, child: Divider(color: ink)),
        ],
      ),
    ],
  ),
);
Widget scene(int i) => AspectRatio(
  aspectRatio: 2.72,
  child: tile('scenes', 0, i / 4 + .002, 1, .246),
);
Widget sprite(int i, double w, double h) {
  final top = [.077, .077, .077, .36, .424, .448, .73, .72, .75][i];
  final bottom = [.275, .275, .275, .64, .584, .56, .97, .95, .95][i];
  return SizedBox(
    width: w,
    height: h,
    child: tile('sprites', (i % 3) / 3, top, 1 / 3, bottom - top),
  );
}

Widget tile(String asset, double x, double y, double w, double h) => ClipRect(
  child: LayoutBuilder(
    builder: (_, box) => OverflowBox(
      alignment: Alignment.topLeft,
      minWidth: box.maxWidth / w,
      maxWidth: box.maxWidth / w,
      minHeight: box.maxHeight / h,
      maxHeight: box.maxHeight / h,
      child: FractionalTranslation(
        translation: Offset(-x, -y),
        child: Image.asset(
          'assets/$asset.png',
          fit: BoxFit.fill,
          excludeFromSemantics: true,
        ),
      ),
    ),
  ),
);

class Grain extends CustomPainter {
  const Grain();
  @override
  void paint(Canvas c, Size size) {
    final random = math.Random(4);
    final paint = Paint()..color = const Color(0x12653f1b);
    for (int i = 0; i < size.width * size.height / 19; i++) {
      c.drawCircle(
        Offset(
          random.nextDouble() * size.width,
          random.nextDouble() * size.height,
        ),
        random.nextDouble() * .95,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(Grain oldDelegate) => false;
}
