import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/models/app_mode.dart';
import '../../core/state/app_state.dart';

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
    context
        .go(mode == AppMode.postAdoption ? state.adoptionEntry : mode.homePath);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xffffffff),
        appBar: changing ? AppBar(title: const Text('모드 변경')) : null,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 490),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
                  child: Column(
                    children: [
                      const Text(
                        '어떤 상황인가요?',
                        style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1,
                        ),
                      ),
                      const SizedBox(height: 7),
                      const Text(
                        '시작할 곳을 골라요. 홈에서 언제든 오갈 수 있어요',
                        style:
                            TextStyle(color: Color(0xff786e65), fontSize: 14),
                      ),
                      const SizedBox(height: 21),
                      choice(
                        context,
                        true,
                        () => _choose(context, AppMode.preAdoption),
                      ),
                      const SizedBox(height: 16),
                      choice(context, false,
                          () => _choose(context, AppMode.postAdoption)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
  Widget choice(BuildContext context, bool before, VoidCallback open) {
    final h = (MediaQuery.sizeOf(context).height * .237).clamp(135.0, 242.0);
    return Container(
      key: ValueKey(before ? "mode-preAdoption" : "mode-postAdoption"),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(29),
        boxShadow: const [
          BoxShadow(
            color: Color(0x13956228),
            blurRadius: 21,
            offset: Offset(0, 7),
          ),
        ],
      ),
      child: Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(29),
          side: BorderSide(
            color: before ? const Color(0xffdf995e) : Colors.white,
            width: 2,
          ),
        ),
        child: InkWell(
          onTap: open,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Ink.image(
                image: AssetImage(
                  before
                      ? 'assets/welcome/before.webp'
                      : 'assets/welcome/after.webp',
                ),
                height: h,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 13, 15, 17),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0xffffeee9),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        child: Text(
                          before ? '입양 전' : '입양 후',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: Color(0xffff572b),
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            before ? '아직 입양 전이에요' : '입양했어요',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -.7,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.arrow_forward_rounded,
                          color: Color(0xffff572b),
                          size: 21,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      before
                          ? '가상 강아지를 키우며 반려생활을 미리 경험해요'
                          : '우리 강아지와 첫 일주일을 함께 준비해요',
                      style: const TextStyle(
                        fontSize: 14,
                        letterSpacing: -.4,
                        color: Color(0xff756b62),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
