import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../controller/sim_controller.dart';

/// 행동 결과(+수치, -비용, 하트)가 떠올랐다 사라지는 레이어.
class FeedbackLayer extends StatefulWidget {
  const FeedbackLayer({super.key, required this.stream});
  final Stream<SimFeedback> stream;

  @override
  State<FeedbackLayer> createState() => _FeedbackLayerState();
}

class _Item {
  _Item(this.fb, this.id, this.dx);
  final SimFeedback fb;
  final int id;
  final double dx;
}

class _FeedbackLayerState extends State<FeedbackLayer> {
  final _items = <_Item>[];
  final _rng = Random();
  StreamSubscription<SimFeedback>? _sub;
  var _id = 0;

  @override
  void initState() {
    super.initState();
    _sub = widget.stream.listen((fb) {
      final item = _Item(fb, _id++, (_rng.nextDouble() - 0.5) * 0.06);
      setState(() => _items.add(item));
      Future.delayed(Duration(milliseconds: fb.big ? 2600 : 1600), () {
        if (mounted) setState(() => _items.remove(item));
      });
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, c) => Stack(
          children: [
            for (final it in _items)
              Positioned(
                key: ValueKey(it.id),
                left: 0,
                right: 0,
                top: c.maxHeight * (it.fb.y ?? 0.3),
                child: Align(
                  alignment: Alignment(
                    (((it.fb.x ?? 0.5) + it.dx) * 2 - 1).clamp(-1.0, 1.0),
                    0,
                  ),
                  child: _FloatUp(item: it),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FloatUp extends StatelessWidget {
  const _FloatUp({required this.item});
  final _Item item;

  @override
  Widget build(BuildContext context) {
    final fb = item.fb;
    final heart = fb.text == '❤';
    final ms = fb.big ? 2600 : 1600;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: ms),
      builder: (context, t, child) {
        final fadeIn = (t / 0.12).clamp(0.0, 1.0);
        final fadeOut = t > 0.75 ? 1 - (t - 0.75) / 0.25 : 1.0;
        return Transform.translate(
          offset: Offset(0, -(heart ? 70 : 34) * Curves.easeOut.transform(t)),
          child: Transform.scale(
            scale: heart
                ? 0.6 + 0.6 * Curves.elasticOut.transform(min(1, t * 2))
                : 1,
            child: Opacity(
              opacity: (fadeIn * fadeOut).clamp(0.0, 1.0),
              child: child,
            ),
          ),
        );
      },
      child: heart
          ? const Icon(
              Icons.favorite,
              color: Color(0xFFFF6F91),
              size: 44,
              shadows: [Shadow(blurRadius: 8, color: Colors.black38)],
            )
          : Container(
              constraints: const BoxConstraints(maxWidth: 320),
              padding: EdgeInsets.symmetric(
                horizontal: fb.big ? 16 : 12,
                vertical: fb.big ? 10 : 6,
              ),
              decoration: BoxDecoration(
                color: PetColors.hud,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: PetColors.hudLine),
              ),
              child: Text(
                fb.text,
                textAlign: TextAlign.center,
                style: fb.big
                    ? AppTheme.display(16, color: fb.color)
                    : TextStyle(
                        color: fb.color,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
              ),
            ),
    );
  }
}
