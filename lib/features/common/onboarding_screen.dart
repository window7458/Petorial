import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_colors.dart';
import '../../core/state/app_state.dart';
import '../../core/widgets/widgets.dart';

class _Page {
  const _Page(this.icon, this.color, this.bg, this.title, this.body);
  final IconData icon;
  final Color color;
  final Color bg;
  final String title;
  final String body;
}

const _pages = [
  _Page(Icons.pets_rounded, AppColors.primary, AppColors.primaryLight,
      '반려견과의 행복한 시작,\nPetorial', '입양 준비부터 입양 후 생활까지\n한 앱에서 차근차근 함께해요.'),
  _Page(Icons.sports_esports_rounded, AppColors.primary, AppColors.peach,
      '입양 전에\n미리 키워 봐요',
      '가상 강아지와 밥, 산책, 배변, 새벽 낑낑까지\n실제 시간으로 겪어 보고 비용도 확인해요.'),
  _Page(Icons.menu_book_rounded, AppColors.primary, AppColors.mint,
      '입양 후에는\n든든한 가이드로',
      '오늘의 미션, 건강 일정, 성장 기록까지\n우리 아이에게 맞춰 알려 드려요.'),
];

/// 온보딩 (앱 소개 · 기능 안내)
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _index = 0;

  bool get _last => _index == _pages.length - 1;

  Future<void> _finish() async {
    await context.read<AppState>().completeOnboarding();
    if (mounted) context.go('/mode');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _finish,
                child: const Text('건너뛰기',
                    style: TextStyle(color: AppColors.textSecondary)),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (_, i) => _OnboardingPage(page: _pages[i]),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _pages.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: i == _index ? 22 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _index
                          ? _pages[_index].color
                          : AppColors.border,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
              ],
            ),
            BottomActionBar(
              child: PetorialPrimaryButton(
                label: _last ? '시작하기' : '다음',
                onPressed: _last
                    ? _finish
                    : () => _controller.nextPage(
                          duration: const Duration(milliseconds: 280),
                          curve: Curves.easeOut,
                        ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({required this.page});
  final _Page page;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(color: page.bg, shape: BoxShape.circle),
            child: Icon(page.icon, size: 96, color: page.color),
          ),
          const SizedBox(height: 36),
          Text(page.title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 14),
          Text(page.body,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 15, height: 1.5, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}
