import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/models/app_mode.dart';
import '../../core/models/dog.dart';
import '../../core/state/app_state.dart';
import '../../core/state/notification_center.dart';
import '../../core/models/app_notification.dart';
import '../../core/widgets/widgets.dart';

/// 마이 탭 (두 모드 공통): 프로필, 대표 반려견, 메뉴, 실전 전환
class MyScreen extends StatelessWidget {
  const MyScreen({super.key});

  /// 입양 전 → 입양 후 "실전으로 넘어가기"
  Future<void> _graduate(BuildContext context) async {
    final state = context.read<AppState>();
    final virtual = state.virtualDogs.isEmpty
        ? null
        : (state.activeDog?.isVirtual == true
            ? state.activeDog
            : state.virtualDogs.first);

    final ok = await PetorialDialog.confirm(
      context,
      title: '실전으로 넘어갈까요?',
      message: virtual == null
          ? '입양 후 모드로 바뀌고, 우리 아이 정보를 등록하게 돼요.'
          : '${virtual.name}의 프로필을 실제 반려견 기록장으로 이어 써요.\n체험 기록은 그대로 남아요.',
      confirmLabel: '넘어가기',
    );
    if (!ok || !context.mounted) return;

    final center = context.read<NotificationCenter>();
    if (virtual != null) {
      final real = await state.graduateToRealDog(virtual);
      await center.notify(
        category: NotificationCategory.system,
        title: '${real.name}와 함께하는 실전이 시작됐어요',
        body: '입양일과 몸무게를 확인해 주세요',
        route: '/dogs/${real.id}/edit',
      );
      if (context.mounted) context.go(AppMode.postAdoption.homePath);
    } else {
      await state.setMode(AppMode.postAdoption);
      if (context.mounted) {
        context.go(AppMode.postAdoption.homePath);
        context.push('/dogs/new');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final mode = state.mode ?? AppMode.preAdoption;
    final dog = state.activeDog;
    final profile = state.profile;

    return Scaffold(
      appBar: AppBar(
        title: const Text('마이'),
        actions: [
          const NotificationBell(),
          IconButton(
            tooltip: '설정',
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: AppSpacing.page.copyWith(top: 8, bottom: 24),
        children: [
          PetorialCard(
            onTap: () => context.push('/profile/edit'),
            child: Row(children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: mode.accent,
                child: const Icon(Icons.person_rounded, color: AppColors.primary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(profile?.nickname ?? '보호자',
                        style: Theme.of(context).textTheme.titleMedium),
                    Text('${mode.label} 모드'
                        '${profile == null ? '' : ' · ${profile.housing.label} · 외출 ${profile.awayHours.label}'}'),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ]),
          ),
          const SizedBox(height: 20),
          SectionHeader(
            mode == AppMode.preAdoption ? '함께 체험 중인 강아지' : '우리 아이',
            actionLabel: '관리',
            onAction: () => context.push('/dogs'),
          ),
          if (dog == null)
            PetorialCard(
              onTap: () => context.push(mode == AppMode.preAdoption
                  ? '/dogs/new?virtual=1'
                  : '/dogs/new'),
              child: Row(children: [
                const DogAvatar(size: 52),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(mode == AppMode.preAdoption
                      ? '가상 강아지를 만들어 보세요'
                      : '반려견을 등록해 주세요'),
                ),
                const Icon(Icons.add_rounded),
              ]),
            )
          else
            _DogSummary(dog: dog),
          const SizedBox(height: 20),
          PetorialCard(
            padding: EdgeInsets.zero,
            child: Column(children: [
              MenuTile(
                icon: Icons.notifications_none_rounded,
                title: '알림 센터',
                onTap: () => context.push('/notifications'),
              ),
              MenuTile(
                icon: Icons.swap_horiz_rounded,
                title: '모드 변경',
                subtitle: '지금: ${mode.label}',
                onTap: () => context.push('/mode/change'),
              ),
              MenuTile(
                icon: Icons.settings_outlined,
                title: '설정',
                onTap: () => context.push('/settings'),
              ),
            ]),
          ),
          if (mode == AppMode.preAdoption) ...[
            const SizedBox(height: 20),
            PetorialPrimaryButton(
              key: const ValueKey('graduate'),
              icon: Icons.rocket_launch_rounded,
              label: '실전으로 넘어가기',
              onPressed: () => _graduate(context),
            ),
          ],
        ],
      ),
    );
  }
}

class _DogSummary extends StatelessWidget {
  const _DogSummary({required this.dog});
  final Dog dog;

  @override
  Widget build(BuildContext context) {
    return PetorialCard(
      onTap: () => context.push('/dogs/${dog.id}/edit'),
      child: Row(children: [
        DogAvatar(dog: dog, size: 60),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(dog.name, style: Theme.of(context).textTheme.titleMedium),
              Text('${dog.breed} · ${dog.sex.label} · ${dog.ageLabel}'),
              Text('${dog.lifeStage}'
                  '${dog.weightKg == null ? '' : ' · ${dog.weightKg}kg'}'),
            ],
          ),
        ),
        const Icon(Icons.chevron_right_rounded),
      ]),
    );
  }
}
