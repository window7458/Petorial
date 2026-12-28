import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/models/app_mode.dart';
import '../../core/models/dog.dart';
import '../../core/models/user_profile.dart';
import '../../core/state/app_state.dart';
import '../../core/widgets/widgets.dart';
import '../cost/pet_cost.dart';
import '../simulation/data/breed_profiles.dart';
import '../simulation/data/breeds.dart';
import 'breed_match.dart';

/// 견종 찾기: 질문 5개 → 추천 3종(또는 전체) → 견종 자세히 → 이름 짓고 시작.
/// 여기서 고른 견종이 시뮬레이션이 끝날 때까지 그대로 가요.
class MatchScreen extends StatefulWidget {
  const MatchScreen({super.key});

  @override
  State<MatchScreen> createState() => _MatchScreenState();
}

class _MatchScreenState extends State<MatchScreen> {
  static const _key = 'match.answers';

  late final AppState _app = context.read<AppState>();
  late Future<List<BreedTraitsInfo>> _breeds = BreedTraitsInfo.loadAll();
  final _answers = <String, String>{};
  int _step = 0;
  bool _all = false;

  bool get _done => matchQuestions.every((q) => _answers.containsKey(q.id));

  @override
  void initState() {
    super.initState();
    final saved = _app.store.getJson(_key) ?? const {};
    for (final q in matchQuestions) {
      final v = saved[q.id];
      if (q.options.any((o) => o.$1 == v)) _answers[q.id] = v as String;
    }
    _step = _done ? matchQuestions.length : 0;
  }

  void _pick(MatchQuestion q, String v) {
    setState(() {
      _answers[q.id] = v;
      _step++;
    });
    _app.store.setString(_key, jsonEncode(_answers));
  }

  void _back() {
    if (_all) {
      setState(() => _all = false);
    } else if (_step > 0 && _step < matchQuestions.length) {
      setState(() => _step--);
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppMode.preAdoption.homePath);
    }
  }

  void _openBreed(String id, [BreedMatch? match]) =>
      Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => BreedDetailScreen(breedId: id, match: match)));

  @override
  Widget build(BuildContext context) {
    final asking = _step < matchQuestions.length;
    return PopScope(
      canPop: !_all && (_step == 0 || !asking),
      onPopInvoked: (did) {
        if (!did) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: BackButton(onPressed: _back),
          title: Text(asking ? '나와 맞는 견종 찾기' : '추천 결과'),
        ),
        body: asking
            ? _question(matchQuestions[_step])
            : PetorialAsyncView<List<BreedTraitsInfo>>(
                future: _breeds,
                onRetry: () =>
                    setState(() => _breeds = BreedTraitsInfo.loadAll()),
                builder: (context, all) => _result(all),
              ),
      ),
    );
  }

  Widget _question(MatchQuestion q) {
    final t = Theme.of(context).textTheme;
    return ListView(
      padding: AppSpacing.page.copyWith(top: 8, bottom: 24),
      children: [
        PetorialProgressBar(value: (_step + 1) / matchQuestions.length),
        const SizedBox(height: 8),
        Text('질문 ${_step + 1} / ${matchQuestions.length}',
            style: t.bodyMedium!.copyWith(
                color: AppColors.primary, fontWeight: FontWeight.w700)),
        const SizedBox(height: 20),
        Text(q.text, style: t.displaySmall),
        const SizedBox(height: 20),
        for (final (v, label) in q.options) ...[
          PetorialCard(
            key: ValueKey('match-${q.id}-$v'),
            selected: _answers[q.id] == v,
            onTap: () => _pick(q, v),
            child: Row(children: [
              Expanded(child: Text(label, style: t.titleMedium)),
              const SizedBox(width: 8),
              Icon(
                  _answers[q.id] == v
                      ? Icons.check_circle_rounded
                      : Icons.circle_outlined,
                  size: 25,
                  color: _answers[q.id] == v
                      ? AppColors.primary
                      : AppColors.trackDark),
            ]),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 8),
        Text('집, 외출 시간, 반려 경험은 프로필에 적은 내용을 써요.', style: t.bodySmall),
      ],
    );
  }

  Widget _result(List<BreedTraitsInfo> all) {
    final t = Theme.of(context).textTheme;
    final p = _app.profile ?? const UserProfile(nickname: '');
    final ranked = BreedMatch.rank(all, _answers, p);
    return ListView(
      padding: AppSpacing.page.copyWith(top: 8, bottom: 32),
      children: [
        PetorialSegmented<bool>(
          values: const [false, true],
          selected: _all,
          labelOf: (v) => v ? '전체 견종' : '추천 3종',
          onChanged: (v) => setState(() => _all = v),
        ),
        const SizedBox(height: 20),
        Text(_all ? '잘 맞는 순서예요' : '${p.nickname}님과 잘 맞는 견종이에요',
            style: t.headlineSmall),
        const SizedBox(height: 4),
        Text('같은 견종이라도 성격은 아이마다 달라요.', style: t.bodyMedium),
        const SizedBox(height: 16),
        if (!_all) ...[
          if (p.awayHours != AwayHours.under4)
            const NoteBox(
                '혼자 있는 시간이 긴 편이에요. 성견도 혼자 두는 시간은 최대 4시간 정도가 권장돼요. 함께 돌볼 사람이나 펫시터를 먼저 생각해 주세요.',
                color: AppColors.peach),
          if (_answers['noise'] == 'high')
            const NoteBox('짖음은 견종별 자료가 없어서 점수에 넣지 않았어요. 입양 전에 꼭 직접 만나 확인해 주세요.'),
        ],
        for (final (i, m) in ranked.take(_all ? ranked.length : 3).indexed) ...[
          _all
              ? _BreedRow(match: m, onTap: () => _openBreed(m.info.id, m))
              : _BreedCard(
                  rank: i + 1,
                  match: m,
                  onTap: () => _openBreed(m.info.id, m)),
          const SizedBox(height: 12),
        ],
        PetorialCard(
          onTap: () => _openBreed('mix'),
          child: Row(children: [
            const _Photo('mix', 64),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('믹스견도 좋은 가족이에요', style: t.titleMedium),
                  Text('크기와 성격이 아이마다 달라서 점수는 매기지 않아요', style: t.bodyMedium),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded),
          ]),
        ),
        const SizedBox(height: 16),
        TextButton(
          onPressed: () => setState(() {
            _answers.clear();
            _step = 0;
            _all = false;
          }),
          child: const Text('다시 답하기'),
        ),
        SourceLink(breedSource.title, breedSource.url),
        Text('비교 기준은 펫토리얼이 정한 참고용이에요.', style: t.bodySmall),
      ],
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo(this.id, this.size);
  final String id;
  final double size;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.24),
        child: Image.asset('assets/breeds/$id.webp',
            width: size, height: size, fit: BoxFit.cover),
      );
}

PetorialBadge _badge(BreedMatch m) => PetorialBadge(m.label,
    tone: m.score >= 65
        ? PetorialBadgeTone.success
        : PetorialBadgeTone.warning);

class _BreedCard extends StatelessWidget {
  const _BreedCard(
      {required this.rank, required this.match, required this.onTap});
  final int rank;
  final BreedMatch match;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final notes = [
      for (final c in match.care.take(2)) (false, c),
      for (final g in match.good.take(match.care.isEmpty ? 3 : 2)) (true, g),
    ];
    return PetorialCard(
      key: ValueKey('match-result-$rank'),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            _Photo(match.info.id, 88),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _badge(match),
                  const SizedBox(height: 6),
                  Text(match.info.breed.name, style: t.titleLarge),
                  Text(
                      '한 달 약 ${PetCost.won(PetCost.monthlyTotal(match.info.id))}',
                      style: t.bodyMedium),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded),
          ]),
          const SizedBox(height: 12),
          for (final (ok, text) in notes)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      ok
                          ? Icons.check_circle_rounded
                          : Icons.info_outline_rounded,
                      size: 17,
                      color: ok ? AppColors.success : AppColors.warning,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Text(text,
                          style: t.bodyMedium!
                              .copyWith(color: AppColors.textPrimary))),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _BreedRow extends StatelessWidget {
  const _BreedRow({required this.match, required this.onTap});
  final BreedMatch match;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => PetorialCard(
        onTap: onTap,
        child: Row(children: [
          _Photo(match.info.id, 56),
          const SizedBox(width: 14),
          Expanded(
            child: Text(match.info.breed.name,
                style: Theme.of(context).textTheme.titleMedium),
          ),
          _badge(match),
          const Icon(Icons.chevron_right_rounded),
        ]),
      );
}

/// 견종 자세히: 특징·말썽·건강·비용을 보고 "이 아이와 살아보기"
class BreedDetailScreen extends StatefulWidget {
  const BreedDetailScreen({super.key, required this.breedId, this.match});
  final String breedId;
  final BreedMatch? match;

  @override
  State<BreedDetailScreen> createState() => _BreedDetailScreenState();
}

class _BreedDetailScreenState extends State<BreedDetailScreen> {
  static const _tabs = ['성격·건강', '키우는 법', '비용'];
  int _tab = 0;

  String get breedId => widget.breedId;
  BreedMatch? get match => widget.match;

  Future<void> _start(BuildContext context) async {
    final name = await PetorialModal.show<String>(context,
        title: '이름을 지어 주세요', child: const _NameForm());
    if (name == null || !context.mounted) return;
    final app = context.read<AppState>();
    final breed = breedById(breedId);
    // 가상 강아지는 한 마리만 있어요
    for (final d in app.virtualDogs) {
      await app.removeDog(d.id);
    }
    final now = DateTime.now();
    final dog = await app.addDog(Dog(
      id: '',
      name: name,
      breed: breed.name,
      size: sizeOfBreed(breed.name),
      birthday: DateTime(now.year, now.month - 3, 1),
      isVirtual: true,
    ));
    await app.selectDog(dog.id);
    if (context.mounted) context.go(AppMode.preAdoption.homePath);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final b = breedById(breedId);
    final p = profileOf(breedId);
    final facts = match?.info.facts ?? [('크기', b.size), ('몸무게', b.weight)];
    final costs = PetCost.monthly(breedId);

    Widget section(String title, Widget child) => Padding(
          padding: const EdgeInsets.only(top: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [SectionHeader(title), PetorialCard(child: child)],
          ),
        );

    return Scaffold(
      appBar: AppBar(title: Text(b.name)),
      body: ListView(
        padding: AppSpacing.page.copyWith(bottom: 24),
        children: [
          Center(
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                  color: AppColors.primaryLight, shape: BoxShape.circle),
              child: ClipOval(
                child: Image.asset('assets/breeds/$breedId.webp',
                    width: 180, height: 180, fit: BoxFit.cover),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(b.note, textAlign: TextAlign.center, style: t.bodyLarge),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (final (k, v) in facts)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text('$k  $v', style: t.bodySmall),
                ),
            ],
          ),
          const SizedBox(height: 20),
          PetorialSegmented<int>(
            values: const [0, 1, 2],
            selected: _tab,
            labelOf: (i) => _tabs[i],
            onChanged: (i) => setState(() => _tab = i),
          ),
          if (_tab == 0 && match != null && match!.care.isNotEmpty)
            section('내 생활에서 미리 볼 점',
                BulletList(match!.care, color: AppColors.warning)),
          if (_tab == 0) ...[
            section('이런 말썽을 부려요', Text(p.mischief, style: t.bodyLarge)),
            section('조심할 건강 문제', Text(p.health, style: t.bodyLarge)),
          ],
          if (_tab == 1) ...[
            section('이렇게 키워요', BulletList(p.good, color: AppColors.success)),
            section('이건 피해요', BulletList(p.bad, color: AppColors.error)),
          ],
          if (_tab == 2)
            section(
            '한 달 양육비 약 ${PetCost.won(PetCost.monthlyTotal(breedId))}',
            Column(children: [
              for (final (k, v) in costs)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(children: [
                    Expanded(child: Text(k, style: t.bodyLarge)),
                    Text(PetCost.won(v), style: t.titleMedium),
                  ]),
                ),
            ]),
          ),
          const SizedBox(height: 12),
          Text(
              '사료 1kg 12,000원과 미용비는 가정값이에요. 견종 설명은 일반적인 경향이고, 건강 정보는 수의사 감수 전이에요.',
              style: t.bodySmall),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: PetorialPrimaryButton(
          key: const ValueKey('breed-start'),
          label: '이 아이와 살아보기',
          arrow: true,
          onPressed: () => _start(context),
        ),
      ),
    );
  }
}

class _NameForm extends StatefulWidget {
  const _NameForm();

  @override
  State<_NameForm> createState() => _NameFormState();
}

class _NameFormState extends State<_NameForm> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _submit() {
    final v = _c.text.trim();
    if (v.isNotEmpty) Navigator.pop(context, v);
  }

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const ValueKey('pup-name'),
            controller: _c,
            autofocus: true,
            maxLength: 8,
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _submit(),
            decoration:
                const InputDecoration(hintText: '예) 초코', counterText: ''),
          ),
          const SizedBox(height: 8),
          Text('시작하면 실제 시간으로 배고파지고 졸려요. 견종은 끝까지 바뀌지 않아요.',
              style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 16),
          PetorialPrimaryButton(
            key: const ValueKey('pup-start'),
            label: '같이 살기 시작',
            onPressed: _c.text.trim().isEmpty ? null : _submit,
          ),
        ],
      );
}
