import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/state/app_state.dart';
import 'tutorial_progress.dart';

const ink = Color(0xff31251d);
const leaf = Color(0xffa44e20);
const paper = Color(0xfffbf6ee);
const line = Color(0xfff2e8dc);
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

enum TutorialPage { home, roadmap, guide, record }

/// C(승원) 화면. 하단 탭과 강아지 정보는 공통 코어(B)의 것을 쓰고,
/// 여기서는 [page]에 맞는 화면만 그려요.
class TutorialScreen extends StatefulWidget {
  const TutorialScreen(this.page, {super.key});
  final TutorialPage page;
  @override
  State<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends State<TutorialScreen> {
  Set<int> done = const {};
  String name = '';

  Future<void> detail(int i) async {
    final lesson = lessons[i];
    final complete = done.contains(i);
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (ctx) => Scaffold(
          backgroundColor: paper,
          body: SafeArea(
            child: SizedBox.expand(
              child: ListView(
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Text('실천 미션  ·  ${lesson.$1}', style: subhead),
                      ),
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
    await context.read<TutorialProgress>().toggle(i);
  }

  String query = '';
  Widget stamp(String value) => CircleAvatar(
        radius: 14,
        backgroundColor: lavender,
        child: Text(value, style: caption),
      );
  Widget action(String text, VoidCallback tap) => FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: leaf,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 54),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(19)),
        ),
        onPressed: tap,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              text,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(width: 9),
            const Icon(Icons.arrow_forward_rounded, size: 19),
          ],
        ),
      );
  Widget row(int i, {String? question}) {
    const icons = [
      Icons.bedtime_outlined,
      Icons.rice_bowl_outlined,
      Icons.water_drop_outlined,
      Icons.waving_hand_outlined,
      Icons.directions_walk_rounded,
      Icons.sports_baseball_outlined,
      Icons.favorite_border_rounded,
    ];
    const colors = [
      0xff6653cc,
      0xffd57139,
      0xff287ecb,
      0xffbf6630,
      0xff198478,
      0xff5262c4,
      0xffce5488,
    ];
    final tint = Color(colors[i]);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
      horizontalTitleGap: 12,
      leading: Container(
        width: 41,
        height: 41,
        decoration: BoxDecoration(
          color: tint.withAlpha(28),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(icons[i], color: tint, size: 22),
      ),
      title: Text(
        question ?? lessons[i].$2,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 15,
          letterSpacing: -.45,
          color: ink,
        ),
      ),
      subtitle: question == null ? Text(lessons[i].$1, style: small) : null,
      trailing: Icon(
        done.contains(i)
            ? Icons.check_circle_rounded
            : Icons.chevron_right_rounded,
        color: done.contains(i) ? leaf : const Color(0xffafb1be),
        size: 21,
      ),
      onTap: () => detail(i),
    );
  }

  Widget group(List<Widget> rows) => Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (final (i, r) in rows.indexed) ...[
              if (i > 0) const Divider(indent: 68, height: 1, color: line),
              r,
            ],
          ],
        ),
      );
  Widget page(List<Widget> children) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 120),
        children: children,
      );
  Widget home(int next) => page([
        Row(
          children: [
            const Icon(Icons.pets_rounded, color: leaf, size: 25),
            const SizedBox(width: 7),
            const Text(
              'Petorial',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.w900,
                letterSpacing: -1,
                color: ink,
              ),
            ),
            const Spacer(),
            IconButton(
              onPressed: () => context.go('/post/my'),
              tooltip: '마이펫',
              icon: ClipOval(
                child: SizedBox.square(dimension: 39, child: photo(3, 1)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Text(name.isEmpty ? '오늘의 돌봄' : '$name의 하루', style: headline),
        const SizedBox(height: 15),
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Stack(
                children: [
                  AspectRatio(aspectRatio: 1.94, child: photo(0, 1.94)),
                  Positioned(
                    left: 15,
                    top: 15,
                    child: pill(
                      done.length == 7
                          ? '첫 주 완료'
                          : '입양 첫 주  ·  ${lessons[next].$1}',
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      lessons[next].$2,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -.7,
                        color: ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(lessons[next].$4, style: body),
                    const SizedBox(height: 15),
                    action(
                      done.length == 7 ? '마지막 미션 보기' : '미션 시작하기',
                      () => detail(next),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            const Expanded(child: Text('첫 주 미션', style: subhead)),
            TextButton(
              onPressed: () => context.go('/post/roadmap'),
              child: const Text('로드맵 보기  ›', style: caption),
            ),
          ],
        ),
        group([
          for (final completed in [false, true])
            for (int i = 0; i < 7; i++)
              if (done.contains(i) == completed) row(i),
        ]),
        TextButton(
            onPressed: () => context.go('/post/home/record'),
            child: const Text('우리의 기록 보기  ›')),
      ]);
  Widget guide() {
    const questions = [
      '첫날 어디에서 재울까요?',
      '밥그릇은 어디에 놓을까요?',
      '배변 패드는 언제 보여줄까요?',
      '이름을 불러도 반응이 없어요',
      '하네스를 낯설어해요',
      '어떤 장난감을 좋아할까요?',
    ];
    final results = [
      for (final (i, q) in questions.indexed)
        if (('$q ${lessons[i].$2} ${lessons[i].$3}').contains(query.trim()))
          row(i, question: q),
    ];
    return page([
      const Text('돌봄 가이드', style: headline),
      const SizedBox(height: 18),
      TextField(
        onChanged: (v) => setState(() => query = v),
        decoration: InputDecoration(
          hintText: '식사, 배변, 하네스 검색',
          prefixIcon: const Icon(Icons.search_rounded),
          filled: true,
          fillColor: const Color(0xfff5eadf),
          border: OutlineInputBorder(
            borderSide: BorderSide.none,
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      const SizedBox(height: 18),
      if (query.isEmpty) ...[
        ClipRRect(
          borderRadius: BorderRadius.circular(23),
          child: AspectRatio(aspectRatio: 2.5, child: photo(2, 2.5)),
        ),
        const SizedBox(height: 22),
      ],
      Text(
        query.isEmpty ? '자주 묻는 질문' : '검색 결과 ${results.length}개',
        style: subhead,
      ),
      const SizedBox(height: 14),
      if (results.isEmpty)
        const Text('일치하는 질문이 없어요. 다른 단어로 검색해 보세요.', style: body)
      else
        group(results),
    ]);
  }

  Widget pet() => ListView(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              heading('우리의 기록', '입양 첫 주'),
              const Positioned(
                left: 6,
                top: 14,
                child: BackButton(color: ink),
              ),
            ],
          ),
          scene(3),
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child:
                          Text(name.isEmpty ? '우리 강아지' : name, style: headline),
                    ),
                    IconButton(
                      onPressed: () => context.push('/dogs'),
                      tooltip: '반려견 정보',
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
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: Row(
              children: [
                IconButton(
                  tooltip: '홈으로 돌아가기',
                  onPressed: () => context.go('/mode'),
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
                ),
                const Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text('첫 만남의 들판', style: headline),
                  ),
                ),
                pill('${done.length} / 7'),
              ],
            ),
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
                final h = math.max(box.maxHeight, math.max(675.0, w * 1.72));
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
                          child: Image.asset('assets/tutorial/meadow.png',
                              fit: BoxFit.fill),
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
                            left:
                                (w * [.08, .65, .64, .05, .11, .18, .49][next])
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
                                          lessons[next]
                                              .$2
                                              .replaceFirst(' ', '\n'),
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
    final progress = context.watch<TutorialProgress>();
    done = progress.done;
    final dog = context.watch<AppState>().activeDog;
    name = dog == null || dog.isVirtual ? '' : dog.name;
    return Scaffold(
      backgroundColor: paper,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 590),
            child: SizedBox(
              child: switch (widget.page) {
                TutorialPage.home => home(progress.next),
                TutorialPage.roadmap => map(progress.next),
                TutorialPage.guide => guide(),
                TutorialPage.record => pet(),
              },
            ),
          ),
        ),
      ),
    );
  }
}

const lavender = Color(0xfff9ecdc);
const headline = TextStyle(
  fontSize: 28,
  fontWeight: FontWeight.w800,
  color: ink,
  letterSpacing: -1.1,
);
const subhead = TextStyle(
  fontSize: 19,
  fontWeight: FontWeight.w700,
  color: ink,
  letterSpacing: -.65,
);
const caption = TextStyle(
  fontSize: 14,
  fontWeight: FontWeight.w700,
  color: leaf,
);
const small = TextStyle(fontSize: 13, color: Color(0xff737584));
const body = TextStyle(
  fontSize: 15,
  height: 1.55,
  letterSpacing: -.25,
  color: Color(0xff525566),
);
Widget pill(String text) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xfaffffff),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(text, style: caption),
    );
Widget scene(int i) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: AspectRatio(aspectRatio: 1.6, child: photo(i, 1.6)),
      ),
    );
Widget photo(int i, double aspect) {
  final h = .331 / aspect;
  return tile(
    'photos',
    i % 2 * .5 + .001,
    (i ~/ 2) * .5 + [.27, .23, .25, .244][i] - h / 2,
    .496,
    h,
  );
}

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
              'assets/tutorial/$asset.png',
              fit: BoxFit.fill,
              excludeFromSemantics: true,
            ),
          ),
        ),
      ),
    );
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
