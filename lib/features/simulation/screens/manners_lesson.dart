import 'package:flutter/material.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../controller/sim_controller.dart';
import '../data/walk_manners.dart';

/// 집 소파를 누르면 뜨는 산책 예절 공부: 카드로 읽고 → 퀴즈로 확인
class MannersLessonOverlay extends StatefulWidget {
  const MannersLessonOverlay({super.key, required this.c});
  final SimController c;

  @override
  State<MannersLessonOverlay> createState() => _MannersLessonOverlayState();
}

class _MannersLessonOverlayState extends State<MannersLessonOverlay> {
  /// 0 ~ cards-1: 카드, 그다음 퀴즈, 마지막은 결과
  int page = 0;
  int? picked;
  int correct = 0;

  int get cards => mannersCards.length;
  int get quizzes => mannersQuiz.length;
  bool get inQuiz => page >= cards && page < cards + quizzes;
  bool get done => page >= cards + quizzes;

  void _next() {
    setState(() {
      if (inQuiz && picked == mannersQuiz[page - cards].answer) correct++;
      picked = null;
      page++;
      if (done) widget.c.finishMannersQuiz(correct);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    return PointerInterceptor(
      child: Container(
        color: Colors.black45,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Material(
            color: PetColors.cream,
            borderRadius: BorderRadius.circular(26),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Text('🛋️', style: TextStyle(fontSize: 26)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '소파에서 산책 예절 공부',
                          style: AppTheme.display(19, color: PetColors.brown),
                        ),
                      ),
                      IconButton(
                        onPressed: c.closeManners,
                        icon: const Icon(Icons.close),
                        tooltip: '닫기',
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  _Dots(total: cards + quizzes, at: page),
                  const SizedBox(height: 12),
                  if (page < cards) ..._card(mannersCards[page]),
                  if (inQuiz) ..._quiz(page - cards, mannersQuiz[page - cards]),
                  if (done) ..._result(c),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _card(MannersCard card) => [
    if (page == 0)
      Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Text(
          '핵심: $mannersCore',
          style: TextStyle(fontWeight: FontWeight.w800, height: 1.4),
        ),
      ),
    Text(
      '${card.emoji} ${card.title}',
      style: AppTheme.display(18, color: PetColors.brown),
    ),
    const SizedBox(height: 8),
    for (final l in card.lines)
      Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: Text(l, style: const TextStyle(fontSize: 13.5, height: 1.45)),
      ),
    const SizedBox(height: 10),
    Row(
      children: [
        if (page > 0)
          TextButton(
            onPressed: () => setState(() => page--),
            child: const Text('이전'),
          ),
        const Spacer(),
        _Primary(label: page == cards - 1 ? '퀴즈 풀기 ✏️' : '다음', onTap: _next),
      ],
    ),
  ];

  List<Widget> _quiz(int i, MannersQuiz q) => [
    Text(
      '퀴즈 ${i + 1} / $quizzes',
      style: const TextStyle(
        fontWeight: FontWeight.w800,
        color: PetColors.orangeDeep,
      ),
    ),
    const SizedBox(height: 4),
    Text(q.q, style: AppTheme.display(17, color: PetColors.brown)),
    const SizedBox(height: 10),
    for (var k = 0; k < q.choices.length; k++)
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
          color: picked == null
              ? PetColors.tile
              : k == q.answer
              ? const Color(0xFFDDF5E6)
              : k == picked
              ? const Color(0xFFFFE1DC)
              : PetColors.tile,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: picked == null ? () => setState(() => picked = k) : null,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Text(
                    picked == null
                        ? '${k + 1}'
                        : k == q.answer
                        ? '✅'
                        : k == picked
                        ? '❌'
                        : '${k + 1}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      q.choices[k],
                      style: const TextStyle(fontSize: 13.5),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    if (picked != null) ...[
      Text(
        '${picked == q.answer ? '정답! ' : '아쉬워요. '}${q.why}',
        style: TextStyle(
          fontWeight: FontWeight.w700,
          color: picked == q.answer ? PetColors.mint : PetColors.orangeDeep,
          height: 1.4,
        ),
      ),
      const SizedBox(height: 10),
      Align(
        alignment: Alignment.centerRight,
        child: _Primary(
          label: i == quizzes - 1 ? '결과 보기' : '다음 문제',
          onTap: _next,
        ),
      ),
    ],
  ];

  List<Widget> _result(SimController c) => [
    Text(
      correct == quizzes ? '🏆' : '🐾',
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 44),
    ),
    Text(
      '$quizzes문제 중 $correct개 맞혔어요',
      textAlign: TextAlign.center,
      style: AppTheme.display(20, color: PetColors.brown),
    ),
    const SizedBox(height: 6),
    Text(
      '최고 점수 ${c.s.mannersQuizBest}/$quizzes · 산책 예절 ${c.s.walkManners.round()}점',
      textAlign: TextAlign.center,
      style: const TextStyle(fontWeight: FontWeight.w700),
    ),
    const SizedBox(height: 4),
    const Text(
      '산책을 나가면 마주 오는 사람과 강아지가 있어요. 배운 대로 해 봐요!',
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: 12.5, color: Colors.black54),
    ),
    const SizedBox(height: 14),
    Row(
      children: [
        TextButton(
          onPressed: () => setState(() {
            page = 0;
            correct = 0;
            picked = null;
          }),
          child: const Text('처음부터 다시'),
        ),
        const Spacer(),
        _Primary(label: '좋아요', onTap: c.closeManners),
      ],
    ),
  ];
}

class _Primary extends StatelessWidget {
  const _Primary({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => FilledButton(
    style: FilledButton.styleFrom(
      backgroundColor: PetColors.orange,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    onPressed: onTap,
    child: Text(label, style: AppTheme.display(15)),
  );
}

class _Dots extends StatelessWidget {
  const _Dots({required this.total, required this.at});
  final int total;
  final int at;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var i = 0; i < total; i++)
        Expanded(
          child: Container(
            height: 4,
            margin: const EdgeInsets.symmetric(horizontal: 1.5),
            decoration: BoxDecoration(
              color: i <= at ? PetColors.orange : Colors.black12,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
    ],
  );
}
