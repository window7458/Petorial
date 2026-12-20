import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';

/// 확인·안내 대화상자
class PetorialDialog {
  PetorialDialog._();

  /// 예/아니오 확인. 확인을 누르면 true.
  static Future<bool> confirm(
    BuildContext context, {
    required String title,
    String? message,
    String confirmLabel = '확인',
    String cancelLabel = '취소',
    bool destructive = false,
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: AppRadius.card),
        title: Text(title, style: Theme.of(ctx).textTheme.titleMedium),
        content: message == null ? null : Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(cancelLabel,
                style: const TextStyle(color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(confirmLabel,
                style: TextStyle(
                    color: destructive ? AppColors.error : AppColors.primary)),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  /// 확인 버튼 하나짜리 안내
  static Future<void> alert(BuildContext context,
      {required String title, String? message, String okLabel = '확인'}) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: AppRadius.card),
        title: Text(title, style: Theme.of(ctx).textTheme.titleMedium),
        content: message == null ? null : Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(okLabel)),
        ],
      ),
    );
  }
}
