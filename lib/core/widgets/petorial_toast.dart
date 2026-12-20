import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';

enum ToastType { info, success, error }

/// 화면 아래에 잠깐 뜨는 안내
class PetorialToast {
  PetorialToast._();

  static void show(BuildContext context, String message,
      {ToastType type = ToastType.info}) {
    final icon = switch (type) {
      ToastType.info => Icons.info_outline_rounded,
      ToastType.success => Icons.check_circle_outline_rounded,
      ToastType.error => Icons.error_outline_rounded,
    };
    final color = switch (type) {
      ToastType.info => AppColors.primaryLight,
      ToastType.success => AppColors.mint,
      ToastType.error => AppColors.error,
    };
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        backgroundColor: AppColors.textPrimary,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.button),
        content: Row(children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(message, style: const TextStyle(color: Colors.white))),
        ]),
      ));
  }
}
