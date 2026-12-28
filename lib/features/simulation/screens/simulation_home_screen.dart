import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/petorial_controls.dart';
import '../controller/sim_controller.dart';
import '../data/walk_manners.dart';
import '../data/walk_quests.dart';
import '../models/expense.dart';
import '../models/stat.dart';
import '../stage/dog_stage_view.dart';
import '../util/format.dart';
import '../widgets/event_card.dart';
import '../widgets/feedback_layer.dart';
import '../widgets/hud.dart';
import 'manners_lesson.dart';
import 'sim_menu_sheet.dart';

/// A영역 메인: "우리 집" 3D 화면 + 게임 HUD.
class SimulationHomeScreen extends StatefulWidget {
  const SimulationHomeScreen({super.key, required this.controller});

  final SimController controller;

  @override
  State<SimulationHomeScreen> createState() => _SimulationHomeScreenState();
}

class _SimulationHomeScreenState extends State<SimulationHomeScreen>
    with WidgetsBindingObserver {
  SimController get c => widget.controller;
  bool _awayShown = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _findPlace();
  }

  /// 병원 찾기에서 위치를 이미 허락했을 때만 그 동네 날씨를 써요. 여기서 새로 묻지 않아요
  Future<void> _findPlace() async {
    try {
      final p = await Geolocator.checkPermission();
      if (p != LocationPermission.always &&
          p != LocationPermission.whileInUse) {
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.low,
              timeLimit: Duration(seconds: 12)));
      if (mounted) c.setPlace(pos.latitude, pos.longitude);
    } catch (_) {
      // 못 찾으면 서울 날씨
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      c.save();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    c.save();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, child) => PopScope(
        // 산책·목욕 중이거나 간식을 고르는 중이면 앱을 끄지 않고 우리 집으로
        canPop: !c.loaded ||
            (c.mode == SimMode.home &&
                !c.treatAiming &&
                c.padTraining == null &&
                !c.mannersOpen &&
                c.lastWalk == null),
        onPopInvoked: (did) {
          if (!did) c.goBack();
        },
        child: child!,
      ),
      child: Scaffold(
      backgroundColor: const Color(0xFF3B2F25),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(child: DogStageView(controller: c.stage)),
          Positioned.fill(
              child: IgnorePointer(
                  child: ListenableBuilder(
                      listenable: c,
                      builder: (_, __) => c.mode != SimMode.home
                          ? const SizedBox.shrink()
                          : const DecoratedBox(
                              decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                  Color(0xfaffffff),
                                  Color(0x00ffffff)
                                ],
                                      stops: [
                                  0,
                                  .38
                                ])))))),
          ListenableBuilder(
            listenable: c,
            builder: (context, _) {
              if (!c.loaded) return const SizedBox.shrink();
              _maybeShowAway();
              return Stack(
                fit: StackFit.expand,
                children: [
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: switch (c.mode) {
                        SimMode.walk => _WalkHud(c: c),
                        SimMode.yard => _YardHud(c: c),
                        SimMode.bath => _BathHud(c: c),
                        SimMode.salon => _SalonHud(c: c),
                        SimMode.home => _HomeHud(c: c),
                      },
                    ),
                  ),
                ],
              );
            },
          ),
          Positioned.fill(child: FeedbackLayer(stream: c.feedback)),
          Positioned.fill(
            child: ListenableBuilder(
              listenable: c,
              builder: (context, _) {
                if (!c.loaded) return const SizedBox.shrink();
                if (c.pendingEvent != null) return EventOverlay(c: c);
                if (c.lastWalk != null) return _WalkResultOverlay(c: c);
                if (c.mannersOpen) return MannersLessonOverlay(c: c);
                return const SizedBox.shrink();
              },
            ),
          ),
        ],
      ),
    ));
  }

  void _maybeShowAway() {
    if (_awayShown || c.awaySummary == null) return;
    _awayShown = true;
    final msg = c.awaySummary!;
    c.awaySummary = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showDialog<void>(
        context: context,
        builder: (context) => PointerInterceptor(
          child: AlertDialog(
            backgroundColor: PetColors.cream,
            title: Text(
              '다녀오셨어요? 🐾',
              style: AppTheme.display(20, color: PetColors.brown),
            ),
            content: Text(
              '$msg\n\n입양하면 외출한 동안에도 강아지의 하루는 계속돼요.',
              style: const TextStyle(height: 1.5),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('확인'),
              ),
            ],
          ),
        ),
      );
    });
  }
}

// ======================================================================
// 우리 집 HUD
// ======================================================================

String _weatherText(SimController c) {
  final name = switch (c.weather) {
    'clear' => '맑음',
    'cloud' => '흐림',
    'rain' => '비',
    'snow' => '눈',
    _ => null,
  };
  return name == null ? '' : '  ·  $name ${c.temp}°';
}

class _HomeHud extends StatelessWidget {
  const _HomeHud({required this.c});
  final SimController c;

  @override
  Widget build(BuildContext context) {
    final s = c.s;

    final need = c.need;
    return Column(
      children: [
        Row(children: [
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(s.dogName,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1,
                        color: Color(0xff151515))),
                Text(
                    '함께한 지 ${s.day}일  ·  ${formatClock(s.simNow)}${_weatherText(c)}',
                    style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black87,
                        fontWeight: FontWeight.w600)),
              ])),
          if (s.speed != 1)
            PointerInterceptor(
                child: TextButton(
                    onPressed: () => showSpeedPicker(context, c),
                    child: Text('×${s.speed.round()}'))),
          // 웹에서는 3D 화면(iframe)이 클릭을 가져가서, 누르는 곳마다 감싸요
          PointerInterceptor(
              child: IconButton.filledTonal(
                  tooltip: '양육 메뉴',
                  onPressed: () => showSimMenu(context, c),
                  iconSize: 19,
                  constraints: const BoxConstraints.tightFor(width: 40, height: 40),
                  icon: const Icon(Icons.menu_rounded)))
        ]),
        if (MediaQuery.sizeOf(context).height > 570) ...[
          const SizedBox(height: 6),
          PointerInterceptor(child: _StatusCard(c: c)),
        ],
        const SizedBox(height: 8),
        // ---- 말풍선 ----
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: need == null
              ? const SizedBox(height: 40)
              : _NeedBubble(key: ValueKey(need), text: need),
        ),
        const Spacer(),
        // ---- 하단 ----
        if (c.padTraining != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _PadGuide(c: c, p: c.padTraining!),
          )
        else if (c.treatAiming)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Flexible(
                  child: _PromptPill(
                    icon: Icons.ads_click_rounded,
                    text: '바닥을 탭하면 간식을 던져요',
                    big: true,
                  ),
                ),
                const SizedBox(width: 8),
                HudChip(
                    icon: Icons.close_rounded,
                    label: '취소',
                    onTap: c.cancelTreat),
              ],
            ),
          )
        else if (!s.sleeping && need == null && s.pets < 3)
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: _PromptPill(
              icon: Icons.touch_app_rounded,
              text: '강아지를 탭해서 쓰다듬어 주세요',
            ),
          ),
        PointerInterceptor(child: _ActionDock(c: c)),
      ],
    );
  }
}

class _NeedBubble extends StatelessWidget {
  const _NeedBubble({super.key, required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.6, end: 1),
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutBack,
        builder: (context, t, child) => Transform.scale(scale: t, child: child),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x33000000),
                    blurRadius: 10,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Text(
                text,
                style: AppTheme.display(16, color: PetColors.brown),
              ),
            ),
            CustomPaint(size: const Size(16, 9), painter: _TailPainter()),
          ],
        ),
      ),
    );
  }
}

class _TailPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(p, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PromptPill extends StatelessWidget {
  const _PromptPill({required this.icon, required this.text, this.big = false});
  final IconData icon;
  final String text;
  final bool big;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: big ? 18 : 14,
          vertical: big ? 11 : 7,
        ),
        decoration: BoxDecoration(
          color: big ? PetColors.toast : const Color(0x99202022),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 16),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                text,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: big ? 14 : 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 상태 카드: 일곱 가지를 한 줄에 모두 보여 줘요. 누르면 자세히
class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.c});
  final SimController c;
  @override
  Widget build(BuildContext context) {
    return Material(
        color: const Color(0xebffffff),
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
            onTap: () => openSimPage(context, c, SimPage.status),
            child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                child: Row(children: [
                  for (final stat in Stat.values)
                    Expanded(child: _StatRing(stat, c.s.stats))
                ]))));
  }
}

class _StatRing extends StatelessWidget {
  const _StatRing(this.stat, this.stats);
  final Stat stat;
  final DogStats stats;

  @override
  Widget build(BuildContext context) {
    final v = stats[stat];
    // 친밀도는 천천히 쌓는 수치라 낮아도 경고하지 않아요
    final ok = stat == Stat.bond || stats.isOk(stat);
    final color = ok ? stat.color : const Color(0xFFE5484D);
    return Semantics(
      label: '${stat.label} ${v.round()}',
      excludeSemantics: true,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        SizedBox.square(
            dimension: 32,
            child: Stack(fit: StackFit.expand, children: [
              TweenAnimationBuilder<double>(
                  tween: Tween(end: v / 100),
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeOut,
                  builder: (_, t, __) => CircularProgressIndicator(
                      strokeCap: StrokeCap.round,
                      strokeWidth: 3.2,
                      value: t,
                      backgroundColor: color.withOpacity(.16),
                      color: color)),
              Icon(stat.icon, size: 15, color: color),
            ])),
        const SizedBox(height: 4),
        FittedBox(
            child: Text(stat.label,
                style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 10.5,
                    color: AppColors.textSecondary))),
        Text('${v.round()}',
            style: TextStyle(
                fontSize: 12,
                height: 1.2,
                fontWeight: FontWeight.w800,
                color: ok ? AppColors.textPrimary : color)),
      ]),
    );
  }
}

/// 아래 버튼 줄: 모든 돌봄을 한 줄에. 옆으로 밀면 더 나와요
class _ActionDock extends StatelessWidget {
  const _ActionDock({required this.c});
  final SimController c;

  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final st = s.stats;
    final buttons = <Widget>[
      if (c.hasMess)
        _ActionBtn(Icons.cleaning_services_rounded, '치우기', c.cleanUp,
            alert: true),
      if (st[Stat.health] < 60)
        _ActionBtn(
            Icons.local_hospital_rounded, '병원', () => _confirmVet(context),
            alert: true),
      _ActionBtn(Icons.restaurant_rounded, '밥 주기', c.feed,
          alert: st[Stat.fullness] < 25),
      _ActionBtn(Icons.cookie_rounded, '간식', c.giveTreat, on: c.treatAiming),
      _ActionBtn(Icons.sports_baseball_rounded, '놀기', c.playBall,
          alert: st[Stat.happiness] < 30),
      _ActionBtn(Icons.directions_walk_rounded, '산책', c.startWalk,
          alert: st[Stat.bladder] > 80),
      _ActionBtn(Icons.layers_rounded, '배변 훈련', c.startPadTraining,
          on: c.padTraining != null, alert: st[Stat.bladder] > 80),
      _ActionBtn(Icons.bathtub_rounded, '씻기', () => _washSheet(context),
          alert: st[Stat.cleanliness] < 30),
      _ActionBtn(
        s.sleeping ? Icons.wb_sunny_rounded : Icons.bedtime_rounded,
        s.sleeping ? '깨우기' : '재우기',
        c.toggleSleep,
        alert: !s.sleeping && st[Stat.energy] < 20,
      ),
      _ActionBtn(Icons.chair_rounded, '꾸미기',
          () => openSimPage(context, c, SimPage.shop)),
    ];
    return Container(
        constraints: const BoxConstraints(maxWidth: 470),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
            color: const Color(0xf5ffffff),
            borderRadius: BorderRadius.circular(22),
            boxShadow: const [
              BoxShadow(color: Colors.black12, blurRadius: 12)
            ]),
        child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
            child: Row(children: buttons)));
  }

  void _washSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => PointerInterceptor(
        child: _SheetBody(
          title: '어떻게 씻겨 줄까요?',
          children: [
            _SheetOption(Icons.brush_rounded, '빗질하기', '무료 · 털 엉킴 방지, 교감 +', () {
              Navigator.pop(ctx);
              c.brush();
            }),
            _SheetOption(
              Icons.bathtub_rounded,
              '욕조에서 목욕시키기',
              '₩300 · 직접 적시고 거품 내고 헹궈요 (2~4주 간격)',
              () {
                Navigator.pop(ctx);
                c.bathe();
              },
            ),
            _SheetOption(
              Icons.content_cut_rounded,
              '애견 미용실 (직접 해 보기)',
              '${formatWon(c.breed.salonCost)} · ${c.longCoat ? '빗질·클리퍼·가위' : '죽은 털 빗기·위생 미용'} 체험 (${c.breed.name} 기준)',
              () {
                Navigator.pop(ctx);
                c.groomingSalon();
              },
            ),
          ],
        ),
      ),
    );
  }

  void _confirmVet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => PointerInterceptor(
        child: _SheetBody(
          title: '동물병원에 갈까요?',
          children: [
            _SheetOption(Icons.local_hospital_rounded, '진료 받기',
                '약 ₩48,000 · 건강이 크게 회복돼요', () {
              Navigator.pop(ctx);
              c.vetCheckup();
            }),
            const Padding(
              padding: EdgeInsets.fromLTRB(4, 4, 4, 0),
              child: Text(
                '※ 게임 속 상황이에요. 실제 강아지가 아프면 꼭 동물병원에 문의하세요.',
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionBtn extends StatelessWidget {
  const _ActionBtn(this.icon, this.label, this.onTap,
      {this.alert = false, this.on = false});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool alert;

  /// 고르는 중 (다시 누르면 취소)
  final bool on;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: SizedBox(
        width: 52,
        height: 54,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Badge(
              isLabelVisible: alert,
              smallSize: 8,
              backgroundColor: const Color(0xFFFF5A5A),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: on ? PetColors.orange : AppColors.primaryLight,
                ),
                child: Icon(on ? Icons.close_rounded : icon,
                    size: 18, color: on ? Colors.white : PetColors.orangeDeep),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              on ? '취소' : label,
              maxLines: 1,
              softWrap: false,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetBody extends StatelessWidget {
  const _SheetBody({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(12),
      child: Material(
        color: PetColors.cream,
        borderRadius: BorderRadius.circular(26),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  title,
                  style: AppTheme.display(20, color: PetColors.brown),
                ),
                const SizedBox(height: 12),
                ...children,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SheetOption extends StatelessWidget {
  const _SheetOption(this.icon, this.title, this.sub, this.onTap);
  final IconData icon;
  final String title;
  final String sub;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: PetColors.tile,
        borderRadius: BorderRadius.circular(18),
        child: ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          leading: PetorialIconBox(icon),
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          subtitle: Text(sub),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: onTap,
        ),
      ),
    );
  }
}

// ======================================================================
// 산책 HUD
// ======================================================================

class _WalkHud extends StatelessWidget {
  const _WalkHud({required this.c});
  final SimController c;

  @override
  Widget build(BuildContext context) {
    final w = c.walk!;
    final s = c.s;
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Flexible(
              child: HudPanel(
                padding: const EdgeInsets.fromLTRB(6, 6, 16, 8),
                radius: 26,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [PetColors.orange, PetColors.orangeDeep],
                        ),
                      ),
                      child: const Icon(Icons.directions_walk_rounded,
                          size: 18, color: Colors.white),
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(c.activityTitle, style: AppTheme.display(19, color: PetColors.brown)),
                          const SizedBox(height: 4),
                          SizedBox(
                            width: 150,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: w.progress,
                                minHeight: 7,
                                backgroundColor: AppColors.track,
                                color: PetColors.orange,
                              ),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '공원 산책로 · ${(w.progress * 100).round()}% · 줄 훈련 ${w.pullsOk}/${w.pullsTotal}'
                            '${w.potty == PottyPhase.carry ? ' · 🛍️ 봉투 들고 있음' : (w.relieved ? ' · 배변 ✓' : '')}',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            HudChip(
                icon: Icons.home_rounded, label: '집으로', onTap: c.finishWalk),
          ],
        ),
        const SizedBox(height: 8),
        Align(alignment: Alignment.centerLeft, child: w.pottyActive || w.potty == PottyPhase.carry
                ? _WalkPottyGuide(w: w)
                : _QuestPanel(w: w)),
        const Spacer(),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.bottomLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 190),
                  child: HudPanel(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(s.dogName, style: AppTheme.display(16, color: PetColors.brown)),
                            const Spacer(),
                            BondHearts(bond: s.stats[Stat.bond], size: 13),
                          ],
                        ),
                        const SizedBox(height: 6),
                        StatGauge(
                          stat: Stat.energy,
                          value: s.stats[Stat.energy],
                          dark: false,
                        ),
                        const SizedBox(height: 5),
                        StatGauge(
                          stat: Stat.happiness,
                          value: s.stats[Stat.happiness],
                          dark: false,
                        ),
                        const SizedBox(height: 5),
                        StatGauge(
                          stat: Stat.bladder,
                          value: s.stats[Stat.bladder],
                          dark: false,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            if (w.potty == PottyPhase.cleanup)
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  HudChip(
                    icon: Icons.visibility_off_rounded,
                    label: '그냥 가기',
                    onTap: c.pottySkipCleanup,
                  ),
                  const SizedBox(height: 8),
                  _PottyButton(c: c),
                ],
              )
            else if (w.meet != null && !w.meet!.needsLeash)
              _MeetPanel(c: c, m: w.meet!)
            else
              w.pottyActive ? _PottyButton(c: c) : _LeashButton(c: c),
          ],
        ),
      ],
    );
  }
}

/// 지금 몇 번째 단계이고 무엇을 하면 되는지 알려 주는 카드
class _GuideCard extends StatelessWidget {
  const _GuideCard({
    required this.steps,
    required this.now,
    required this.title,
    required this.body,
    this.action,
    this.onAction,
    this.onStop,
  });
  final List<String> steps;
  final int now;
  final String title;
  final String body;
  final String? action;
  final VoidCallback? onAction;
  final VoidCallback? onStop;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 430),
      child: HudPanel(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              for (final (i, s) in steps.indexed)
                Expanded(
                  child: Column(children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      height: 4,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        color: i < now
                            ? const Color(0xffffb8a3)
                            : i == now
                                ? PetColors.orange
                                : AppColors.track,
                      ),
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      child: Text(
                        s,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight:
                              i == now ? FontWeight.w800 : FontWeight.w600,
                          color: i == now
                              ? PetColors.orangeDeep
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ]),
                ),
            ]),
            const SizedBox(height: 10),
            Text(title,
                style: AppTheme.display(15, color: AppColors.textPrimary)),
            const SizedBox(height: 3),
            Text(body,
                style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: AppColors.textSecondary)),
            if (action != null || onStop != null) ...[
              const SizedBox(height: 10),
              Row(children: [
                if (onStop != null)
                  TextButton(
                      onPressed: onStop,
                      child: const Text('그만하기',
                          style: TextStyle(
                              fontSize: 13, color: AppColors.textSecondary))),
                const SizedBox(width: 8),
                if (action != null)
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(44)),
                      onPressed: onAction,
                      child: Text(action!),
                    ),
                  ),
              ]),
            ],
          ],
        ),
      ),
    );
  }
}

/// 산책 중 볼일 볼 때: 단계별 안내
class _WalkPottyGuide extends StatelessWidget {
  const _WalkPottyGuide({required this.w});
  final WalkSession w;

  @override
  Widget build(BuildContext context) {
    final (now, title, body) = switch (w.potty) {
      PottyPhase.sniffing => (
          0,
          '킁킁대며 맴돌면 볼일 신호예요',
          '오른쪽 아래 "멈추기"를 눌러 자리를 고르게 기다려 주세요.'
        ),
      PottyPhase.going => (1, '볼일을 보고 있어요', '말을 걸거나 줄을 당기지 말고 조용히 기다려요.'),
      PottyPhase.praise => (
          2,
          '끝났어요! 바로 칭찬해요',
          '오른쪽 아래 "칭찬하기"를 눌러요. 1~2초 안에 칭찬해야 밖에서 싸는 걸 배워요.'
        ),
      PottyPhase.cleanup => w.pottyPoop
          ? (3, '봉투로 주워요', '길 위의 응가를 손가락으로 탭하세요.')
          : (3, '물을 뿌려요', '길 위의 물방울을 손가락으로 탭하세요.'),
      _ => (4, '봉투를 들고 계속 걸어요', '앞에 쓰레기통이 나오면 "배변봉투 수거함"을 탭해서 버려요.'),
    };
    return _GuideCard(
      steps: [
        '멈추기',
        '기다리기',
        '칭찬',
        '치우기',
        if (w.pottyPoop && now >= 3) '버리기',
      ],
      now: now,
      title: title,
      body: body,
    );
  }
}

/// 집 배변 패드 훈련: 단계별 안내와 버튼
class _PadGuide extends StatelessWidget {
  const _PadGuide({required this.c, required this.p});
  final SimController c;
  final PadSession p;

  @override
  Widget build(BuildContext context) {
    final name = c.s.dogName;
    final (now, title, body, action, onAction) = switch (p.phase) {
      PadPhase.signal => p.dry
          ? (
              0,
              '지금은 마렵지 않아요',
              '대신 패드와 친해지는 연습을 해요. 밥 먹은 뒤, 자고 일어난 뒤, 신나게 논 뒤에 다시 하면 진짜 훈련을 할 수 있어요.',
              '패드로 데려가기',
              c.padLead
            )
          : (
              0,
              '$name의 신호를 봐요',
              '바닥을 킁킁대며 빙글빙글 돌면 마렵다는 뜻이에요. 지금 바로 패드로 데려가요.',
              '패드로 데려가기',
              c.padLead
            ),
      PadPhase.leading => (1, '패드로 가는 중이에요', '안아 옮기기보다 스스로 걸어가게 이끌어요.', null, null),
      PadPhase.going => (2, '볼일을 보고 있어요', '빤히 보거나 말을 걸지 말고 조용히 기다려요.', null, null),
      PadPhase.praise => (
          p.dry ? 2 : 3,
          p.dry ? '패드 냄새를 맡았어요!' : '패드에 성공했어요!',
          '바로 칭찬하고 간식을 줘요. "패드에 가면 좋은 일이 생겨"를 배워요.',
          '칭찬하기',
          c.padPraise
        ),
      PadPhase.change => (
          4,
          '이제 패드를 갈아요',
          '더러운 패드는 밟기 싫어해서 다른 곳에 쌀 수 있어요. 바로 갈아 주세요.',
          '새 패드로 갈기',
          c.padChange
        ),
    };
    return _GuideCard(
      steps: p.dry
          ? const ['준비', '패드로', '칭찬']
          : const ['신호', '패드로', '볼일', '칭찬', '패드 갈기'],
      now: now,
      title: title,
      body: body,
      action: action,
      onAction: onAction,
      onStop: p.phase == PadPhase.change ? null : c.stopPadTraining,
    );
  }
}

/// 산책 퀘스트 목록. 누르면 접고 펼쳐요
class _QuestPanel extends StatefulWidget {
  const _QuestPanel({required this.w});
  final WalkSession w;

  @override
  State<_QuestPanel> createState() => _QuestPanelState();
}

class _QuestPanelState extends State<_QuestPanel> {
  bool _open = false;

  @override
  void didUpdateWidget(_QuestPanel old) {
    super.didUpdateWidget(old);
    // 사람이나 강아지가 다가오면 얼굴을 가리지 않게 접어요
    if (widget.w.meet != null && !_met) _open = false;
    _met = widget.w.meet != null;
  }

  bool _met = false;

  @override
  Widget build(BuildContext context) {
    final w = widget.w;
    final left = w.quests.keys.where((q) => !w.isDone(q)).toList();
    // 누가 다가오는 동안에는 한 줄로 줄여 얼굴이 보이게 해요
    final shown = _open
        ? w.quests.keys.toList()
        : left.take(w.meet == null ? 1 : 0).toList();
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 236),
      child: HudPanel(
        padding: EdgeInsets.zero,
        radius: 16,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => setState(() => _open = !_open),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 8, 9),
              child: AnimatedSize(
                duration: const Duration(milliseconds: 200),
                alignment: Alignment.topLeft,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const Icon(Icons.star_rounded,
                          size: 16, color: PetColors.orange),
                      const SizedBox(width: 4),
                      Expanded(
                          child: Text(
                              '산책 퀘스트 ${w.questsDone}/${w.quests.length}',
                              style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary))),
                      Icon(
                          _open
                              ? Icons.expand_less_rounded
                              : Icons.expand_more_rounded,
                          size: 18,
                          color: AppColors.textSecondary),
                    ]),
                    if (left.isEmpty && !_open)
                      const Text('모두 끝냈어요! 🎉',
                          style: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w700)),
                    for (final q in shown)
                      _QuestLine(q, w.quests[q]!, hint: !w.isDone(q)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuestLine extends StatelessWidget {
  const _QuestLine(this.q, this.n, {this.hint = false});
  final WalkQuest q;
  final int n;
  final bool hint;

  @override
  Widget build(BuildContext context) {
    final done = n >= q.goal;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(q.emoji, style: const TextStyle(fontSize: 14)),
        const SizedBox(width: 6),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(q.title,
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: done
                        ? AppColors.textSecondary
                        : AppColors.textPrimary)),
            if (hint)
              Text(q.hint,
                  style: const TextStyle(
                      fontSize: 11, color: AppColors.textSecondary)),
          ]),
        ),
        const SizedBox(width: 6),
        if (done)
          const Icon(Icons.check_circle_rounded, size: 17, color: PetColors.orange)
        else
          Text('$n/${q.goal}',
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: PetColors.orangeDeep)),
      ]),
    );
  }
}

/// 산책 결과: 퀘스트별 성공 여부와 산책 단계
class _QuestResult extends StatelessWidget {
  const _QuestResult({required this.r});
  final WalkResult r;

  @override
  Widget build(BuildContext context) {
    final before = WalkLevel.of(r.xpBefore);
    final now = WalkLevel.of(r.xpBefore + r.xp);
    final up = now.level > before.level;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: AppTheme.card,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
              child: Text('Lv.${now.level} ${now.title}',
                  style: AppTheme.display(16, color: PetColors.brown))),
          Text('+${r.xp}',
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: PetColors.orangeDeep)),
        ]),
        const SizedBox(height: 8),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: up ? 0 : before.ratio, end: now.ratio),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (_, t, __) => ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
                value: t,
                minHeight: 8,
                backgroundColor: AppColors.track,
                color: PetColors.orange),
          ),
        ),
        const SizedBox(height: 5),
        Text(
            up
                ? '산책 단계가 올랐어요! 🎉'
                : '다음 단계까지 ${now.need - now.into}',
            style:
                const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
        for (final e in r.quests.entries) _QuestLine(e.key, e.value),
      ]),
    );
  }
}

/// 산책 중 다른 강아지와 인사하기: 단계마다 안내 + 고르기
class _MeetPanel extends StatelessWidget {
  const _MeetPanel({required this.c, required this.m});
  final SimController c;
  final MeetSession m;

  @override
  Widget build(BuildContext context) {
    final (
      String title,
      String body,
      List<(String, String, VoidCallback)> btns,
    ) = switch (m.phase) {
      MeetPhase.spotted => (
          '🐕 앞에서 강아지가 와요',
          '5m쯤 떨어져 있을 때 멈추고, 상대 보호자에게 먼저 물어요.',
          [
            ('✋', '멈추고 "인사해도 될까요?"', c.meetAsk),
            ('🚶', '인사 없이 지나가기', c.meetSkip)
          ],
        ),
      MeetPhase.asking => ('🙋 "인사해도 될까요?"', '상대 보호자의 대답을 기다려요…', const []),
      MeetPhase.reading => (
          '👀 상대 강아지 신호 읽기',
          '${m.sig.emoji} ${m.look}',
          [
            ('🐾', '다가가기', () => c.meetRead(true)),
            ('↔️', '거리 두고 지나가기', () => c.meetRead(false)),
          ],
        ),
      MeetPhase.how => (
          '↪️ 어떻게 다가갈까요?',
          '줄은 짧게 잡되 당기지 않고, 엉키지 않게 해요.',
          [
            ('↪️', '반원 그리며 옆쪽으로', () => c.meetHow(true)),
            ('⬆️', '정면으로 곧장', () => c.meetHow(false)),
          ],
        ),
      MeetPhase.approaching => ('🐾 다가가는 중…', '줄은 느슨하게!', const []),
      MeetPhase.sniffing => (
          '👃 냄새 인사 ${m.t.toStringAsFixed(1)}초',
          m.second ? '조금만 더 맡고 다시 불러요.' : '엉덩이·옆구리 냄새를 3초쯤 맡게 한 뒤 밝게 불러요.',
          [('👋', '"가자!"', c.meetGo)],
        ),
      MeetPhase.again => (
          '🔁 다시 인사할까요?',
          '${m.again.emoji} ${m.againLook}',
          [
            ('🐾', '조금 더 인사', () => c.meetAgain(true)),
            ('👋', '인사 끝내기', () => c.meetAgain(false)),
          ],
        ),
      MeetPhase.warned => (
          '💢 으르렁!',
          '혼내지 말고 조용히 거리를 벌려요. 손은 개들 사이에 넣지 않아요.',
          const [],
        ),
      _ => ('🐾', '', const []),
    };
    return PointerInterceptor(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 250),
        child: HudPanel(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: AppTheme.display(16, color: PetColors.brown)),
              if (body.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  body,
                  style: const TextStyle(
                    color: PetColors.brown,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                  ),
                ),
              ],
              if (m.phase == MeetPhase.sniffing && !m.second) ...[
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: (m.t / 5.5).clamp(0.0, 1.0),
                    minHeight: 7,
                    backgroundColor: AppColors.track,
                    color: m.t < 1.5
                        ? AppColors.trackDark
                        : m.t < 4.5
                            ? PetColors.mint
                            : const Color(0xFFFF8A7A),
                  ),
                ),
              ],
              for (final (e, label, onTap) in btns) ...[
                const SizedBox(height: 8),
                Material(
                  color: PetColors.tile,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: onTap,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          Text(e, style: const TextStyle(fontSize: 18)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(label, style: AppTheme.display(14, color: PetColors.brown)),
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
      ),
    );
  }
}

/// 누르고 있는 동안 리드줄 짧게 잡기
class _LeashButton extends StatelessWidget {
  const _LeashButton({required this.c});
  final SimController c;

  @override
  Widget build(BuildContext context) {
    final w = c.walk;
    final on = w?.short ?? false;
    final alert = (w?.pulling ?? false) && !on;
    return PointerInterceptor(
      child: Listener(
        onPointerDown: (_) => c.setLeashShort(true),
        onPointerUp: (_) => c.setLeashShort(false),
        onPointerCancel: (_) => c.setLeashShort(false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: on || alert ? 88 : 80,
          height: on || alert ? 88 : 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: alert
                  ? [const Color(0xFFFF5A5A), const Color(0xFFD83A3A)]
                  : on
                      ? [const Color(0xFFFF8A5C), PetColors.orangeDeep]
                      : [PetColors.orange, PetColors.orangeDeep],
            ),
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: [
              BoxShadow(
                color: (alert ? Colors.redAccent : PetColors.orange)
                    .withOpacity(on || alert ? 0.7 : 0.35),
                blurRadius: on || alert ? 24 : 10,
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.back_hand_rounded,
                  size: 21, color: Colors.white),
              Text('짧게 잡기', style: AppTheme.display(15)),
              Text(
                on ? '잡는 중' : '꾹 누르기',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 마당·욕실 같은 미니게임 공통 상단 배너 + 하단 안내
class _MiniGameHud extends StatelessWidget {
  const _MiniGameHud({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.instruction,
    required this.endLabel,
    required this.onEnd,
    this.progress,
    this.color = PetColors.orange,
    this.steps,
    this.trailing,
  });
  final String icon;
  final String title;
  final String subtitle;
  final String instruction;
  final String endLabel;
  final VoidCallback onEnd;
  final double? progress;
  final Color color;
  final Widget? steps;

  /// 안내 문구 위 오른쪽에 붙는 버튼
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Flexible(
              child: HudPanel(
                padding: const EdgeInsets.fromLTRB(6, 6, 16, 8),
                radius: 26,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: color,
                      ),
                      child: Text(icon, style: const TextStyle(fontSize: 20)),
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(title, style: AppTheme.display(19, color: PetColors.brown)),
                          if (progress != null) ...[
                            const SizedBox(height: 4),
                            SizedBox(
                              width: 150,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: progress,
                                  minHeight: 7,
                                  backgroundColor: AppColors.track,
                                  color: color,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 3),
                          Text(
                            subtitle,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            HudChip(icon: Icons.home_rounded, label: endLabel, onTap: onEnd),
          ],
        ),
        if (steps != null) ...[const SizedBox(height: 10), steps!],
        const Spacer(),
        if (trailing != null) ...[
          Align(alignment: Alignment.centerRight, child: trailing),
          const SizedBox(height: 10),
        ],
        _PromptPill(
          icon: Icons.touch_app_rounded,
          text: instruction,
          big: true,
        ),
        const SizedBox(height: 18),
      ],
    );
  }
}

class _YardHud extends StatelessWidget {
  const _YardHud({required this.c});
  final SimController c;

  @override
  Widget build(BuildContext context) {
    final n = c.fetchCount;
    return _MiniGameHud(
      icon: '🎾',
      title: '마당 공놀이',
      subtitle: '공 물어 오기 $n / $fetchGoal',
      progress: n / fetchGoal,
      instruction: n >= fetchGoal
          ? '최고예요! 집으로 돌아가요 🏠'
          : (c.ballInAir ? '${c.s.dogName} 달려간다! 🐕💨' : '잔디를 탭해서 공을 던져 주세요'),
      endLabel: '끝내기',
      onEnd: c.finishYard,
    );
  }
}

class _BathHud extends StatelessWidget {
  const _BathHud({required this.c});
  final SimController c;

  @override
  Widget build(BuildContext context) {
    final i = c.bathStep.clamp(0, bathSteps.length - 1);
    final done = c.bathStep >= bathSteps.length || c.bathDone;
    final (emoji, name, guide) = bathSteps[i];
    return _MiniGameHud(
      icon: '🛁',
      title: done ? '목욕 끝!' : '$emoji $name',
      subtitle: done ? '뽀송뽀송해졌어요' : '${i + 1}단계 / ${bathSteps.length}단계',
      progress: done ? 1 : c.bathProgress,
      color: PetColors.orange,
      instruction: done ? '부르르~ 물기를 털어요! 💦' : '$guide (강아지 위를 문지르기)',
      endLabel: done ? '집으로' : '그만하기',
      onEnd: c.cancelBath,
      steps: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var k = 0; k < bathSteps.length; k++)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 3),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: k < c.bathStep || done
                      ? PetColors.orange
                      : (k == i ? PetColors.toast : const Color(0x66202022)),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: k == i && !done ? Colors.white : Colors.transparent,
                    width: 1.5,
                  ),
                ),
                child: Text(
                  '${bathSteps[k].$1} ${bathSteps[k].$2}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SalonHud extends StatelessWidget {
  const _SalonHud({required this.c});
  final SimController c;

  @override
  Widget build(BuildContext context) {
    final steps = c.groomSteps;
    final i = c.groomStep.clamp(0, steps.length - 1);
    final done = c.groomStep >= steps.length || c.groomDone;
    final (emoji, name, guide) = steps[i];
    const color = PetColors.orange;
    return _MiniGameHud(
      icon: '✂️',
      title: done ? '미용 완성!' : '$emoji $name',
      subtitle: done
          ? '거울 속 모습이 마음에 드나요?'
          : '${i + 1}단계 / ${steps.length}단계 · 베임 ${c.groomNicks}번',
      progress: done ? 1 : c.groomProgress,
      color: color,
      instruction: done
          ? (c.groomNicks == 0
              ? '다치지 않고 끝냈어요! 리본도 달았어요 🎀'
              : '꿈틀댈 땐 손을 떼야 안전해요')
          : c.groomWiggling
              ? '⚠️ 꿈틀거려요! 손을 떼고 기다려요'
              : '$guide (강아지 위를 문지르기)',
      endLabel: done ? '집으로' : '그만하기',
      onEnd: c.cancelSalon,
      trailing: done
          ? null
          : HudChip(
              icon: Icons.rotate_right_rounded,
              label: '돌려 세우기',
              onTap: c.salonTurn),
      steps: PointerInterceptor(
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var k = 0; k < steps.length; k++)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: k < c.groomStep || done
                      ? color
                      : (k == i ? PetColors.toast : const Color(0x66202022)),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: k == i && !done ? Colors.white : Colors.transparent,
                    width: 1.5,
                  ),
                ),
                child: Text(
                  '${steps[k].$1} ${steps[k].$2}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// 실외배변 연습 버튼: 냄새 맡을 때 "멈추기", 볼일 직후 "칭찬하기"
class _PottyButton extends StatelessWidget {
  const _PottyButton({required this.c});
  final SimController c;

  @override
  Widget build(BuildContext context) {
    final w = c.walk!;
    final (emoji, label, sub, colors, onTap, limit) = switch (w.potty) {
      PottyPhase.sniffing => (
          '✋',
          '멈추기',
          '기다려 주기',
          [PetColors.orange, PetColors.orangeDeep],
          c.pottyStop,
          w.guided ? 0.0 : 5.0,
        ),
      PottyPhase.praise => (
          '🍪',
          '칭찬하기',
          '지금 바로!',
          [PetColors.orange, PetColors.orangeDeep],
          c.pottyPraise,
          w.guided ? 0.0 : 4.0,
        ),
      PottyPhase.cleanup => (
          w.pottyPoop ? '🛍️' : '💦',
          w.pottyPoop ? '줍기' : '물 뿌리기',
          w.pottyPoop ? '💩를 탭해요' : '💧를 탭해요',
          [PetColors.orange, PetColors.orangeDeep],
          null,
          0.0,
        ),
      _ => (
          w.pottyPoop ? '💩' : '💧',
          '볼일 중',
          '조용히 기다려요',
          [const Color(0xFF9AA5B1), const Color(0xFF6B7682)],
          null,
          0.0,
        ),
    };
    final left = limit == 0 ? 0.0 : (1 - w.pottyT / limit).clamp(0.0, 1.0);
    return PointerInterceptor(
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 92,
          height: 92,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (limit > 0)
                SizedBox(
                  width: 92,
                  height: 92,
                  child: CircularProgressIndicator(
                    value: left,
                    strokeWidth: 5,
                    color: Colors.white,
                    backgroundColor: Colors.white24,
                  ),
                ),
              Container(
                width: 82,
                height: 82,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: colors,
                  ),
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: colors.first.withOpacity(0.7),
                      blurRadius: onTap == null ? 8 : 24,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(emoji, style: const TextStyle(fontSize: 17)),
                    Text(label, style: AppTheme.display(15)),
                    Text(
                      sub,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _cleanupLine(WalkResult r) {
  if (r.skipped) {
    return r.poop ? '🙈 응가를 치우지 않고 지나갔어요' : '🙈 쉬 자리를 그냥 두고 갔어요';
  }
  if (!r.poop) return r.cleaned ? '💦 쉬 자리에 물을 뿌려 정리했어요' : '';
  final wrong = r.wrongBin > 0 ? ' (잘못 버리려다 ${r.wrongBin}번 멈칫)' : '';
  return switch (r.disposal) {
    'bin' => '🛍️ 직접 주워 배변봉투 수거함에 버렸어요$wrong',
    'home' => '🛍️ 직접 주워 집 종량제 봉투에 버렸어요$wrong',
    _ => '🛍️ 직접 주웠어요',
  };
}

class _WalkResultOverlay extends StatelessWidget {
  const _WalkResultOverlay({required this.c});
  final SimController c;

  @override
  Widget build(BuildContext context) {
    final r = c.lastWalk!;
    final gains = r.gains.entries
        .where((e) => e.key != Stat.bladder && e.value.abs() >= 1)
        .toList();
    final peed = r.relieved;
    return PointerInterceptor(
      child: Container(
        color: Colors.black45,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Material(
            color: PetColors.cream,
            borderRadius: BorderRadius.circular(26),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    r.progress >= 1 ? '🏁' : '🏠',
                    style: const TextStyle(fontSize: 32),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    r.progress >= 1 ? '산책 완료!' : '산책을 일찍 끝냈어요',
                    style: AppTheme.display(23, color: PetColors.brown),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${r.minutes}분 산책${peed ? ' · 배변 해결 🚽' : ''}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  if (r.quests.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _QuestResult(r: r),
                  ],
                  if (r.relieved) ...[
                    const SizedBox(height: 6),
                    Text(
                      switch (r.praise) {
                        'perfect' =>
                          '🚽 실외배변 성공 + 바로 칭찬! 훈련 +${r.pottyGain.round()}',
                        'late' =>
                          '🚽 실외배변 성공 · 칭찬이 조금 늦었어요 (+${r.pottyGain.round()})',
                        _ => '🚽 실외배변은 했지만 칭찬을 놓쳤어요 (+${r.pottyGain.round()})',
                      },
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: r.praise == 'perfect'
                            ? PetColors.mint
                            : PetColors.orangeDeep,
                      ),
                    ),
                    Text(
                      '실외배변 훈련도 ${c.s.pottyTraining.round()}점 · 훈련될수록 집에서 오래 참아요',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _cleanupLine(r),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: r.skipped || r.wrongBin > 0
                            ? PetColors.orangeDeep
                            : PetColors.mint,
                      ),
                    ),
                    if (r.poop && !r.skipped)
                      const Text(
                        '배변봉투는 재활용이 안 되는 일반쓰레기예요. 반려견 배변봉투 수거함이 없으면 집에 가져가 종량제 봉투에 버려요.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11.5, color: Colors.black54),
                      ),
                  ] else if (r.pottyMissed > 0) ...[
                    const SizedBox(height: 6),
                    const Text(
                      '🚽 볼일 신호를 놓쳤어요. 킁킁대며 맴돌면 멈춰서 기다려 주세요.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: PetColors.orangeDeep,
                      ),
                    ),
                  ],
                  if (r.pullsTotal > 0) ...[
                    const SizedBox(height: 6),
                    Text(
                      '🦮 줄 당김 훈련 ${r.pullsOk} / ${r.pullsTotal} 성공',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: r.pullsOk == r.pullsTotal
                            ? PetColors.mint
                            : PetColors.orangeDeep,
                      ),
                    ),
                    const Text(
                      '당길 때 따라가지 않고 멈춰 서면, 줄이 느슨할 때만 앞으로 갈 수 있다는 걸 배워요.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final g in gains)
                        Chip(
                          label: Text(
                            '${g.key.emoji} ${g.key.label} ${g.value > 0 ? '+' : ''}${g.value.round()}',
                          ),
                          backgroundColor: g.value > 0
                              ? AppColors.field
                              : AppColors.primaryLight,
                          side: BorderSide.none,
                        ),
                    ],
                  ),
                  if (r.manners.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Builder(
                      builder: (_) {
                        final good = r.manners.where((e) => e.$1).length;
                        return Text(
                          '🐾 산책 예절 $good / ${r.manners.length}'
                          '${r.mannersGain > 0 ? ' · 예절 점수 +${r.mannersGain.round()}' : ''}',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: good == r.manners.length
                                ? PetColors.mint
                                : PetColors.orangeDeep,
                          ),
                        );
                      },
                    ),
                    for (final (ok, line) in r.manners)
                      Text(
                        '${ok ? '✅' : '⚠️'} $line',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Colors.black54,
                        ),
                      ),
                    const Text(
                      '집 소파를 누르면 산책 예절을 다시 공부할 수 있어요 📖',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11.5, color: Colors.black45),
                    ),
                  ],
                  if (r.progress < 0.5) ...[
                    const SizedBox(height: 10),
                    const Text(
                      '산책이 짧으면 배변·에너지 해소가 부족해요. 하루 1~2번, 20~30분 이상이 좋아요.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12.5, color: Colors.black54),
                    ),
                  ],
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: PetColors.orange,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(19),
                        ),
                      ),
                      onPressed: c.clearWalkResult,
                      child: Text('좋아요', style: AppTheme.display(17)),
                    ),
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
