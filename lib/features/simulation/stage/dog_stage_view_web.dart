import 'dart:async';
import 'dart:js_interop';

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

import 'dog_stage_controller.dart';

/// Flutter 웹에서 Flutter 에셋은 `assets/<에셋 경로>` 로 서빙됨.
const _stageUrl = 'assets/assets/simulation/stage/stage.html';

class DogStageView extends StatefulWidget {
  const DogStageView({super.key, required this.controller});
  final DogStageController controller;

  @override
  State<DogStageView> createState() => _DogStageViewState();
}

class _DogStageViewState extends State<DogStageView> {
  StreamSubscription<web.MessageEvent>? _sub;
  web.HTMLIFrameElement? _frame;

  @override
  void initState() {
    super.initState();
    _sub = web.window.onMessage.listen((e) {
      final frame = _frame;
      if (frame == null || e.source != frame.contentWindow) return;
      final data = e.data.dartify();
      if (data is Map && data['petory'] is String) {
        widget.controller.handleMessage(data['petory'] as String);
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    widget.controller.detach();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 터치는 앱이 받아서 넘겨 줘요. iframe 이 직접 받으면 메뉴 창 바깥을 눌러도 닫히지 않고
    // 버튼이 안 눌리거나 밀어서 넘기기가 끊겨요.
    void send(String type, PointerEvent e) {
      if (!widget.controller.isReady) return;
      final p = e.localPosition;
      widget.controller.call('pointer', [type, p.dx, p.dy]);
    }

    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (e) => send('down', e),
      onPointerMove: (e) => send('move', e),
      onPointerHover: (e) => send('move', e),
      onPointerUp: (e) => send('up', e),
      onPointerCancel: (e) => send('cancel', e),
      child: HtmlElementView.fromTagName(
      tagName: 'iframe',
      onElementCreated: (Object el) {
        final f = el as web.HTMLIFrameElement;
        f.src = _stageUrl;
        f.style
          ..border = '0'
          ..width = '100%'
          ..height = '100%'
          ..pointerEvents = 'none'
          ..display = 'block';
        f.allow = 'autoplay; fullscreen';
        _frame = f;
        widget.controller.attach((method, args) {
          f.contentWindow?.postMessage(
            {
              'petoryCall': [method, ...args],
            }.jsify(),
            '*'.toJS,
          );
        });
      },
      ),
    );
  }
}
