import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/state/app_state.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xffffffff),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, b) {
              final h = (b.maxHeight - 274).clamp(280.0, 610.0);
              return Center(
                child: SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 540),
                    child: Column(
                      children: [
                        SizedBox(
                          height: h,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.asset(
                                'assets/welcome/intro.webp',
                                fit: BoxFit.cover,
                                alignment: Alignment.bottomCenter,
                              ),
                              const DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Color(0x993b2413),
                                      Colors.transparent,
                                      Colors.transparent,
                                      Color(0xffffffff),
                                    ],
                                    stops: [0, .29, .85, 1],
                                  ),
                                ),
                              ),
                              const Positioned(
                                top: 18,
                                left: 24,
                                right: 20,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '펫토리얼',
                                      style: TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                        letterSpacing: -1,
                                      ),
                                    ),
                                    Text(
                                      '가상으로 경험하고, 현실로 이어지는 반려생활',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(24, 14, 24, 18),
                          child: Column(
                            children: [
                              const Text(
                                '처음 반려견과\n함께하시나요?',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 24,
                                  height: 1.32,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -1.4,
                                ),
                              ),
                              const SizedBox(height: 14),
                              const Text(
                                '입양 전에는 미리 키워 보고,\n입양 후에는 단계별로 함께 배워요.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 14.5,
                                  color: Color(0xff74685d),
                                  height: 1.6,
                                ),
                              ),
                              const SizedBox(height: 26),
                              FilledButton(
                                style: FilledButton.styleFrom(
                                    minimumSize: const Size.fromHeight(56),
                                    backgroundColor: const Color(0xffff572b),
                                    foregroundColor: Colors.white),
                                onPressed: () async {
                                  await context
                                      .read<AppState>()
                                      .completeOnboarding();
                                  if (context.mounted) context.go('/mode');
                                },
                                child: const Text('시작하기'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
}
