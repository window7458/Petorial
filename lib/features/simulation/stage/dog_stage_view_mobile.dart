import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'dog_stage_controller.dart';

/// 모바일(Android/iOS): WebView 로 stage.html 을 띄움.
///
/// three.js 는 ES 모듈이라 file:// 에서는 막히므로,
/// 앱 안에 127.0.0.1 로컬 서버를 띄워 에셋을 http 로 제공함.
/// (Android: usesCleartextTraffic, iOS: NSAllowsLocalNetworking 설정 필요)
class DogStageView extends StatefulWidget {
  const DogStageView({super.key, required this.controller});
  final DogStageController controller;

  @override
  State<DogStageView> createState() => _DogStageViewState();
}

class _DogStageViewState extends State<DogStageView> {
  WebViewController? _web;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    // 테스트처럼 웹뷰가 없는 환경에서는 배경만 보여요
    if (WebViewPlatform.instance == null) return;
    final url = await _StageServer.start();
    final c = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFFCBB89A))
      ..addJavaScriptChannel(
        'PetoryBridge',
        onMessageReceived: (m) => widget.controller.handleMessage(m.message),
      );
    await c.loadRequest(url);
    widget.controller.attach((method, args) {
      final js =
          'window.petory && window.petory.$method(${args.map(jsonEncode).join(',')});';
      c.runJavaScript(js);
    });
    if (mounted) setState(() => _web = c);
  }

  @override
  void dispose() {
    widget.controller.detach();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _web;
    if (c == null) return const ColoredBox(color: Color(0xFF3B2F25));
    return WebViewWidget(controller: c);
  }
}

class _StageServer {
  static HttpServer? _server;

  static Future<Uri> start() async {
    _server ??= await _bind();
    return Uri.parse('http://127.0.0.1:${_server!.port}/stage.html');
  }

  static Future<HttpServer> _bind() async {
    final s = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    s.listen((req) async {
      final name = req.uri.pathSegments.isEmpty
          ? 'stage.html'
          : req.uri.pathSegments.last;
      try {
        final data = await rootBundle.load('assets/simulation/stage/$name');
        req.response.headers.contentType = _type(name);
        req.response.add(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        );
      } catch (_) {
        req.response.statusCode = HttpStatus.notFound;
      }
      await req.response.close();
    });
    return s;
  }

  static ContentType _type(String name) {
    if (name.endsWith('.html')) return ContentType.html;
    if (name.endsWith('.js')) {
      return ContentType('text', 'javascript', charset: 'utf-8');
    }
    if (name.endsWith('.mp3')) return ContentType('audio', 'mpeg');
    if (name.endsWith('.jpg')) return ContentType('image', 'jpeg');
    if (name.endsWith('.png')) return ContentType('image', 'png');
    if (name.endsWith('.glb')) return ContentType('model', 'gltf-binary');
    return ContentType.binary;
  }
}
