import 'dart:convert';
import 'curriculum.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/state/app_state.dart';
import '../../core/widgets/petorial_controls.dart';
import 'tutorial_progress.dart';

const ink = Color(0xff161618);
const leaf = Color(0xffff572b);
const paper = Color(0xffffffff);
const line = Color(0xffefeff1);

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
  int? selected;
  String? lastPet;
  int get chapter => selected ?? context.read<TutorialProgress>().next ~/ 7;
  int count(int c) => done.where((i) => i ~/ 7 == c).length;
  String name = '';

  Future<void> detail(int i) async {
    final pet = context.read<TutorialProgress>().storageKey;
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
                        child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 50),
                            child: Text('오늘의 미션',
                                style: subhead, textAlign: TextAlign.center)),
                      ),
                      const Positioned(
                        left: 6,
                        top: 14,
                        child: BackButton(color: ink),
                      ),
                    ],
                  ),
                  scene([0, 0, 1, 3, 3, 2, 0][i % 7]),
                  Padding(
                    padding: const EdgeInsets.all(23),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                            '${chapters[i ~/ 7]}    ${i % 7 + 1} / 7   ·   ${lesson.$1}',
                            style: caption),
                        const SizedBox(height: 8),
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
    if (changed != true ||
        !mounted ||
        pet != context.read<TutorialProgress>().storageKey) {
      return;
    }
    await context.read<TutorialProgress>().toggle(i);
    if (mounted &&
        context
                .read<TutorialProgress>()
                .done
                .where((n) => n ~/ 7 == i ~/ 7)
                .length ==
            7) setState(() => selected = null);
  }

  final _search = TextEditingController();
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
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
              style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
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
      0xff43836b,
      0xffd57139,
      0xff287ecb,
      0xffbf6630,
      0xff198478,
      0xff8c6842,
      0xffce5488,
    ];
    final tint = Color(colors[i % 7]);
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
        child: Icon(icons[i % 7], color: tint, size: 22),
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
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 94),
        children: children,
      );
  Widget home(int next) {
    final app = context.watch<AppState>();
    final dog = app.activeDog;
    final since = dog?.adoptedAt;
    final picture = dog?.photoBase64;
    Widget fallback() =>
        Image.asset('assets/tutorial/park.png', fit: BoxFit.cover);
    return page([
      InkWell(
          onTap: () => context.push('/dogs'),
          child: Row(children: [
            Flexible(
                flex: 8,
                child: Text(name.isEmpty ? '우리 집 미리보기' : '$name의 하루',
                    style: headline.copyWith(fontSize: 26),
                    overflow: TextOverflow.ellipsis)),
            const Icon(Icons.keyboard_arrow_down_rounded),
          ])),
      if (name.isEmpty)
        TextButton.icon(
            onPressed: () => context.push('/dogs/new'),
            icon: const Icon(Icons.add),
            label: const Text('새 가족 등록하기'))
      else
        Text(
            since == null
                ? '반려견 프로필 관리'
                : '함께한 지 ${math.max(1, DateUtils.dateOnly(DateTime.now()).difference(DateUtils.dateOnly(since)).inDays + 1)}일',
            style: body),
      const SizedBox(height: 14),
      ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: AspectRatio(
              aspectRatio: 1.95,
              child: picture == null || picture.isEmpty
                  ? fallback()
                  : Image.memory(base64Decode(picture),
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => fallback()))),
      const SizedBox(height: 17),
      Text(done.length == 49 ? '모든 미션 완료' : '오늘의 미션',
          style: caption.copyWith(fontSize: 14.5)),
      const SizedBox(height: 5),
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(child: Text(lessons[next].$2, style: headline)),
        Text('${done.length} / 49', style: body)
      ]),
      const SizedBox(height: 12),
      LinearProgressIndicator(
          value: done.length / 49,
          minHeight: 8,
          borderRadius: BorderRadius.circular(8),
          color: leaf,
          backgroundColor: const Color(0xffe5e5e8)),
      const SizedBox(height: 16),
      action(done.length == 49 ? '마지막 미션 보기' : '미션 시작하기', () => detail(next)),
      const SizedBox(height: 18),
      if (name.isNotEmpty)
        _Today(key: ValueKey(dog!.id), id: dog.id)
      else
        const Text('등록 전에는 미리 본 기록이 따로 저장돼요.', style: small),
      const SizedBox(height: 18),
      const Text('먼저 확인해요', style: subhead),
      const SizedBox(height: 8),
      Wrap(spacing: 6, children: [
        for (final i in [7, 8, 10, 21, 27])
          ActionChip(label: Text(lessons[i].$2), onPressed: () => detail(i))
      ]),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(child: Text(chapters[next ~/ 7], style: subhead)),
          TextButton(
            onPressed: () => context.go('/post/roadmap'),
            child: const Text('로드맵 보기  ›', style: caption),
          ),
        ],
      ),
      group([
        for (final completed in [false, true])
          for (int i = next ~/ 7 * 7; i < next ~/ 7 * 7 + 7; i++)
            if (done.contains(i) == completed) row(i),
      ]),
      TextButton(
          onPressed: () => context.go('/post/home/record'),
          child: const Text('우리의 기록 보기  ›')),
    ]);
  }

  Widget guide() {
    final results = [
      for (final (i, lesson) in lessons.indexed)
        if ([lesson.$1, lesson.$2, lesson.$3, lesson.$4, ...lesson.$5]
            .join(' ')
            .contains(query.trim()))
          row(i),
    ];
    return page([
      const Text('돌봄 가이드', style: headline),
      const SizedBox(height: 18),
      TextField(
        controller: _search,
        onChanged: (v) => setState(() => query = v),
        decoration: InputDecoration(
          hintText: '무엇이 궁금하세요?',
          suffixIcon: query.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() {
                        _search.clear();
                        query = '';
                      })),
          prefixIcon: const Icon(Icons.search_rounded),
          filled: true,
          fillColor: const Color(0xfff4f4f6),
          border: OutlineInputBorder(
            borderSide: BorderSide.none,
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      const SizedBox(height: 18),
      if (query.isEmpty) ...[
        Wrap(spacing: 8, children: [
          for (final term in ['간식', '접종', '배변', '산책'])
            ActionChip(
                label: Text(term),
                onPressed: () => setState(() {
                      _search.text = term;
                      query = term;
                    }))
        ]),
        const SizedBox(height: 16),
        ClipRRect(
          borderRadius: BorderRadius.circular(23),
          child: AspectRatio(aspectRatio: 2.5, child: photo(2, 2.5)),
        ),
        const SizedBox(height: 22),
        const Text('바로 도움받기', style: subhead),
        const SizedBox(height: 14),
        Row(children: [
          for (final (icon, label, path) in const [
            (Icons.chat_bubble_outline_rounded, '돌봄 상담', '/chat'),
            (Icons.local_hospital_outlined, '동물병원', '/hospital'),
            (Icons.receipt_long_outlined, '양육비 기록', '/cost'),
          ])
            Expanded(
              child: InkWell(
                key: ValueKey('help$path'),
                borderRadius: BorderRadius.circular(18),
                onTap: () => context.push(path),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(children: [
                    PetorialIconBox(icon, size: 42),
                    const SizedBox(height: 8),
                    Text(label,
                        style: small.copyWith(
                            color: ink, fontWeight: FontWeight.w600)),
                  ]),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 18),
      ],
      Text(
        query.isEmpty ? '주제별 가이드' : '검색 결과 ${results.length}개',
        style: subhead,
      ),
      const SizedBox(height: 14),
      if (results.isEmpty)
        const Text('일치하는 주제가 없어요. 다른 단어로 검색해 보세요.', style: body)
      else if (query.trim().isEmpty)
        for (final (j, title) in chapters.indexed) ...[
          Card(
              elevation: 0,
              color: Colors.white,
              clipBehavior: Clip.antiAlias,
              child: ExpansionTile(
                  shape: const Border(),
                  title: Text(title, style: subhead),
                  subtitle: Text('${lessons[j * 7].$2} 외 6개', style: small),
                  children: [for (int n = j * 7; n < j * 7 + 7; n++) row(n)])),
          const SizedBox(height: 6)
        ]
      else
        group(results),
    ]);
  }

  Widget pet() => ListView(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              heading('우리의 기록', '전체 여정'),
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
                Text('전체 발자국  ·  ${done.length} / 49', style: caption),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (int i = 0; i < 7; i++)
                      Icon(
                        Icons.pets,
                        color: count(i) == 7 ? leaf : line,
                        size: 22,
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
                for (int i = 0; i < lessons.length; i++)
                  if (done.contains(i)) row(i),
              ],
            ),
          ),
        ],
      );

  Future<void> chooseChapter() async {
    final c = await showModalBottomSheet<int>(
        context: context,
        showDragHandle: true,
        backgroundColor: paper,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (ctx) => SafeArea(
                child: SingleChildScrollView(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('양육 로드맵', style: headline),
              const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text('순서와 관계없이 필요한 곳부터 시작하세요.', style: small)),
              for (final (j, title) in chapters.indexed)
                ListTile(
                    selected: j == chapter,
                    leading: stamp('${j + 1}'),
                    title: Text(title),
                    subtitle: Text(
                        '${lessons[j * 7].$2}  ·  ${lessons[j * 7 + 1].$2}'),
                    trailing: pill('${count(j)} / 7'),
                    onTap: () => Navigator.pop(ctx, j)),
            ]))));
    if (c != null && mounted) setState(() => selected = c);
  }

  Widget map() {
    final start = chapter * 7;
    final next = List.generate(7, (i) => i)
        .firstWhere((i) => !done.contains(start + i), orElse: () => 6);
    return Column(children: [
      Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          child: Row(children: [
            IconButton(
                tooltip: '이전 챕터',
                onPressed: chapter == 0
                    ? null
                    : () => setState(() => selected = chapter - 1),
                icon: const Icon(Icons.chevron_left_rounded)),
            Expanded(
                child: InkWell(
                    onTap: chooseChapter,
                    borderRadius: BorderRadius.circular(20),
                    child: Column(children: [
                      Text('챕터  ${chapter + 1} / 7   ·   전체 보기',
                          style: caption),
                      FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(chapters[chapter], style: headline)),
                    ]))),
            pill('${count(chapter)} / 7'),
            IconButton(
                tooltip: '다음 챕터',
                onPressed: chapter == 6
                    ? null
                    : () => setState(() => selected = chapter + 1),
                icon: const Icon(Icons.chevron_right_rounded)),
          ])),
      Expanded(child: LayoutBuilder(builder: (context, box) {
        const points = [
          Offset(.46, .925),
          Offset(.613, .793),
          Offset(.396, .685),
          Offset(.19, .578),
          Offset(.54, .425),
          Offset(.276, .351),
          Offset(.512, .28)
        ];
        final w = box.maxWidth, h = math.max(box.maxHeight, w * 1.67);
        final dx = w * points[next].dx, dy = h * points[next].dy;
        final onRight = dx < w * .53;
        final labelWidth = math.min(141.0, (onRight ? w - dx : dx) - 39);
        return SingleChildScrollView(
            primary: false,
            key: ValueKey((chapter, lastPet, next)),
            reverse: next < 4,
            child: SizedBox(
                width: w,
                height: h,
                child: Stack(children: [
                  Positioned.fill(
                      child: Image.asset('assets/tutorial/valley.png',
                          fit: BoxFit.fill)),
                  if (count(chapter) < 7) ...[
                    Positioned(
                        left: (onRight ? dx - 102 : dx + 30)
                            .clamp(0, w - 75)
                            .toDouble(),
                        top: dy - 58,
                        child: IgnorePointer(
                            child: Transform.flip(
                                flipX: !onRight, child: sprite(3, 74, 74)))),
                    Positioned(
                        left: onRight ? dx + 37 : dx - labelWidth - 37,
                        top: dy - 22,
                        width: labelWidth,
                        child: Material(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            elevation: 1,
                            shadowColor: Colors.black26,
                            child: InkWell(
                                onTap: () => detail(start + next),
                                child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 10, horizontal: 7),
                                    child: Text(lessons[start + next].$2,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 13,
                                            color: ink))))))
                  ],
                  for (final (i, p) in points.indexed)
                    Positioned(
                        left: w * p.dx - 36,
                        top: h * p.dy - 26,
                        child: stone(i, next, start + i))
                ])));
      })),
    ]);
  }

  Widget stone(int i, int next, int id) {
    final checked = done.contains(id), active = i == next && !checked;
    return Semantics(
        label: lessons[id].$2,
        button: true,
        child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => detail(id),
            child: SizedBox(
                width: 72,
                height: 52,
                child: Center(
                    child: Container(
                        width: active ? 70 : 60,
                        height: active ? 49 : 41,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                            shape: BoxShape.rectangle,
                            borderRadius:
                                BorderRadius.all(Radius.elliptical(36, 25)),
                            gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: checked
                                    ? const [
                                        Color(0xfff1ffdb),
                                        Color(0xffb9e49a)
                                      ]
                                    : active
                                        ? const [
                                            Color(0xffffad55),
                                            Color(0xffff501e)
                                          ]
                                        : const [
                                            Color(0xffffffff),
                                            Color(0xffe8ddd2)
                                          ]),
                            boxShadow: [
                              BoxShadow(
                                  color: checked
                                      ? const Color(0xff81b06e)
                                      : active
                                          ? const Color(0xffdb4819)
                                          : const Color(0xffb29d8b),
                                  offset: const Offset(0, 5)),
                              const BoxShadow(
                                  color: Color(0x65000000),
                                  blurRadius: 9,
                                  offset: Offset(0, 9))
                            ]),
                        child: checked
                            ? const Icon(Icons.check_rounded,
                                size: 23, color: Color(0xff378037))
                            : Text('${i + 1}',
                                style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: active ? 26 : 21,
                                    color: active
                                        ? Colors.white
                                        : const Color(0xff59504c))))))));
  }

  @override
  Widget build(BuildContext context) {
    final progress = context.watch<TutorialProgress>();
    if (lastPet != progress.storageKey) {
      lastPet = progress.storageKey;
      selected = null;
    }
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
                TutorialPage.roadmap => map(),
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

class _Today extends StatefulWidget {
  const _Today({required this.id, super.key});
  final String id;
  @override
  State<_Today> createState() => _TodayState();
}

class _TodayState extends State<_Today> {
  String get keyName => 'tutorial.daily.${widget.id}';
  String get date => DateTime.now().toIso8601String().split('T').first;
  @override
  Widget build(BuildContext context) {
    final store = context.read<AppState>().store;
    final values = store.getJson(keyName);
    final tasks = List<String>.from(values?['tasks'] ?? ['아침 식사', '저녁 산책']);
    final checked = values?['date'] == date
        ? List<int>.from(values?['checked'] ?? [])
        : <int>[];
    void save() {
      store
          .setJson(keyName, {'date': date, 'tasks': tasks, 'checked': checked});
      setState(() {});
    }

    return Column(children: [
      Row(children: [
        const Expanded(child: Text('오늘 할 일', style: subhead)),
        IconButton(
            tooltip: '할 일 추가',
            onPressed: () async {
              String text = '';
              final title = await showDialog<String>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                          title: const Text('매일 할 일 추가'),
                          content: TextField(
                              autofocus: true,
                              maxLength: 30,
                              onChanged: (v) => text = v.trim()),
                          actions: [
                            TextButton(
                                onPressed: () => Navigator.pop(ctx),
                                child: const Text('취소')),
                            TextButton(
                                onPressed: () => Navigator.pop(ctx, text),
                                child: const Text('추가'))
                          ]));
              if (mounted &&
                  title != null &&
                  title.isNotEmpty &&
                  !tasks.contains(title)) {
                tasks.add(title);
                save();
              }
            },
            icon: const Icon(Icons.add))
      ]),
      for (final (i, task) in tasks.indexed) ...[
        ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            horizontalTitleGap: 5,
            leading: Icon(
                checked.contains(i)
                    ? Icons.check_circle
                    : Icons.circle_outlined,
                color: checked.contains(i) ? leaf : ink),
            title: Text(task,
                style: TextStyle(
                    fontSize: 14.5,
                    decoration: checked.contains(i)
                        ? TextDecoration.lineThrough
                        : null)),
            trailing: PopupMenuButton<String>(
                icon: const Icon(Icons.more_horiz),
                itemBuilder: (_) => [
                      const PopupMenuItem(
                          value: 'remove', child: Text('할 일 삭제'))
                    ],
                onSelected: (_) {
                  tasks.removeAt(i);
                  checked.remove(i);
                  for (int j = 0; j < checked.length; j++) {
                    if (checked[j] > i) checked[j]--;
                  }
                  save();
                }),
            onTap: () {
              if (!checked.remove(i)) checked.add(i);
              save();
            }),
        const Divider(height: 1, color: line)
      ]
    ]);
  }
}

const lavender = Color(0xffffeee9);
const headline = TextStyle(
  fontSize: 23,
  fontWeight: FontWeight.w800,
  color: ink,
  letterSpacing: -1.1,
);
const subhead = TextStyle(
  fontSize: 16.5,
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
                child: Icon(Icons.grass, color: leaf, size: 22),
              ),
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 11),
                  child: Text(title, style: headline),
                ),
              ),
              const RotatedBox(
                quarterTurns: 1,
                child: Icon(Icons.grass, color: leaf, size: 22),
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
