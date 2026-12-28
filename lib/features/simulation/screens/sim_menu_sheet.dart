import 'package:flutter/material.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/state/app_state.dart';
import '../../../core/theme/app_theme.dart';
import '../controller/sim_controller.dart';
import 'care_log_screen.dart';
import '../util/josa.dart';
import 'cost_report_screen.dart';
import 'readiness_screen.dart';
import 'room_photo_screen.dart';
import 'shop_screen.dart';
import 'status_screen.dart';

/// 발표·시험용 메뉴. 평소 앱에서는 안 보여요.
/// 켜기: flutter run --dart-define=DEMO_TOOLS=true
const _devTools = bool.fromEnvironment('DEMO_TOOLS');

enum SimPage { status, cost, readiness, log, shop }

void openSimPage(BuildContext context, SimController c, SimPage page) {
  final Widget screen = switch (page) {
    SimPage.status => StatusScreen(c: c),
    SimPage.cost => CostReportScreen(c: c),
    SimPage.readiness => ReadinessScreen(c: c),
    SimPage.log => CareLogScreen(c: c),
    SimPage.shop => ShopScreen(c: c),
  };
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
}

void showSimMenu(BuildContext context, SimController c) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      void go(SimPage p) {
        Navigator.pop(ctx);
        openSimPage(context, c, p);
      }

      return PointerInterceptor(
        child: Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
          decoration: ShapeDecoration(
            color: PetColors.cream,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(26),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('메뉴', style: AppTheme.display(20, color: PetColors.brown)),
                const SizedBox(height: 12),
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 1.25,
                  children: [
                    _MenuTile(Icons.pets_rounded, '상태 정보', () => go(SimPage.status)),
                    _MenuTile(Icons.account_balance_wallet_rounded, '비용 리포트', () => go(SimPage.cost)),
                    _MenuTile(Icons.flag_rounded, '입양 준비도', () => go(SimPage.readiness)),
                    _MenuTile(Icons.menu_book_rounded, '돌봄 기록', () => go(SimPage.log)),
                    _MenuTile(Icons.chair_rounded, '집 꾸미기', () => go(SimPage.shop)),
                    _MenuTile(Icons.school_rounded, '산책 예절', () {
                      Navigator.pop(ctx);
                      c.openManners();
                    }),
                  ],
                ),
                const SizedBox(height: 10),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.add_a_photo_rounded),
                  title: const Text('우리 집 사진으로 꾸미기'),
                  onTap: () {
                    Navigator.pop(ctx);
                    RoomPhotoScreen.open(context, c);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.edit_rounded),
                  title: const Text('강아지 이름 바꾸기'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _rename(context, c);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.speed_rounded),
                  title: const Text('시간 배속'),
                  subtitle: Text(
                    speedOptions
                        .firstWhere(
                          (o) => o.$1 == c.s.speed,
                          orElse: () => speedOptions.first,
                        )
                        .$2,
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    showSpeedPicker(context, c);
                  },
                ),
                if (_devTools) ...[
                ListTile(
                  leading: const Icon(Icons.bolt_rounded),
                  title: const Text('돌발 이벤트 바로 보기'),
                  subtitle: const Text('테스트·발표용'),
                  onTap: () {
                    Navigator.pop(ctx);
                    c.triggerRandomEvent();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.savings_rounded),
                  title: const Text('용돈 받기 (+₩2,000,000)'),
                  subtitle: const Text('테스트·발표용 · 예산에 더해져요'),
                  onTap: () {
                    Navigator.pop(ctx);
                    c.addTestMoney();
                  },
                ),
                ],
                ListTile(
                  leading: const Icon(
                    Icons.restart_alt_rounded,
                    color: Colors.redAccent,
                  ),
                  title: const Text(
                    '처음부터 다시 시작',
                    style: TextStyle(color: Colors.redAccent),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _confirmReset(context, c);
                  },
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

void showSpeedPicker(BuildContext context, SimController c) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) => PointerInterceptor(
      child: Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
        decoration: ShapeDecoration(
          color: PetColors.cream,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(26),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '시간 배속',
                style: AppTheme.display(20, color: PetColors.brown),
              ),
              const SizedBox(height: 6),
              const Text(
                '실제 시간으로 키우면 진짜 강아지와 같은 리듬을 체험할 수 있어요. 빠르게 둘러보고 싶을 때만 배속을 올리세요.',
                style: TextStyle(fontSize: 13, height: 1.5),
              ),
              const SizedBox(height: 8),
              for (final (v, label) in speedOptions)
                ListTile(
                  leading: Icon(
                    c.s.speed == v
                        ? Icons.check_circle_rounded
                        : Icons.circle_outlined,
                    color: c.s.speed == v
                        ? PetColors.orange
                        : AppColors.trackDark,
                  ),
                  title: Text(
                    label,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  onTap: () {
                    c.setSpeed(v);
                    Navigator.pop(ctx);
                  },
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<void> _rename(BuildContext context, SimController c) async {
  final t = TextEditingController(text: c.s.dogName);
  final name = await showDialog<String>(
    context: context,
    builder: (ctx) => PointerInterceptor(
      child: AlertDialog(
        backgroundColor: PetColors.cream,
        title: const Text('강아지 이름'),
        content: TextField(
          controller: t,
          autofocus: true,
          maxLength: 8,
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, t.text),
            child: const Text('저장'),
          ),
        ],
      ),
    ),
  );
  final n = name?.trim() ?? '';
  if (n.isEmpty) return;
  c.rename(n);
  if (!context.mounted) return;
  // 앱 전체에서 같은 이름을 쓰도록 강아지 프로필도 바꿔요
  final state = context.read<AppState>();
  final dog = state.virtualDogs.firstOrNull;
  if (dog != null) await state.updateDog(dog.copyWith(name: n));
}

Future<void> _confirmReset(BuildContext context, SimController c) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => PointerInterceptor(
      child: AlertDialog(
        backgroundColor: PetColors.cream,
        title: const Text('처음부터 다시 할까요?'),
        content: Text('${josa(c.s.dogName, '과', '와')} 지낸 상태, 지출, 기록이 모두 지워져요. 견종은 그대로예요.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('취소'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('초기화'),
          ),
        ],
      ),
    ),
  );
  if (ok == true) await c.reset();
}

class _MenuTile extends StatelessWidget {
  const _MenuTile(this.icon, this.label, this.onTap);
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: PetColors.tile,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 21, color: PetColors.orange),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 12.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
