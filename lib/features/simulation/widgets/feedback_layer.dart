import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../controller/sim_controller.dart';

/// 행동 결과를 알려 주는 레이어. 겹치지 않게 자리를 정해 둬요.
///
/// - 안내 말: 한 번에 하나만. 새 말이 오면 앞의 말과 바뀌어요.
/// - 수치 변화(+포만감, -₩ 등): 안내 말 아래 한 줄로 모아서 보여 줘요.
/// - 누른 자리에서 뜨는 것(하트, 뼈다귀 +1): 그 자리에서 떠올라요.
class FeedbackLayer extends StatefulWidget {
  const FeedbackLayer({super.key, required this.stream});
  final Stream<SimFeedback> stream;

  @override
  State<FeedbackLayer> createState() => _FeedbackLayerState();
}

class _Item {
  _Item(this.fb, this.id);
  final SimFeedback fb;
  final int id;
}

class _FeedbackLayerState extends State<FeedbackLayer> {
  final _floats = <_Item>[];
  final _small = <String>[];
  SimFeedback? _big;
  double _y = .28;
  Timer? _bigTimer, _smallTimer;
  StreamSubscription<SimFeedback>? _sub;
  var _id = 0;

  @override
  void initState() {
    super.initState();
    _sub = widget.stream.listen(_add);
  }

  void _add(SimFeedback fb) {
    if (fb.x != null) {
      final item = _Item(fb, _id++);
      setState(() {
        if (_floats.length > 2) _floats.removeAt(0);
        _floats.add(item);
      });
      Future.delayed(const Duration(milliseconds: 1400), () {
        if (mounted) setState(() => _floats.remove(item));
      });
      return;
    }
    if (fb.big) {
      setState(() {
        _big = fb;
        _id++;
        _y = (fb.y ?? .28).clamp(.2, .42).toDouble();
      });
      _bigTimer?.cancel();
      // 글이 길수록 조금 더 오래
      _bigTimer = Timer(
          Duration(milliseconds: min(4200, 1700 + fb.text.length * 55)), () {
        if (mounted) setState(() => _big = null);
      });
      return;
    }
    setState(() {
      _small.remove(fb.text); // 같은 말은 한 번만
      _small.add(fb.text);
      if (_small.length > 3) _small.removeAt(0);
    });
    _smallTimer?.cancel();
    _smallTimer = Timer(const Duration(milliseconds: 2200), () {
      if (mounted) setState(_small.clear);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _bigTimer?.cancel();
    _smallTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final big = _big;
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, c) => Stack(
          children: [
            Positioned(
              left: 20,
              right: 20,
              top: c.maxHeight * _y,
              child: Column(children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: big == null
                      ? const SizedBox.shrink()
                      : _Pill(big.text, key: ValueKey(_id), big: true),
                ),
                const SizedBox(height: 6),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: _small.isEmpty
                      ? const SizedBox.shrink()
                      : _Pill(_small.join('   '), key: const ValueKey('small')),
                ),
              ]),
            ),
            for (final it in _floats)
              Positioned(
                key: ValueKey(it.id),
                left: 0,
                right: 0,
                top: c.maxHeight * (it.fb.y ?? 0.3),
                child: Align(
                  alignment: Alignment(
                      ((it.fb.x ?? .5) * 2 - 1).clamp(-1.0, 1.0).toDouble(), 0),
                  child: _FloatUp(text: it.fb.text),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.text, {super.key, this.big = false});
  final String text;
  final bool big;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(maxWidth: 320),
        padding: EdgeInsets.symmetric(
            horizontal: big ? 16 : 12, vertical: big ? 9 : 5),
        decoration: BoxDecoration(
          color: big ? PetColors.toast : const Color(0xA6202022),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: big ? 13.5 : 12,
            height: 1.35,
          ),
        ),
      );
}

class _FloatUp extends StatelessWidget {
  const _FloatUp({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1400),
      builder: (context, t, child) {
        final fadeIn = (t / 0.12).clamp(0.0, 1.0);
        final fadeOut = t > 0.7 ? 1 - (t - 0.7) / 0.3 : 1.0;
        return Transform.translate(
          offset: Offset(0, -50 * Curves.easeOut.transform(t)),
          child: Opacity(
              opacity: (fadeIn * fadeOut).clamp(0.0, 1.0), child: child),
        );
      },
      child: text == '❤'
          ? const Icon(Icons.favorite, color: PetColors.orange, size: 32)
          : _Pill(text),
    );
  }
}
