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
    return HtmlElementView.fromTagName(
      tagName: 'iframe',
      onElementCreated: (Object el) {
        final f = el as web.HTMLIFrameElement;
        f.src = _stageUrl;
        f.style
          ..border = '0'
          ..width = '100%'
          ..height = '100%'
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
    );
  }
}
