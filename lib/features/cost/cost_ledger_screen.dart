import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/state/app_state.dart';
import '../../core/utils/id.dart';
import '../../core/widgets/widgets.dart';
import 'pet_cost.dart';

class CostEntry {
  const CostEntry(this.id, this.date, this.kind, this.name, this.won);
  final String id;

  /// yyyy-MM-dd
  final String date;
  final CostKind kind;
  final String name;
  final int won;

  Map<String, dynamic> toJson() =>
      {'id': id, 'date': date, 'kind': kind.name, 'name': name, 'won': won};

  factory CostEntry.fromJson(Map<String, dynamic> j) => CostEntry(
        j['id'] as String,
        j['date'] as String,
        CostKind.values.firstWhere((k) => k.name == j['kind'],
            orElse: () => CostKind.etc),
        j['name'] as String? ?? '',
        (j['won'] as num).round(),
      );
}

/// 실제로 키우면서 쓴 돈: 한 끼 값 계산, 기록, 달별·종류별 합계
class CostLedgerScreen extends StatefulWidget {
  const CostLedgerScreen({super.key});

  @override
  State<CostLedgerScreen> createState() => _CostLedgerScreenState();
}

class _CostLedgerScreenState extends State<CostLedgerScreen> {
  static const _logKey = 'cost.log', _bagKey = 'cost.bag';

  late final AppState _app = context.read<AppState>();
  late final List<CostEntry> _log = _app.store
      .getJsonList(_logKey)
      .map(CostEntry.fromJson)
      .toList();
  late final TextEditingController _kg, _price, _bag;
  int _shown = 20;
  bool _byKind = false;

  @override
  void initState() {
    super.initState();
    final b = _app.store.getJson(_bagKey) ?? const {};
    String text(Object? v) => v is num
        ? (v % 1 == 0 ? '${v.round()}' : '$v')
        : '';
    _kg = TextEditingController(
        text: text(_app.realDogs.firstOrNull?.weightKg ?? b['kg']));
    _price = TextEditingController(text: text(b['price']));
    _bag = TextEditingController(text: text(b['bag']));
  }

  @override
  void dispose() {
    for (final c in [_kg, _price, _bag]) {
      c.dispose();
    }
    super.dispose();
  }

  double? _num(TextEditingController c) {
    final v = double.tryParse(c.text.trim().replaceAll(',', ''));
    return v != null && v > 0 ? v : null;
  }

  /// (한 끼 g, 한 끼 값, 한 달 값, 한 봉지로 먹는 날)
  ({double grams, double meal, double month, int days})? get _food {
    final kg = _num(_kg), price = _num(_price), bag = _num(_bag);
    if (kg == null || price == null || bag == null) return null;
    final g = PetCost.gramsPerDay(kg);
    final day = g / 1000 * price / bag;
    return (
      grams: g / PetCost.mealsPerDay,
      meal: day / PetCost.mealsPerDay,
      month: day * 30,
      days: (bag * 1000 / g).floor(),
    );
  }

  static String _day(DateTime d) => d.toIso8601String().substring(0, 10);

  void _bagChanged() {
    setState(() {});
    _app.store.setJson(_bagKey,
        {'kg': _num(_kg), 'price': _num(_price), 'bag': _num(_bag)});
  }

  void _saveLog() =>
      _app.store.setJson(_logKey, _log.map((e) => e.toJson()).toList());

  void _add(CostKind kind, String name, num won, [String? date]) {
    setState(() => _log.add(CostEntry(newId('cost'),
        date ?? _day(DateTime.now()), kind, name, won.round())));
    _saveLog();
    PetorialToast.show(context, '${PetCost.won(won)}을 기록했어요');
  }

  void _remove(CostEntry e) {
    setState(() => _log.remove(e));
    _saveLog();
  }

  Future<void> _addSheet() async {
    final e = await PetorialModal.show<CostEntry>(context,
        title: '쓴 돈 적기', child: const _AddForm());
    if (e != null && mounted) _add(e.kind, e.name, e.won, e.date);
  }

  Widget _bars(Iterable<(String, int)> rows) {
    final t = Theme.of(context).textTheme;
    final top = rows.fold(1, (a, r) => r.$2 > a ? r.$2 : a);
    return PetorialCard(
      child: Column(children: [
        for (final (k, v) in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(children: [
              Row(children: [
                Expanded(child: Text(k, style: t.bodyLarge)),
                Text(PetCost.won(v), style: t.titleMedium),
              ]),
              const SizedBox(height: 4),
              PetorialProgressBar(value: v / top),
            ]),
          ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final log = [..._log]..sort((a, b) {
        final c = b.date.compareTo(a.date);
        return c != 0 ? c : _log.indexOf(b).compareTo(_log.indexOf(a));
      });
    final now = _day(DateTime.now()).substring(0, 7);
    int sum(Iterable<CostEntry> l) => l.fold(0, (a, e) => a + e.won);
    final months = <String, int>{};
    for (final e in log) {
      final m = e.date.substring(0, 7);
      months[m] = (months[m] ?? 0) + e.won;
    }
    final recent = (months.keys.toList()..sort()).reversed.take(6);
    final food = _food;

    Widget field(TextEditingController c, String label, String unit) =>
        Expanded(
          child: TextField(
            controller: c,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => _bagChanged(),
            decoration: InputDecoration(labelText: label, suffixText: unit),
          ),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('양육비 기록')),
      body: ListView(
        padding: AppSpacing.page.copyWith(top: 8, bottom: 24),
        children: [
          PetorialCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('이번 달', style: t.bodyMedium),
                Text(PetCost.won(months[now] ?? 0), style: t.displaySmall),
                const SizedBox(height: 4),
                Text(
                    '지금까지 ${PetCost.won(sum(log))} · 개 한 마리 월평균 ${PetCost.won(PetCost.govMonth)}',
                    style: t.bodyMedium),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader('밥 한 끼에 얼마예요?'),
          PetorialCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  field(_kg, '몸무게', 'kg'),
                  const SizedBox(width: 8),
                  field(_bag, '사료 한 봉지', 'kg'),
                ]),
                const SizedBox(height: 8),
                Row(children: [field(_price, '사료 한 봉지 값', '원')]),
                const SizedBox(height: 12),
                if (food == null)
                  Text('세 칸을 채우면 한 끼 값과 며칠 먹는지 알려드려요.', style: t.bodyMedium)
                else ...[
                  Text(
                      '한 끼 ${food.grams.round()}g, 약 ${PetCost.won(food.meal)}',
                      style: t.titleLarge),
                  Text(
                      '한 달 약 ${PetCost.won(food.month)} · 한 봉지로 약 ${food.days}일',
                      style: t.bodyMedium),
                  const SizedBox(height: 12),
                  PetorialPrimaryButton(
                    key: const ValueKey('fed'),
                    label: '밥 줬어요 (+${PetCost.won(food.meal)})',
                    onPressed: () => _add(CostKind.food,
                        '밥 한 끼 ${food.grams.round()}g', food.meal),
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                    '중성화한 성견 기준 어림값이에요. 실제 급여량은 사료 포장지와 수의사 안내를 따라 주세요. "밥 줬어요"로 쌓는다면 사료 봉지 값은 따로 적지 마세요.',
                    style: t.bodySmall),
              ],
            ),
          ),
          if (log.isNotEmpty) ...[
            const SizedBox(height: 20),
            const SectionHeader('얼마나 썼어요?'),
            PetorialSegmented<bool>(
              values: const [false, true],
              selected: _byKind,
              labelOf: (v) => v ? '종류별' : '달마다',
              onChanged: (v) => setState(() => _byKind = v),
            ),
            const SizedBox(height: 12),
            _bars(_byKind
                ? [
                    for (final k in CostKind.values)
                      if (log.any((e) => e.kind == k))
                        (k.label, sum(log.where((e) => e.kind == k)))
                  ]
                : [
                    for (final m in recent)
                      (
                        '${m.substring(0, 4)}년 ${int.parse(m.substring(5))}월',
                        months[m]!
                      )
                  ]),
            const SizedBox(height: 20),
            SectionHeader('기록 ${log.length}개'),
            PetorialCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(children: [
                for (final e in log.take(_shown))
                  ListTile(
                    title: Text(e.name, style: t.titleMedium),
                    subtitle: Text('${e.date} · ${e.kind.label}'),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      Text(PetCost.won(e.won), style: t.titleMedium),
                      IconButton(
                        tooltip: '${e.name} 기록 지우기',
                        onPressed: () => _remove(e),
                        icon: const Icon(Icons.close_rounded,
                            size: 18, color: AppColors.textSecondary),
                      ),
                    ]),
                  ),
              ]),
            ),
            if (log.length > _shown)
              TextButton(
                onPressed: () => setState(() => _shown += 50),
                child: const Text('더 보기'),
              ),
          ],
          const SizedBox(height: 12),
          SourceLink('월평균 · ${PetCost.govSource.title}', PetCost.govSource.url),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: PetorialPrimaryButton(
          key: const ValueKey('cost-add'),
          icon: Icons.add_rounded,
          label: '쓴 돈 적기',
          onPressed: _addSheet,
        ),
      ),
    );
  }
}

class _AddForm extends StatefulWidget {
  const _AddForm();

  @override
  State<_AddForm> createState() => _AddFormState();
}

class _AddFormState extends State<_AddForm> {
  final _name = TextEditingController(), _won = TextEditingController();
  CostKind _kind = CostKind.food;
  DateTime _date = DateTime.now();

  @override
  void dispose() {
    _name.dispose();
    _won.dispose();
    super.dispose();
  }

  void _save() {
    final won = int.tryParse(_won.text) ?? 0;
    if (won <= 0) return;
    final name = _name.text.trim();
    Navigator.pop(
        context,
        CostEntry('', _date.toIso8601String().substring(0, 10), _kind,
            name.isEmpty ? _kind.label : name, won));
  }

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OptionChips<CostKind>(
            values: CostKind.values,
            selected: _kind,
            labelOf: (k) => k.label,
            onSelected: (k) => setState(() => _kind = k),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('cost-won'),
            controller: _won,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(9),
            ],
            onChanged: (_) => setState(() {}),
            decoration:
                const InputDecoration(labelText: '금액', suffixText: '원'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _name,
            maxLength: 30,
            decoration: const InputDecoration(
                labelText: '내용 (선택)', hintText: '예) 사료 5kg', counterText: ''),
          ),
          TextButton.icon(
            onPressed: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: _date,
                firstDate: DateTime(2000),
                lastDate: DateTime.now(),
              );
              if (d != null) setState(() => _date = d);
            },
            icon: const Icon(Icons.event_rounded, size: 18),
            label: Text('${_date.year}년 ${_date.month}월 ${_date.day}일'),
          ),
          const SizedBox(height: 8),
          PetorialPrimaryButton(
            key: const ValueKey('cost-save'),
            label: '기록하기',
            onPressed: (int.tryParse(_won.text) ?? 0) > 0 ? _save : null,
          ),
        ],
      );
}
