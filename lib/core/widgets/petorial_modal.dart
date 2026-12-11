import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';

/// 아래에서 올라오는 모달 시트. 돌발 이벤트 선택지, 사진 고르기 등에 써요.
///
/// ```dart
/// final choice = await PetorialModal.show<String>(
///   context,
///   title: '강아지가 신발을 물어뜯어요!',
///   child: Column(children: [...]),
/// );
/// ```
class PetorialModal {
  PetorialModal._();

  static Future<T?> show<T>(
    BuildContext context, {
    String? title,
    required Widget child,
    bool dismissible = true,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      isDismissible: dismissible,
      enableDrag: dismissible,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.sheet),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(AppSpacing.pageHorizontal, 0,
              AppSpacing.pageHorizontal, AppSpacing.xl + MediaQuery.viewInsetsOf(ctx).bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (title != null) ...[
                Text(title, style: Theme.of(ctx).textTheme.titleLarge),
                const SizedBox(height: AppSpacing.lg),
              ],
              child,
            ],
          ),
        ),
      ),
    );
  }

  /// 선택지 목록 모달. 고른 값을 돌려줘요 (닫으면 null).
  static Future<T?> choose<T>(
    BuildContext context, {
    String? title,
    required List<({T value, String label, IconData? icon})> options,
  }) {
    return show<T>(
      context,
      title: title,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final o in options)
            Builder(
              builder: (ctx) => ListTile(
                leading: o.icon == null ? null : Icon(o.icon),
                title: Text(o.label),
                onTap: () => Navigator.pop(ctx, o.value),
              ),
            ),
        ],
      ),
    );
  }
}
