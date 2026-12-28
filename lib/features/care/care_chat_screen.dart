import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/data/app_data.dart';
import '../../core/state/app_state.dart';
import '../../core/widgets/widgets.dart';
import 'care_search.dart';
import 'hospital_screen.dart';

const _urgencyText = {
  'emergency': '지금 바로 병원',
  'today': '오늘 안에 진료 권장',
  'soon': '며칠 안에 진료 권장',
  'watch': '집에서 지켜볼 수 있어요',
};

PetorialBadgeTone _toneOf(String? u) => switch (u) {
      'emergency' => PetorialBadgeTone.error,
      'today' || 'soon' => PetorialBadgeTone.warning,
      'watch' => PetorialBadgeTone.success,
      _ => PetorialBadgeTone.brand,
    };

/// 돌봄 상담. 모아 둔 자료 안에서만 답하고, 급하면 병원 찾기 창을 바로 띄워요.
class CareChatScreen extends StatefulWidget {
  const CareChatScreen({super.key, this.question});

  /// 열자마자 물어볼 말
  final String? question;

  @override
  State<CareChatScreen> createState() => _CareChatScreenState();
}

class _Turn {
  _Turn(this.question, this.docId, this.result);
  final String question;
  final String? docId;
  final CareResult result;
  final key = GlobalKey();
}

class _CareChatScreenState extends State<CareChatScreen> {
  static const _key = 'care.chat', _max = 20;
  static const _examples = [
    '우리 애가 초콜릿을 먹었어요', '노란 거 한 번 토했어요', '설사를 해요', //
    '다리를 절어요', '혼자 두면 계속 울어요', '하루에 밥 몇 번 줘요?',
  ];

  late final _store = context.read<AppState>().store;
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _turns = <_Turn>[];
  CareSearch? _search;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final docs = [
        for (final j in await AppData.list('chunks.json'))
          CareDoc(j as Map<String, dynamic>)
      ];
      if (!mounted) return;
      final search = CareSearch(docs);
      setState(() {
        _search = search;
        for (final t in _store.getJsonList(_key)) {
          _turns.add(_make(t['q'] as String, t['id'] as String?));
        }
      });
      final q = widget.question;
      if (q != null && q.isNotEmpty) _ask(q);
      if (_turns.isNotEmpty) _show(_turns.last);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  _Turn _make(String q, String? id) => _Turn(
      q,
      id,
      id != null && _search!.byId.containsKey(id)
          ? _search!.open(id)
          : _search!.search(q));

  void _show(_Turn t) => WidgetsBinding.instance.addPostFrameCallback((_) {
        final c = t.key.currentContext;
        if (c != null) {
          Scrollable.ensureVisible(c,
              duration: AppDurations.of(context, AppDurations.transition));
        }
      });

  void _ask(String text, [String? id]) {
    final q = text.trim();
    if (q.isEmpty || _search == null) return;
    FocusScope.of(context).unfocus();
    _input.clear();
    final t = _make(q, id);
    setState(() {
      _turns.add(t);
      if (_turns.length > _max) _turns.removeAt(0);
    });
    _store.setJson(_key, [
      for (final t in _turns) {'q': t.question, if (t.docId != null) 'id': t.docId}
    ]);
    _show(t);
    final pop = t.result.pop;
    if (pop != null) _openHospitals(pop);
  }

  void _openHospitals(CarePop level) {
    final urgent = level == CarePop.emergency;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.background,
      useSafeArea: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.86,
        maxChildSize: 0.95,
        builder: (ctx, scroll) => ListView(
          controller: scroll,
          padding: AppSpacing.page.copyWith(bottom: 24),
          children: [
            Text(urgent ? '지금 바로 동물병원에 가세요' : '오늘 안에 진료를 받아 보세요',
                style: Theme.of(ctx).textTheme.headlineSmall!.copyWith(
                    color: urgent
                        ? const Color(0xFFB3363E)
                        : AppColors.textPrimary)),
            const SizedBox(height: 6),
            Text(
                urgent
                    ? '출발하기 전에 전화해서 증상을 알려 주세요. 가면서 할 일은 이 창을 닫으면 답변에 있어요.'
                    : '가까운 병원에 전화해서 오늘 진료가 되는지 먼저 물어보세요.',
                style: Theme.of(ctx).textTheme.bodyLarge),
            const SizedBox(height: 16),
            HospitalFinder(urgent: urgent, autoLocate: true),
            const SizedBox(height: 8),
            PetorialSecondaryButton(
                label: '답변 보기', onPressed: () => Navigator.pop(ctx)),
          ],
        ),
      ),
    );
  }

  void _clear() {
    setState(_turns.clear);
    _store.remove(_key);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('돌봄 상담'),
        actions: [
          IconButton(
            tooltip: '동물병원 찾기',
            onPressed: () => context.push('/hospital'),
            icon: const Icon(Icons.local_hospital_outlined),
          ),
          if (_turns.isNotEmpty)
            IconButton(
              tooltip: '대화 지우기',
              onPressed: _clear,
              icon: const Icon(Icons.refresh_rounded),
            ),
        ],
      ),
      body: _failed
          ? PetorialEmptyState.error(
              title: '자료를 불러오지 못했어요', onRetry: _load)
          : SingleChildScrollView(
              controller: _scroll,
              padding: AppSpacing.page.copyWith(top: 8, bottom: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_turns.isEmpty) ...[
                    const SizedBox(height: 12),
                    Text('어떤 게 궁금해요?', style: t.displaySmall),
                    const SizedBox(height: 6),
                    Text('증상, 행동, 음식, 돌봄을 편하게 적어 주세요. 출처가 있는 자료에서만 답을 찾아요.',
                        style: t.bodyLarge!
                            .copyWith(color: AppColors.textSecondary)),
                    const SizedBox(height: 20),
                    _Chips(_examples, _ask),
                  ],
                  for (final turn in _turns)
                    _TurnView(
                      key: turn.key,
                      turn: turn,
                      onAsk: _ask,
                      onHospital: () => _openHospitals(CarePop.emergency),
                    ),
                ],
              ),
            ),
      bottomNavigationBar: Material(
        color: AppColors.surface,
        child: Padding(
          padding:
              EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 14, 10),
              child: Row(children: [
                Expanded(
                  child: TextField(
                    key: const ValueKey('chat-input'),
                    controller: _input,
                    textInputAction: TextInputAction.send,
                    onSubmitted: _ask,
                    decoration:
                        const InputDecoration(hintText: '예) 밥을 안 먹어요'),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  key: const ValueKey('chat-send'),
                  tooltip: '보내기',
                  onPressed: () => _ask(_input.text),
                  style: IconButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      fixedSize: const Size.square(48)),
                  icon: const Icon(Icons.arrow_upward_rounded),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _Chips extends StatelessWidget {
  const _Chips(this.items, this.onTap);
  final List<String> items;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final s in items)
            ActionChip(label: Text(s), onPressed: () => onTap(s)),
        ],
      );
}

class _TurnView extends StatelessWidget {
  const _TurnView({
    super.key,
    required this.turn,
    required this.onAsk,
    required this.onHospital,
  });
  final _Turn turn;
  final void Function(String q, [String? id]) onAsk;
  final VoidCallback onHospital;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final r = turn.result, top = r.top;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: Container(
            margin: const EdgeInsets.only(top: 16, bottom: 12, left: 48),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
            decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(18)),
            child: Text(turn.question,
                style: t.bodyLarge!.copyWith(color: Colors.white)),
          ),
        ),
        if (r.emergency)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: const Color(0xFFFCE9EA),
                borderRadius: BorderRadius.circular(18)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('지금 바로 동물병원에 가세요',
                    style: t.titleLarge!
                        .copyWith(color: const Color(0xFFB3363E))),
                const SizedBox(height: 4),
                Text('출발하기 전에 전화해서 증상을 알려 주세요.', style: t.bodyLarge),
                const SizedBox(height: 12),
                FilledButton(
                  style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFC2414A)),
                  onPressed: onHospital,
                  child: const Text('가까운 병원 찾기'),
                ),
              ],
            ),
          ),
        if (top == null)
          _NotFound(unknownFood: r.note == 'unknown_food')
        else
          _Answer(r, top),
        if (r.related.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text('함께 확인해 보세요', style: t.bodySmall),
          for (final d in r.related)
            Align(
              alignment: Alignment.centerLeft,
              child: ActionChip(
                label: Text(d.title.replaceFirst('먹으면 위험한 음식: ', '')),
                onPressed: () => onAsk(d.title, d.id),
              ),
            ),
        ],
      ],
    );
  }
}

class _NotFound extends StatelessWidget {
  const _NotFound({required this.unknownFood});
  final bool unknownFood;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return PetorialCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(unknownFood ? '이 음식은 자료에 없어요' : '딱 맞는 자료를 찾지 못했어요',
              style: t.titleMedium),
          const SizedBox(height: 6),
          Text(
              unknownFood
                  ? '위험 음식 목록에 없다고 안전한 것은 아니에요. 먹이기 전에 수의사에게 물어봐 주세요.'
                  : '어디가, 언제부터, 어떻게 그런지 조금 더 적어 주세요. 평소와 많이 다르면 수의사에게 연락하세요.',
              style: t.bodyLarge),
        ],
      ),
    );
  }
}

class _Answer extends StatelessWidget {
  const _Answer(this.r, this.c);
  final CareResult r;
  final CareDoc c;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;

    List<Widget> block(String title, Iterable<String?> items,
        {Color color = AppColors.primary}) {
      final list = items.whereType<String>().where((s) => s.isNotEmpty).toList();
      return list.isEmpty
          ? const []
          : [
              const SizedBox(height: 12),
              Text(title, style: t.titleMedium),
              const SizedBox(height: 6),
              BulletList(list, color: color),
            ];
    }

    List<Widget> vet(List<Widget> kids) => kids.isEmpty
        ? const []
        : [
            Container(
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
              decoration: BoxDecoration(
                  color: const Color(0xFFFFF1E4),
                  borderRadius: BorderRadius.circular(16)),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: kids),
            ),
          ];

    final (label, tone) = c.type == 'toxic_food' && r.askFood
        ? ('먹이면 안 돼요', PetorialBadgeTone.error)
        : r.emergency
            ? (_urgencyText['emergency']!, PetorialBadgeTone.error)
            : c.urgency != null && !r.infoOnly && r.note != 'unknown_eaten'
                ? (_urgencyText[c.urgency] ?? '', _toneOf(c.urgency))
                : ('알아 두면 좋아요', PetorialBadgeTone.brand);

    return PetorialCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PetorialBadge(label, tone: tone),
          const SizedBox(height: 8),
          Text(c.title, style: t.titleLarge),
          if (r.askFood && c.type == 'toxic_food')
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: NoteBox('이미 먹었다면 먹은 양과 시간을 확인하고 동물병원에 연락하세요.',
                  color: AppColors.peach),
            ),
          if (r.note == 'unknown_eaten')
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: NoteBox(
                  '무엇이 위험한지 자료에서 바로 확인하지 못했어요. 안전하다는 뜻이 아니에요. 먹은 것과 양을 적어 병원에 전화해 물어보세요.',
                  color: AppColors.peach),
            ),
          ..._body(t, block, vet),
          const SizedBox(height: 12),
          for (final s in c.sources) SourceLink(s.title, s.url),
          Text('진단이나 처방이 아닌 일반 정보예요. 아직 수의사 감수 전이에요.', style: t.bodySmall),
        ],
      ),
    );
  }

  List<Widget> _body(
    TextTheme t,
    List<Widget> Function(String, Iterable<String?>, {Color color}) block,
    List<Widget> Function(List<Widget>) vet,
  ) {
    if (c.type == 'symptom' || c.type == 'behavior') {
      final intro = c.text
          .split('\n\n')
          .map((p) => p.trim())
          .where((p) =>
              p.isNotEmpty && !p.startsWith('#') && !p.startsWith('응급도:'))
          .firstOrNull;
      final home = [
        if (intro != null &&
            !RegExp('^(가능한 원인|지금 할 일|하지 말 것|이럴 땐)').hasMatch(intro)) ...[
          const SizedBox(height: 6),
          Text(intro, style: t.bodyLarge),
        ],
        ...block(c.id == 'sym_poison' ? '예를 들면 이런 것이 위험해요' : '이럴 수 있어요',
            c.list('causes')),
        ...block('지금 할 일', c.list('do'), color: AppColors.success),
      ];
      final dont =
          block('하지 말 것', c.list('dont'), color: AppColors.error);
      final go = vet(block('이럴 땐 병원에 가요', c.list('see_vet_if'),
          color: AppColors.warning));
      // 응급인데 '지켜보기'용 자료면 병원 기준을 먼저 보여 줘요
      return r.emergency && c.urgency != 'emergency'
          ? [...go, ...dont]
          : [...home, ...dont, ...go];
    }
    final x = c.map('toxic');
    if (x != null) {
      final now = vet(block(
          r.askFood ? '먹었다면 이렇게 해요' : '지금 할 일', [x['advice'] as String?],
          color: AppColors.warning));
      final why = [
        ...block('왜 위험해요', [x['cause'] as String?, x['note'] as String?]),
        ...block('나타날 수 있는 증상',
            ((x['symptoms'] as List?) ?? const []).map((e) => '$e')),
      ];
      return r.askFood ? [...why, ...now] : [...now, ...why];
    }
    final plants = c.map('plants');
    if (plants != null) {
      return [
        for (final p in (plants['items'] as List).cast<Map<String, dynamic>>())
          if (r.plant == null || p['name'] == r.plant)
            ...block('${p['name']}${p['risk'] == 'high' ? ' (위험 높음)' : ''}', [
              if (p['toxin'] != null) '성분: ${p['toxin']}',
              if (p['symptoms'] != null)
                '증상: ${(p['symptoms'] as List).join(', ')}',
              p['note'] as String?,
            ]),
        if (r.plant == null)
          ...block('아직 확인하지 못한 식물 (안전하다는 뜻이 아니에요)',
              [(plants['unchecked'] as List).join(', ')]),
      ];
    }
    final sections = c.json['sections'] as List?;
    if (sections != null) {
      return [
        for (final s in sections.cast<Map<String, dynamic>>())
          ...block('${s['h']}', (s['items'] as List).map((e) => '$e')),
      ];
    }
    return [
      const SizedBox(height: 10),
      BulletList([
        for (final l in c.text.split('\n'))
          if (l.trim().isNotEmpty &&
              !l.startsWith('# ') &&
              !l.startsWith('응급도:'))
            l.replaceFirst(RegExp(r'^-\s*'), '')
      ]),
    ];
  }
}
