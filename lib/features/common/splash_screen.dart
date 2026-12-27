import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_colors.dart';
import '../../core/state/app_state.dart';
import '../../core/widgets/widgets.dart';

/// 스플래시. 잠깐 로고를 보여 주고 상태에 맞는 첫 화면으로 보내요.
class SplashScreen extends StatefulWidget {
  const SplashScreen(
      {super.key, this.delay = const Duration(milliseconds: 1200)});

  final Duration delay;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(widget.delay, () {
      if (!mounted) return;
      final s = context.read<AppState>();
      // 아직 설정이 덜 됐으면 라우터의 redirect가 알맞은 단계로 보내요.
      context.go(s.isSetupComplete
          ? s.mode!.homePath
          : (s.onboardingDone ? '/profile/setup' : '/onboarding'));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: const BoxDecoration(
                color: AppColors.primaryLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.pets_rounded,
                  size: 64, color: AppColors.primary),
            ),
            const SizedBox(height: 24),
            const PetorialLogo(size: 36),
            const SizedBox(height: 8),
            const Text('반려견과 함께하는 행복한 시작',
                style: TextStyle(color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}
