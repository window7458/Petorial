import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/data/app_data.dart';
import '../../core/models/dog.dart';
import '../../core/state/app_state.dart';
import '../../core/widgets/widgets.dart';
import '../cost/pet_cost.dart';

typedef _Json = Map<String, dynamic>;

final prepRoutes = <RouteBase>[
  GoRoute(path: 'checklist', builder: (_, __) => const ChecklistScreen()),
  GoRoute(path: 'cost', builder: (_, __) => const CostPlanScreen()),
  GoRoute(path: 'health', builder: (_, __) => const HealthPrepScreen()),
  GoRoute(path: 'food', builder: (_, __) => const ToxicFoodScreen()),
  GoRoute(path: 'shelter', builder: (_, __) => const ShelterScreen()),
];

List<String> _strings(Object? v) => (v! as List).map((e) => '$e').toList();
({String title, String url}) _source(Object? topic, [int i = 0]) {
  final s = ((topic! as _Json)['sources'] as List)[i] as _Json;
  return (title: s['title'] as String, url: s['url'] as String);
}

class _CheckItem {
  const _CheckItem(this.id, this.title, this.text, [this.extra]);
  final String id, title, text;
  final String? extra;
}

const _supplies = [
  _CheckItem('supply.leash', '목줄·가슴줄 (2m 이내)', '외출할 때 꼭 필요해요.'),
  _CheckItem('supply.nametag', '인식표', '보호자 연락처와 등록번호를 적어요.'),
  _CheckItem('supply.bag', '배변봉투', '배설물은 바로 치워요.'),
  _CheckItem('supply.kennel', '켄넬(하우스)', '벌주는 곳이 아니라 편히 쉬는 곳으로 만들어요.'),
  _CheckItem('supply.toys', '장난감·씹을 거리', '혼자 노는 연습에 도움이 돼요.'),
  _CheckItem('supply.water', '물그릇과 편한 자리', '혼자 있을 때도 쓸 수 있게 준비해요.'),
  _CheckItem('supply.food', '사료', '사료를 바꿀 때는 7~10일에 걸쳐 조금씩 바꿔요.'),
  _CheckItem('supply.pad', '배변 패드', '조용한 공간에 켄넬, 물과 함께 둬요.'),
];
const _decide = [
  _CheckItem('adopt.family', '함께 돌볼 사람 정하기', '성견도 혼자 두는 시간은 최대 4시간 정도가 권장돼요.'),
  _CheckItem('adopt.vet', '다닐 동물병원 정하기', '접종 일정은 다니는 병원 기준으로 정해요.'),
];

/// 맹견 항목은 3D 견종 20종에 해당하지 않아서 빼요.
List<_CheckItem> _duties(_Json care) => [
      for (final d in ((care['korea_law'] as _Json)['duties'] as List)
          .cast<_Json>()
          .where((d) => d['id'] != 'dangerous'))
        _CheckItem('adopt.${d['id']}', d['title'] as String,
            d['text'] as String, d['penalty'] as String),
    ];

const _checksKey = 'prep.checks';
Set<String> _readChecks(AppState app) => {
      for (final e in (app.store.getJson(_checksKey) ?? const {}).entries)
        if (e.value == true) e.key
    };

/// 준비 탭: 체크리스트, 비용, 건강, 음식, 입양처로 이어지는 첫 화면
class PrepScreen extends StatefulWidget {
  const PrepScreen({super.key});

  @override
  State<PrepScreen> createState() => _PrepScreenState();
}

class _PrepScreenState extends State<PrepScreen> {
  final _care = AppData.map('care.json');

  Future<void> _open(String path) async {
    await context.push('/pre/prep/$path');
    if (mounted) setState(() {}); // 체크한 개수 갱신
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final dog = app.virtualDogs.firstOrNull;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('입양 준비')),
      body: PetorialAsyncView<_Json>(
        future: _care,
        builder: (context, care) {
          final all = [..._duties(care), ..._decide, ..._supplies];
          final checks = _readChecks(app);
          final n = all.where((c) => checks.contains(c.id)).length;
          return ListView(
            padding: AppSpacing.page.copyWith(top: 8, bottom: 24),
            children: [
              PetorialCard(
                onTap: () => _open('checklist'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                          child: Text('입양 전 체크리스트', style: t.titleLarge)),
                      Text('$n / ${all.length}',
                          style: t.titleLarge!
                              .copyWith(color: AppColors.primaryDark)),
                      const Icon(Icons.chevron_right_rounded),
                    ]),
                    const SizedBox(height: 12),
                    PetorialProgressBar(value: n / all.length),
                    const SizedBox(height: 8),
                    Text(
                        n == all.length
                            ? '모두 준비했어요'
                            : '다음: ${all.firstWhere((c) => !checks.contains(c.id)).title}',
                        style: t.bodyMedium),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              PetorialCard(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                    children: withDividers(indent: 69, [
                  MenuTile(
                    icon: Icons.savings_outlined,
                    title: '양육비 미리 보기',
                    subtitle: dog == null
                        ? '한 달에 얼마나 드는지 알아봐요'
                        : '${dog.breed} 한 달 약 ${PetCost.won(PetCost.monthlyTotal(breedIdOf(dog.breed) ?? 'mix'))}',
                    onTap: () => _open('cost'),
                  ),
                  MenuTile(
                    icon: Icons.vaccines_outlined,
                    title: '첫 3일·접종·사회화',
                    onTap: () => _open('health'),
                  ),
                  MenuTile(
                    icon: Icons.no_food_outlined,
                    title: '먹으면 위험한 음식',
                    onTap: () => _open('food'),
                  ),
                  MenuTile(
                    icon: Icons.home_work_outlined,
                    title: '입양처 찾기',
                    subtitle: '전국 동물보호센터',
                    onTap: () => _open('shelter'),
                  ),
                ])),
              ),
              const SizedBox(height: 12),
              PetorialCard(
                padding: EdgeInsets.zero,
                child: MenuTile(
                  icon: Icons.chat_bubble_outline_rounded,
                  title: '돌봄 상담',
                  subtitle: '궁금한 점을 바로 물어보세요',
                  onTap: () => context.push('/chat'),
                ),
              ),
              const SizedBox(height: 16),
              Text('건강 정보는 수의사 감수 전이에요. 이상이 있으면 동물병원에 연락하세요.',
                  style: t.bodySmall),
            ],
          );
        },
      ),
    );
  }
}

class ChecklistScreen extends StatefulWidget {
  const ChecklistScreen({super.key});

  @override
  State<ChecklistScreen> createState() => _ChecklistScreenState();
}

class _ChecklistScreenState extends State<ChecklistScreen> {
  final _care = AppData.map('care.json');
  late final AppState _app = context.read<AppState>();
  late final Set<String> _checks = _readChecks(_app);

  bool _leftOnly = false;

  void _toggle(String id, bool on) {
    setState(() => on ? _checks.add(id) : _checks.remove(id));
    _app.store.setJson(_checksKey, {for (final c in _checks) c: true});
  }

  Widget _group(String title, List<_CheckItem> all) {
    final items = [
      for (final c in all)
        if (!_leftOnly || !_checks.contains(c.id)) c
    ];
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title),
        PetorialCard(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
              children: withDividers(indent: 50, [
            for (final c in items)
              PetorialCheckTile(
                key: ValueKey(c.id),
                value: _checks.contains(c.id),
                onChanged: (v) => _toggle(c.id, v),
                title: c.title,
                subtitle: c.extra == null ? c.text : '${c.text}\n${c.extra}',
              ),
          ])),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('입양 전 체크리스트')),
        body: PetorialAsyncView<_Json>(
          future: _care,
          builder: (context, care) {
            final s = _source(care['korea_law']);
            final all = [..._duties(care), ..._decide, ..._supplies];
            final n = all.where((c) => _checks.contains(c.id)).length;
            return ListView(
              padding: AppSpacing.page.copyWith(top: 8, bottom: 24),
              children: [
                PetorialSegmented<bool>(
                  values: const [false, true],
                  selected: _leftOnly,
                  labelOf: (v) => v ? '남은 것 ${all.length - n}' : '전체 ${all.length}',
                  onChanged: (v) => setState(() => _leftOnly = v),
                ),
                const SizedBox(height: 14),
                PetorialProgressBar(value: n / all.length),
                const SizedBox(height: 20),
                if (_leftOnly && n == all.length)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: PetorialEmptyState(
                        icon: Icons.check_circle_outline_rounded,
                        title: '모두 준비했어요'),
                  ),
                _group('법으로 정해진 일', _duties(care)),
                _group('먼저 정할 일', _decide),
                _group('첫 달 준비물', _supplies),
                Text('과태료 금액은 바뀔 수 있어요. 최신 법령을 확인해 주세요.',
                    style: Theme.of(context).textTheme.bodySmall),
                SourceLink(s.title, s.url),
              ],
            );
          },
        ),
      );
}

class CostPlanScreen extends StatelessWidget {
  const CostPlanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final dog = context.watch<AppState>().virtualDogs.firstOrNull;
    final id = dog == null ? 'mix' : breedIdOf(dog.breed) ?? 'mix';
    final kg = PetCost.kgOf(id);
    final rows = PetCost.monthly(id);
    final top = rows.fold(1, (a, r) => r.$2 > a ? r.$2 : a);
    return Scaffold(
      appBar: AppBar(title: const Text('양육비 미리 보기')),
      body: ListView(
        padding: AppSpacing.page.copyWith(top: 8, bottom: 24),
        children: [
          PetorialCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${dog?.breed ?? '중형견'} · ${kg.toStringAsFixed(kg % 1 == 0 ? 0 : 1)}kg 기준',
                    style: t.bodyMedium),
                Text('한 달 약 ${PetCost.won(PetCost.monthlyTotal(id))}',
                    style: t.headlineSmall),
                const SizedBox(height: 16),
                for (final (k, v) in rows) ...[
                  Row(children: [
                    Expanded(child: Text(k, style: t.bodyLarge)),
                    Text(PetCost.won(v), style: t.titleMedium),
                  ]),
                  const SizedBox(height: 4),
                  PetorialProgressBar(value: v / top),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          NoteBox(
              '첫해에는 접종과 진찰로 약 ${PetCost.won(PetCost.firstYear(id))}이 더 들어요. 다치거나 아프면 검사비와 입원비가 따로 들어요.'),
          const SectionHeader('동물병원 진료비 전국 평균'),
          PetorialCard(
            child: Column(children: [
              for (final e in PetCost.vetFees.entries)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(children: [
                    Expanded(child: Text(e.value.$1, style: t.bodyLarge)),
                    Text(PetCost.won(PetCost.vet(e.key, kg)),
                        style: t.titleMedium),
                  ]),
                ),
            ]),
          ),
          const SizedBox(height: 12),
          Text('사료 1kg 12,000원과 미용비는 가정값이에요. 실제 비용은 병원과 지역에 따라 달라요.',
              style: t.bodySmall),
          SourceLink(PetCost.vetSource.title, PetCost.vetSource.url),
          SourceLink(PetCost.kbSource.title, PetCost.kbSource.url),
        ],
      ),
    );
  }
}

class HealthPrepScreen extends StatelessWidget {
  const HealthPrepScreen({super.key});

  static const _firstDays = [
    '새 환경이 낯설어 숨거나, 밥을 덜 먹거나, 밤에 낑낑거릴 수 있어요.',
    '조용한 공간에 켄넬과 물, 배변 패드를 두고 스스로 둘러보게 해요.',
    '손님 초대와 장거리 외출은 미뤄요.',
    '첫 주 안에 동물병원에서 기본 검진을 받아요.',
  ];

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('첫 3일·접종·사회화')),
      body: PetorialAsyncView<_Json>(
        future: AppData.map('care.json'),
        builder: (context, care) {
          final vac = care['vaccination'] as _Json;
          final plan = vac['puppy_schedule'] as _Json;
          final soc = care['socialization'] as _Json;
          final first = (care['chunks'] as _Json)['care_first_days'];
          final facts = _strings(soc['key_facts']);
          Widget card(String title, Widget child,
                  ({String title, String url}) s) =>
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionHeader(title),
                  PetorialCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [child, SourceLink(s.title, s.url)],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              );
          final steps = [
            ('퍼피 접종', '${plan['interval_weeks']} 맞아요.'),
            ('16주령 이후', '${plan['final_dose']}예요.'),
            ('26주령(약 6개월) 이후', '한 번 더 접종하는 게 권장돼요.'),
            ('성견', '${vac['adult']}'),
          ];
          return ListView(
            padding: AppSpacing.page.copyWith(top: 8, bottom: 24),
            children: [
              card('입양 첫 3일', const BulletList(_firstDays), _source(first)),
              card(
                '예방접종 일정',
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final (i, (age, what)) in steps.indexed)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 13,
                              backgroundColor: AppColors.primaryLight,
                              child: Text('${i + 1}',
                                  style: t.bodySmall!.copyWith(
                                      color: AppColors.primaryDark)),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(age, style: t.titleMedium),
                                  Text(what, style: t.bodyMedium),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    Text(
                        '필수 백신: ${[
                          for (final v in vac['core_vaccines'] as List)
                            v['disease']
                        ].join(', ')}',
                        style: t.bodyLarge),
                    const SizedBox(height: 6),
                    Text('일정은 예시예요. 실제 일정은 수의사와 정해 주세요.',
                        style: t.bodySmall),
                  ],
                ),
                _source(vac),
              ),
              card('사회화', BulletList([for (final i in [0, 1, 4, 5, 6]) facts[i]]),
                  _source(soc)),
              card('해 볼 활동', BulletList(_strings(soc['activities'])),
                  _source(soc)),
              Text('수의사 감수 전 정보예요.', style: t.bodySmall),
            ],
          );
        },
      ),
    );
  }
}

class ToxicFoodScreen extends StatefulWidget {
  const ToxicFoodScreen({super.key});

  @override
  State<ToxicFoodScreen> createState() => _ToxicFoodScreenState();
}

class _ToxicFoodScreenState extends State<ToxicFoodScreen> {
  final _care = AppData.map('care.json');
  String _query = '';
  bool _highOnly = false;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('먹으면 위험한 음식')),
      body: PetorialAsyncView<_Json>(
        future: _care,
        builder: (context, care) {
          final tox = care['toxic_foods'] as _Json, s = _source(tox);
          final q = _query.trim();
          final items = [
            for (final f in (tox['items'] as List).cast<_Json>())
              if ((!_highOnly || f['risk'] == 'high') &&
                  '${f['name']} ${f['note'] ?? ''}'.contains(q))
                f
          ];
          return ListView(
            padding: AppSpacing.page.copyWith(top: 8, bottom: 24),
            children: [
              NoteBox('${tox['emergency_tip']}', color: AppColors.peach),
              PetorialPrimaryButton(
                icon: Icons.local_hospital_outlined,
                label: '가까운 동물병원 찾기',
                onPressed: () => context.push('/hospital'),
              ),
              const SizedBox(height: 16),
              TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: const InputDecoration(
                    hintText: '음식 이름으로 찾기',
                    contentPadding: EdgeInsets.symmetric(vertical: 14),
                    prefixIcon: Icon(Icons.search_rounded)),
              ),
              const SizedBox(height: 12),
              PetorialSegmented<bool>(
                values: const [false, true],
                selected: _highOnly,
                labelOf: (v) => v ? '위험 높음만' : '전체',
                onChanged: (v) => setState(() => _highOnly = v),
              ),
              const SizedBox(height: 16),
              if (items.isEmpty)
                const NoteBox(
                    '목록에 없는 음식이에요. 없다고 안전한 것은 아니니, 먹이기 전에 수의사에게 물어봐 주세요.',
                    color: AppColors.peach),
              for (final f in items) ...[
                PetorialCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Expanded(
                            child: Text('${f['name']}', style: t.titleMedium)),
                        switch (f['risk']) {
                          'high' => const PetorialBadge('위험 높음',
                              tone: PetorialBadgeTone.error),
                          'medium' => const PetorialBadge('주의',
                              tone: PetorialBadgeTone.warning),
                          _ => const PetorialBadge('조금 주의',
                              tone: PetorialBadgeTone.neutral),
                        },
                      ]),
                      const SizedBox(height: 6),
                      Text('증상: ${_strings(f['symptoms']).join(', ')}',
                          style: t.bodyLarge),
                      if (f['note'] != null)
                        Text('${f['note']}', style: t.bodyMedium),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
              SourceLink(s.title, s.url),
            ],
          );
        },
      ),
    );
  }
}

class ShelterScreen extends StatefulWidget {
  const ShelterScreen({super.key});

  @override
  State<ShelterScreen> createState() => _ShelterScreenState();
}

class _ShelterScreenState extends State<ShelterScreen> {
  final _data = AppData.map('shelters.json');
  String? _sido, _gu;

  static final _office =
      RegExp('수의사회|구청|시청|군청|도청|면사무소|읍사무소|주민센터');

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('입양처 찾기')),
      body: PetorialAsyncView<_Json>(
        future: _data,
        builder: (context, d) {
          final tree = d['tree'] as _Json;
          final area = _sido == null ? null : tree[_sido] as _Json;
          final items = [
            if (area != null)
              for (final e in area.entries)
                if (_gu == null || e.key == _gu)
                  for (final n in e.value as List) ('$n', e.key),
          ];
          return ListView(
            padding: AppSpacing.page.copyWith(top: 8, bottom: 24),
            children: [
              Text('보호소에서 가족을 기다리는 아이들이 많아요.', style: t.bodyLarge),
              const SizedBox(height: 16),
              RegionPicker(
                regions: {
                  for (final e in tree.entries)
                    e.key: (e.value as _Json).keys.toList()
                },
                sido: _sido,
                sigungu: _gu,
                onChanged: (a, b) => setState(() {
                  _sido = a;
                  _gu = b;
                }),
              ),
              const SizedBox(height: 16),
              if (area != null) SectionHeader('동물보호센터 ${items.length}곳'),
              for (final (name, gu) in items) ...[
                PetorialCard(
                  onTap: () => openLink(context,
                      'https://map.kakao.com/link/search/${Uri.encodeComponent('$name ${gu == _sido ? '' : gu}')}'),
                  child: Row(children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name, style: t.titleMedium),
                          Text(
                              '$_sido ${gu == _sido ? '' : gu}'
                              '${_office.hasMatch(name) ? ' · 맡아 관리하는 기관' : ''}',
                              style: t.bodyMedium),
                        ],
                      ),
                    ),
                    const Icon(Icons.map_outlined, color: AppColors.primary),
                  ]),
                ),
                const SizedBox(height: 10),
              ],
              const NoteBox('방문하기 전에 운영 여부와 입양 절차를 꼭 확인해 주세요.'),
              PetorialSecondaryButton(
                label: '지금 보호 중인 아이들 보기',
                onPressed: () =>
                    openLink(context, 'https://www.animal.go.kr'),
              ),
              const SizedBox(height: 8),
              SourceLink('${d['source']} (${d['fetched']} 받음)',
                  'https://www.data.go.kr'),
            ],
          );
        },
      ),
    );
  }
}
