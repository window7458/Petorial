import 'dart:math';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/data/app_data.dart';
import '../../core/data/local_store.dart';
import '../../core/state/app_state.dart';
import '../../core/widgets/widgets.dart';

class Hospital {
  Hospital(List<dynamic> r)
      : name = r[0] as String,
        address = r[1] as String,
        phone = (r[2] as String?) ?? '',
        lat = (r[3] as num?)?.toDouble(),
        lon = (r[4] as num?)?.toDouble(),
        nameSays24 = r[5] == 1,
        sigungu = (r[6] as String?) ?? '';

  final String name, address, phone, sigungu;
  final double? lat, lon;

  /// 공공데이터에 24시 여부가 없어서 병원 이름으로만 짐작해요
  final bool nameSays24;

  String get key => '$name|$address';
}

typedef NearHospital = ({Hospital h, double? km});

double distanceKm(double a, double b, double c, double d) {
  const r = pi / 180;
  final x = pow(sin((c - a) * r / 2), 2) +
      cos(a * r) * cos(c * r) * pow(sin((d - b) * r / 2), 2);
  return 12742 * asin(sqrt(x));
}

/// 전국 동물병원 자료 (assets/data/hospitals). 위치 계산은 기기 안에서만 해요.
class HospitalData {
  HospitalData._();

  static Future<List<Map<String, dynamic>>> regions() async =>
      ((await AppData.map('hospitals/index.json'))['regions'] as List)
          .cast<Map<String, dynamic>>();

  static Future<List<Hospital>> _file(Map<String, dynamic> region) async => [
        for (final r in await AppData.list(region['file'] as String))
          Hospital(r as List)
      ];

  /// 가까운 순서 5곳. [urgent]면 30km 안의 24시 병원 2곳을 먼저 보여 줘요.
  /// [only24]면 60km 안의 24시 병원만 찾아요.
  static Future<List<NearHospital>> nearest(double lat, double lon,
      {required bool urgent,
      required bool Function(Hospital) is24,
      bool only24 = false}) async {
    final near = [
      for (final r in await regions())
        if (r['bbox'] != null)
          () {
            final b = (r['bbox'] as List).cast<num>();
            return (
              r: r,
              min: distanceKm(
                  lat,
                  lon,
                  lat.clamp(b[0].toDouble(), b[2].toDouble()),
                  lon.clamp(b[1].toDouble(), b[3].toDouble()))
            );
          }()
    ]..sort((x, y) => x.min.compareTo(y.min));
    final all = <NearHospital>[];
    for (final (:r, :min) in near) {
      if (only24 && min > 60) break;
      final enough = all.length >= 5 && min > all[4].km!;
      final has24 = !urgent ||
          min > 30 ||
          all.where((x) => x.km! <= 30 && is24(x.h)).length >= 2;
      if (enough && has24) break;
      for (final h in await _file(r)) {
        if (h.lat == null || h.lon == null || (only24 && !is24(h))) continue;
        final km = distanceKm(lat, lon, h.lat!, h.lon!);
        if (!only24 || km <= 60) all.add((h: h, km: km));
      }
      all.sort((x, y) => x.km!.compareTo(y.km!));
    }
    if (!urgent) return all.take(5).toList();
    final first = all.where((x) => x.km! <= 30 && is24(x.h)).take(2).toList();
    return [
      ...first,
      ...all.where((x) => !first.contains(x)).take(5 - first.length)
    ];
  }

  static Future<List<NearHospital>> inRegion(String sido, String? gu,
      {required bool urgent,
      required bool Function(Hospital) is24,
      bool only24 = false}) async {
    final region = (await regions()).where((r) => r['sido'] == sido).firstOrNull;
    if (region == null) return [];
    final rows = (await _file(region))
        .where((h) => (gu == null || h.sigungu == gu) && (!only24 || is24(h)))
        .toList();
    int rank(Hospital h) =>
        (urgent && is24(h) ? 0 : 2) + (h.phone.isEmpty ? 1 : 0);
    rows.sort((a, b) {
      final c = rank(a).compareTo(rank(b));
      return c != 0 ? c : a.name.compareTo(b.name);
    });
    return [for (final h in rows) (h: h, km: null)];
  }
}

String formatPhone(String p) {
  final m = RegExp(r'^(02|0\d{2})(\d{3,4})(\d{4})$').firstMatch(p);
  return m == null ? p : '${m[1]}-${m[2]}-${m[3]}';
}

class HospitalScreen extends StatelessWidget {
  const HospitalScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('동물병원 찾기')),
        body: ListView(
          padding: AppSpacing.page.copyWith(top: 8, bottom: 24),
          children: const [HospitalFinder()],
        ),
      );
}

/// 병원 찾기. 급한 상담 창과 병원 화면이 같이 써요.
class HospitalFinder extends StatefulWidget {
  const HospitalFinder({super.key, this.urgent = false, this.autoLocate = false});
  final bool urgent;

  /// 열리자마자 위치를 물어봐요 (급할 때)
  final bool autoLocate;

  @override
  State<HospitalFinder> createState() => _HospitalFinderState();
}

class _HospitalFinderState extends State<HospitalFinder> {
  static const _checkedKey = 'care.hospital24', _regionKey = 'care.region';

  late final LocalStore _store = context.read<AppState>().store;
  late final Map<String, dynamic> _checked =
      _store.getJson(_checkedKey) ?? <String, dynamic>{};
  final _regions = HospitalData.regions();
  String? _sido, _gu, _status;
  bool _busy = false, _only24 = false;

  /// 내 위치로 찾았으면 그 위치 (기기 안에서만 써요)
  Position? _at;
  bool get _located => _at != null;
  List<NearHospital> _list = const [];
  int _limit = 5;

  bool _is24(Hospital h) => (_checked[h.key] as bool?) ?? h.nameSays24;

  @override
  void initState() {
    super.initState();
    final saved = _store.getJson(_regionKey);
    _sido = saved?['sido'] as String?;
    _gu = saved?['gu'] as String?;
    if (widget.autoLocate) {
      _locate();
    } else if (_sido != null) {
      _byRegion();
    }
  }

  Future<void> _run(Future<List<NearHospital>> Function() find) async {
    setState(() {
      _busy = true;
      _limit = 5;
    });
    try {
      final r = await find();
      if (mounted) setState(() => _list = r);
    } catch (_) {
      if (mounted) setState(() => _status = '병원 목록을 불러오지 못했어요.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _byRegion() {
    _at = null;
    _status = null;
    _store.setJson(_regionKey, {'sido': _sido, 'gu': _gu});
    return _run(() => HospitalData.inRegion(_sido!, _gu,
        urgent: widget.urgent, is24: _is24, only24: _only24));
  }

  Future<void> _byPosition(Position at) {
    _at = at;
    return _run(() => HospitalData.nearest(at.latitude, at.longitude,
        urgent: widget.urgent, is24: _is24, only24: _only24));
  }

  void _toggle24(bool v) {
    setState(() => _only24 = v);
    final at = _at;
    if (at != null) {
      _byPosition(at);
    } else if (_sido != null) {
      _byRegion();
    }
  }

  Future<void> _locate() async {
    setState(() {
      _busy = true;
      _status = null;
    });
    String? problem;
    Position? pos;
    try {
      var p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied) {
        p = await Geolocator.requestPermission();
      }
      if (p == LocationPermission.denied ||
          p == LocationPermission.deniedForever) {
        problem = '위치가 꺼져 있어요. 아래에서 지역을 골라 주세요.';
      } else {
        pos = await Geolocator.getCurrentPosition(
          locationSettings:
              const LocationSettings(timeLimit: Duration(seconds: 12)),
        );
      }
    } catch (_) {
      problem = '위치를 가져오지 못했어요. 아래에서 지역을 골라 주세요.';
    }
    if (!mounted) return;
    if (pos == null) {
      setState(() {
        _status = problem;
        _busy = false;
      });
      if (_sido != null) {
        final keep = _status;
        await _byRegion();
        if (mounted) setState(() => _status = keep);
      }
      return;
    }
    await _byPosition(pos);
  }

  void _mark(Hospital h, bool? v) {
    setState(() => v == null ? _checked.remove(h.key) : _checked[h.key] = v);
    _store.setJson(_checkedKey, _checked);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final shown = _list.take(_limit).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PetorialPrimaryButton(
          icon: Icons.my_location_rounded,
          label: '내 위치로 찾기',
          loading: _busy,
          onPressed: _locate,
        ),
        const SizedBox(height: 10),
        FutureBuilder(
          future: _regions,
          builder: (context, snap) => RegionPicker(
            regions: {
              for (final r in snap.data ?? const <Map<String, dynamic>>[])
                r['sido'] as String: (r['sigungu'] as List).cast<String>()
            },
            sido: _sido,
            sigungu: _gu,
            onChanged: (a, b) {
              _sido = a;
              _gu = b;
              _byRegion();
            },
          ),
        ),
        const SizedBox(height: 4),
        PetorialSwitchTile(
          key: const ValueKey('only-24'),
          padding: EdgeInsets.zero,
          title: '24시 병원만 보기',
          subtitle: '병원 이름과 내가 적어 둔 내용으로 골라요',
          value: _only24,
          onChanged: _busy ? null : _toggle24,
        ),
        const SizedBox(height: 8),
        Text(
          _status ??
              (shown.isEmpty && _only24 && !_busy && (_located || _sido != null)
                  ? '${_located ? '60km 안에서' : '이 지역에서'} 24시로 보이는 병원을 찾지 못했어요. 토글을 끄고 가까운 병원에 전화해 보세요.'
                  : shown.isEmpty
                  ? '위치는 이 기기 안에서만 계산하고 어디로도 보내지 않아요.'
                  : '${_located ? (widget.urgent ? '30km 안의 24시 병원을 먼저 보여드려요. ' : '가까운 순서예요. ') : ''}출발하기 전에 전화로 진료 중인지 확인해 주세요.'),
          style: t.bodyMedium,
        ),
        const SizedBox(height: 12),
        for (final x in shown) ...[
          _HospitalCard(
            item: x,
            is24: _is24(x.h),
            checked: _checked[x.h.key] as bool?,
            onMark: (v) => _mark(x.h, v),
          ),
          const SizedBox(height: 10),
        ],
        if (!_located && _list.length > _limit)
          TextButton(
            onPressed: () => setState(() => _limit += 10),
            child: Text('더 보기 (${_list.length - _limit}곳)'),
          ),
      ],
    );
  }
}

class _HospitalCard extends StatelessWidget {
  const _HospitalCard({
    required this.item,
    required this.is24,
    required this.checked,
    required this.onMark,
  });
  final NearHospital item;
  final bool is24;
  final bool? checked;
  final ValueChanged<bool?> onMark;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final h = item.h, km = item.km;
    final dist = km == null
        ? ''
        : '${km < 1 ? '${(km * 1000).round()}m' : '${km.toStringAsFixed(1)}km'} · ';
    final map = h.lat != null
        ? 'https://map.kakao.com/link/to/${Uri.encodeComponent(h.name.replaceAll(',', ' '))},${h.lat},${h.lon}'
        : 'https://map.kakao.com/link/search/${Uri.encodeComponent('${h.name} ${h.sigungu}')}';
    return PetorialCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(child: Text(h.name, style: t.titleMedium)),
            if (is24)
              PetorialBadge(checked == true ? '24시 확인함' : '24시 (이름 기준)',
                  tone: PetorialBadgeTone.error),
          ]),
          Text('$dist${h.address}', style: t.bodyMedium),
          const SizedBox(height: 10),
          Row(children: [
            if (h.phone.isNotEmpty)
              Expanded(
                flex: 3,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      padding: const EdgeInsets.symmetric(horizontal: 8)),
                  onPressed: () => openLink(context, 'tel:${h.phone}'),
                  child: Text(formatPhone(h.phone)),
                ),
              ),
            if (h.phone.isNotEmpty) const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                      padding: const EdgeInsets.symmetric(horizontal: 8)),
                onPressed: () => openLink(context, map),
                child: const Text('길찾기'),
              ),
            ),
          ]),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                  checked == null
                      ? '전화해 보니 24시인가요?'
                      : (checked! ? '24시로 적어 뒀어요' : '24시가 아니라고 적어 뒀어요'),
                  style: t.bodySmall),
              if (checked == null) ...[
                _small('맞아요', () => onMark(true)),
                _small('아니에요', () => onMark(false)),
              ] else
                _small('지우기', () => onMark(null)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _small(String label, VoidCallback onTap) => TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
            foregroundColor: AppColors.primaryDark,
            textStyle: const TextStyle(fontSize: 13)),
        child: Text(label),
      );
}
