import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// 빈 상태 / 오류 상태 안내. 오류일 때는 [PetorialEmptyState.error]를 써요.
class PetorialEmptyState extends StatelessWidget {
  const PetorialEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  });

  /// 불러오기 실패 같은 오류 상태. [onRetry]를 주면 "다시 시도" 버튼이 생겨요.
  factory PetorialEmptyState.error({
    Key? key,
    String title = '문제가 생겼어요',
    String? message = '잠시 후 다시 시도해 주세요',
    VoidCallback? onRetry,
  }) =>
      PetorialEmptyState(
        key: key,
        icon: Icons.error_outline_rounded,
        title: title,
        message: message,
        action: onRetry == null
            ? null
            : TextButton(onPressed: onRetry, child: const Text('다시 시도')),
      );

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: AppColors.textSecondary),
            const SizedBox(height: 12),
            Text(title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium),
            if (message != null) ...[
              const SizedBox(height: 4),
              Text(message!, textAlign: TextAlign.center),
            ],
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}
