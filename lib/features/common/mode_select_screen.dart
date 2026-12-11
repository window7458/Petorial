import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/models/app_mode.dart';
import '../../core/state/app_state.dart';
import '../../core/widgets/widgets.dart';

/// 모드 선택 (입양 전 / 입양 후). 처음 진입과 설정의 "모드 변경"에서 같이 써요.
class ModeSelectScreen extends StatelessWidget {
  const ModeSelectScreen({super.key, this.changing = false});

  /// 설정·마이에서 들어온 "모드 변경"이면 true (뒤로 가기 버튼이 생겨요)
  final bool changing;

  Future<void> _choose(BuildContext context, AppMode mode) async {
    final state = context.read<AppState>();
    await state.setMode(mode);
    if (!context.mounted) return;
    // 프로필이 없으면 redirect가 프로필 설정으로 먼저 보내요.
    context.go(mode.homePath);
  }

  @override
  Widget build(BuildContext context) {
    final current = context.watch<AppState>().mode;
    final canPop = changing;
    return Scaffold(
      appBar: canPop ? AppBar(title: const Text('모드 변경')) : null,
      body: SafeArea(
        child: ListView(
          padding: AppSpacing.page.copyWith(top: canPop ? 8 : 48, bottom: 24),
          children: [
            Text('어떤 상황인가요?',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 6),
            const Text('상황에 맞는 화면으로 안내해 드려요. 나중에 설정에서 바꿀 수 있어요.',
                style: TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 28),
            for (final m in AppMode.values) ...[
              _ModeCard(
                mode: m,
                selected: m == current,
                onTap: () => _choose(context, m),
              ),
              const SizedBox(height: 14),
            ],
          ],
        ),
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard(
      {required this.mode, required this.selected, required this.onTap});

  final AppMode mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PetorialCard(
      key: ValueKey('mode-${mode.name}'),
      onTap: onTap,
      color: selected ? mode.accent : AppColors.surface,
      selected: selected,
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: selected ? AppColors.surface : mode.accent,
              borderRadius: BorderRadius.circular(AppRadius.medium),
            ),
            child: Icon(mode.icon, size: 34, color: AppColors.primary),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(mode.title,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(color: AppColors.primary)),
                const SizedBox(height: 4),
                Text(mode.description),
              ],
            ),
          ),
          Icon(
            selected ? Icons.check_circle_rounded : Icons.chevron_right_rounded,
            color: selected ? AppColors.primary : AppColors.textSecondary,
          ),
        ],
      ),
    );
  }
}
