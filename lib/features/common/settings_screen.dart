import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_colors.dart';
import '../../core/models/app_notification.dart';
import '../../core/state/app_state.dart';
import '../../core/state/notification_center.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/widgets.dart';
import '../tutorial/tutorial_progress.dart';

/// 설정: 알림, 모드, 프로필, 반려견, 데이터 관리
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _toggleNotifications(BuildContext context, bool on) async {
    final state = context.read<AppState>();
    if (on) {
      // 기기 알림 권한은 켤 때 물어봐요. 거절해도 앱 안 알림 센터는 동작해요.
      await context.read<NotificationCenter>().requestPermission();
    }
    await state.updateSettings(state.settings.copyWith(notificationsEnabled: on));
  }

  Future<void> _export(BuildContext context) async {
    final json = context.read<AppState>().exportData();
    await Clipboard.setData(ClipboardData(text: json));
    if (!context.mounted) return;
    PetorialToast.show(context, '내 데이터를 클립보드에 복사했어요 (사진 제외)',
        type: ToastType.success);
  }

  Future<void> _reset(BuildContext context) async {
    final ok = await PetorialDialog.confirm(
      context,
      title: '모든 데이터를 지울까요?',
      message: '프로필, 반려견, 알림, 체험·가이드 기록이 모두 지워지고 처음 화면으로 돌아가요.',
      confirmLabel: '모두 지우기',
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    final center = context.read<NotificationCenter>();
    await center.clearAll();
    if (!context.mounted) return;
    final tutorial = context.read<TutorialProgress>();
    await context.read<AppState>().resetAll();
    tutorial.reload();
    center.reloadFromStore();
    if (context.mounted) context.go('/onboarding');
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final s = state.settings;

    return Scaffold(
      appBar: AppBar(title: const Text('설정')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          const _Group('알림'),
          SwitchListTile.adaptive(
            key: const ValueKey('settings-notifications'),
            title: const Text('알림 받기'),
            subtitle: const Text('꺼도 앱 안 알림 센터에는 기록이 남아요'),
            value: s.notificationsEnabled,
            onChanged: (v) => _toggleNotifications(context, v),
          ),
          for (final c in NotificationCategory.values)
            SwitchListTile.adaptive(
              title: Text('${c.label} 알림'),
              secondary: Icon(c.icon, color: c.color),
              value: s.isCategoryOn(c),
              onChanged: s.notificationsEnabled
                  ? (v) {
                      final off = {...s.disabledCategories};
                      v ? off.remove(c) : off.add(c);
                      state.updateSettings(s.copyWith(disabledCategories: off));
                    }
                  : null,
            ),
          SwitchListTile.adaptive(
            title: const Text('새벽·밤 알림 허용'),
            subtitle: Text(s.allowNightAlerts
                ? '현실 체험을 위해 밤에도 알림이 와요'
                : '${Fmt.hour(s.quietStartHour)} ~ ${Fmt.hour(s.quietEndHour)}에는 기기 알림을 보내지 않아요'),
            value: s.allowNightAlerts,
            onChanged: s.notificationsEnabled
                ? (v) => state.updateSettings(s.copyWith(allowNightAlerts: v))
                : null,
          ),
          const _Group('내 정보'),
          MenuTile(
            icon: Icons.person_outline_rounded,
            title: '프로필 수정',
            subtitle: state.profile?.nickname,
            onTap: () => context.push('/profile/edit'),
          ),
          MenuTile(
            icon: Icons.pets_rounded,
            title: '반려견 관리',
            subtitle: '${state.dogs.length}마리',
            onTap: () => context.push('/dogs'),
          ),
          MenuTile(
            icon: Icons.swap_horiz_rounded,
            title: '모드 변경',
            subtitle: state.mode?.label,
            onTap: () => context.push('/mode/change'),
          ),
          const _Group('데이터 관리'),
          MenuTile(
            icon: Icons.file_upload_outlined,
            title: '내 데이터 내보내기',
            subtitle: 'JSON으로 클립보드에 복사',
            onTap: () => _export(context),
          ),
          MenuTile(
            icon: Icons.delete_forever_outlined,
            title: '데이터 초기화',
            destructive: true,
            onTap: () => _reset(context),
          ),
          const _Group('앱 정보'),
          const MenuTile(
            icon: Icons.info_outline_rounded,
            title: '버전',
            trailing: Text('0.1.0'),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Text(
              '앱의 건강·행동 정보는 참고용이에요. 진단이 아니니 이상이 있으면 동물병원에 가 주세요.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
        child: Text(text,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary)),
      );
}
