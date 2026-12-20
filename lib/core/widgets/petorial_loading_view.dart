import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// 불러오는 중 화면
class PetorialLoadingView extends StatelessWidget {
  const PetorialLoadingView({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: AppColors.primary),
            if (message != null) ...[
              const SizedBox(height: 12),
              Text(message!),
            ],
          ],
        ),
      );
}

/// Future를 받아 로딩 / 오류 / 결과를 알아서 보여 줘요.
///
/// ```dart
/// PetorialAsyncView<List<Shelter>>(
///   future: repo.fetchShelters(),
///   builder: (ctx, items) => ListView(...),
/// )
/// ```
class PetorialAsyncView<T> extends StatelessWidget {
  const PetorialAsyncView({
    super.key,
    required this.future,
    required this.builder,
    this.onRetry,
    this.loadingMessage,
  });

  final Future<T> future;
  final Widget Function(BuildContext, T) builder;
  final VoidCallback? onRetry;
  final String? loadingMessage;

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
        future: future,
        builder: (ctx, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return PetorialLoadingView(message: loadingMessage);
          }
          if (snap.hasError) {
            return _ErrorView(onRetry: onRetry);
          }
          return builder(ctx, snap.data as T);
        },
      );
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({this.onRetry});
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded,
                size: 48, color: AppColors.textSecondary),
            const SizedBox(height: 12),
            const Text('불러오지 못했어요'),
            if (onRetry != null)
              TextButton(onPressed: onRetry, child: const Text('다시 시도')),
          ],
        ),
      );
}
