import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/models/app_mode.dart';
import '../../core/models/dog.dart';
import '../../core/state/app_state.dart';
import '../../core/widgets/widgets.dart';

/// 반려견 관리: 목록, 대표 반려견 고르기, 추가·수정
class DogListScreen extends StatelessWidget {
  const DogListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final pre = state.mode == AppMode.preAdoption;
    final active = state.activeDog;

    Widget section(String title, List<Dog> dogs) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(title),
            for (final d in dogs) ...[
              _DogTile(
                dog: d,
                active: d.id == active?.id,
                onSelect: () async {
                  final target =
                      d.isVirtual ? AppMode.preAdoption : AppMode.postAdoption;
                  if (target != state.mode) await state.setMode(target);
                  await state.selectDog(d.id);
                  if (context.mounted) context.go(target.homePath);
                },
                onEdit: () => context.push('/dogs/${d.id}/edit'),
              ),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 12),
          ],
        );

    return Scaffold(
      appBar: AppBar(title: const Text('반려견 관리')),
      body: state.dogs.isEmpty
          ? PetorialEmptyState(
              icon: Icons.pets_rounded,
              title: pre ? '아직 가상 강아지가 없어요' : '등록된 반려견이 없어요',
              message: pre ? '함께 살아 볼 강아지를 찾아보세요' : '우리 아이 정보를 등록해 주세요',
            )
          : ListView(
              padding: AppSpacing.page.copyWith(top: 8, bottom: 24),
              children: [
                if (state.realDogs.isNotEmpty) section('우리 아이', state.realDogs),
                if (state.virtualDogs.isNotEmpty)
                  section('가상 강아지 (체험)', state.virtualDogs),
              ],
            ),
      // 입양 전에는 한 마리와 끝까지 살아 봐요 (다른 아이를 만나려면 먼저 지워야 해요)
      bottomNavigationBar: pre && state.virtualDogs.isNotEmpty
          ? null
          : BottomActionBar(
              child: PetorialPrimaryButton(
                icon: pre ? Icons.search_rounded : Icons.add_rounded,
                label: pre ? '나와 맞는 강아지 찾기' : '반려견 등록',
                onPressed: () => context.push(pre ? '/match' : '/dogs/new'),
              ),
            ),
    );
  }
}

class _DogTile extends StatelessWidget {
  const _DogTile({
    required this.dog,
    required this.active,
    required this.onSelect,
    required this.onEdit,
  });

  final Dog dog;
  final bool active;
  final VoidCallback onSelect;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme.primary;
    return PetorialCard(
      onTap: onSelect,
      selected: active,
      child: Row(
        children: [
          DogAvatar(dog: dog, size: 52),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Flexible(
                    child: Text(dog.name,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium),
                  ),
                  if (active) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: c.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text('대표',
                          style: TextStyle(
                              fontSize: 11,
                              color: c,
                              fontWeight: FontWeight.w700)),
                    ),
                  ],
                ]),
                const SizedBox(height: 2),
                Text('${dog.breed} · ${dog.sex.label} · ${dog.ageLabel}',
                    style: const TextStyle(color: AppColors.textSecondary)),
              ],
            ),
          ),
          IconButton(
            tooltip: '수정',
            onPressed: onEdit,
            icon:
                const Icon(Icons.edit_outlined, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
