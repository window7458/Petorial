import '../tutorial/tutorial_progress.dart';
import '../tutorial/curriculum.dart';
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
    final progress = context.watch<TutorialProgress>();

    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: const Text('마이',
            style: TextStyle(
                fontFamily: 'Pretendard',
                fontSize: 28,
                fontWeight: FontWeight.w800)),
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
                child:
                    const Icon(Icons.person_rounded, color: AppColors.primary),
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
              onTap: () => context
                  .push(mode == AppMode.preAdoption ? '/match' : '/dogs/new'),
              child: Row(children: [
                const DogAvatar(size: 52),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(mode == AppMode.preAdoption
                      ? '나와 맞는 강아지를 찾아보세요'
                      : '반려견을 등록해 주세요'),
                ),
                const Icon(Icons.add_rounded),
              ]),
            )
          else
            _DogSummary(dog: dog),
          if (mode == AppMode.postAdoption && dog != null)
            ListTile(
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                leading: SizedBox.square(
                    dimension: 48,
                    child: Center(
                        child: Stack(alignment: Alignment.center, children: [
                      SizedBox.square(
                          dimension: 46,
                          child: CircularProgressIndicator(
                              value: progress.done.length / 49,
                              backgroundColor: AppColors.border,
                              strokeWidth: 5,
                              strokeCap: StrokeCap.round)),
                      Text('${progress.done.length}/49',
                          style: const TextStyle(
                              fontSize: 11, fontWeight: FontWeight.w700))
                    ]))),
                title: const Text('양육 로드맵'),
                subtitle: Text(chapters[progress.next ~/ 7]),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.go('/post/roadmap')),
          const SizedBox(height: 20),
          PetorialCard(
            padding: EdgeInsets.zero,
            child: Column(children: [
              MenuTile(
                icon: Icons.chat_bubble_outline_rounded,
                title: '돌봄 상담',
                subtitle: '증상·행동·음식을 물어보세요',
                onTap: () => context.push('/chat'),
              ),
              MenuTile(
                icon: Icons.local_hospital_outlined,
                title: '동물병원 찾기',
                onTap: () => context.push('/hospital'),
              ),
              if (mode == AppMode.postAdoption)
                MenuTile(
                  icon: Icons.receipt_long_outlined,
                  title: '양육비 기록',
                  subtitle: '한 끼 값과 달마다 쓴 돈',
                  onTap: () => context.push('/cost'),
                ),
            ]),
          ),
          const SizedBox(height: 12),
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
          if (mode == AppMode.preAdoption && state.realDogs.isEmpty) ...[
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
