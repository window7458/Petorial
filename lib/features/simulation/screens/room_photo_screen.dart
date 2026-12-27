import 'dart:convert';

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import '../controller/sim_controller.dart';
import '../models/room_photo.dart';

/// 우리 집 사진으로 방 꾸미기: 사진을 고르고 맞은편 벽 네 모서리를 맞춰요.
class RoomPhotoScreen extends StatefulWidget {
  const RoomPhotoScreen({super.key, required this.c});
  final SimController c;

  static Future<void> open(BuildContext context, SimController c) =>
      Navigator.of(context, rootNavigator: true)
          .push(MaterialPageRoute<void>(builder: (_) => RoomPhotoScreen(c: c)));

  @override
  State<RoomPhotoScreen> createState() => _RoomPhotoScreenState();
}

class _RoomPhotoScreenState extends State<RoomPhotoScreen> {
  RoomPhoto? _room;
  Uint8List? _bytes;
  double _aspect = 1;
  int _grab = -1;

  @override
  void initState() {
    super.initState();
    final r = widget.c.room;
    if (r != null) _show(r);
  }

  Future<void> _show(RoomPhoto r) async {
    try {
      final bytes = base64Decode(r.src.substring(r.src.indexOf(',') + 1));
      final im = await decodeImageFromList(bytes);
      if (!mounted) return;
      setState(() {
        _room = r;
        _bytes = bytes;
        _aspect = im.width / im.height;
      });
      im.dispose();
    } catch (_) {
      _fail();
    }
  }

  void _fail() {
    if (mounted) {
      PetorialToast.show(context, '이 사진은 열 수 없어요. 다른 사진으로 골라 주세요',
          type: ToastType.error);
    }
  }

  Future<void> _pick(ImageSource source) async {
    try {
      final f = await ImagePicker().pickImage(
          source: source, maxWidth: 1280, maxHeight: 1280, imageQuality: 80);
      if (f == null) return;
      final b = await f.readAsBytes();
      final png = b.length > 3 && b[0] == 0x89 && b[1] == 0x50;
      await _show(RoomPhoto(
          src: 'data:image/${png ? 'png' : 'jpeg'};base64,${base64Encode(b)}'));
    } catch (_) {
      _fail();
    }
  }

  Future<void> _save() async {
    final kept = await widget.c.setRoom(_room);
    if (!mounted) return;
    PetorialToast.show(context, kept ? '우리 집에 왔어요!' : '저장 공간이 모자라서 앱을 끄면 사라져요',
        type: kept ? ToastType.success : ToastType.info);
    Navigator.of(context).pop();
  }

  Future<void> _off() async {
    await widget.c.setRoom(null);
    if (mounted) Navigator.of(context).pop();
  }

  Widget _editor() => Center(
        child: AspectRatio(
          aspectRatio: _aspect,
          child: LayoutBuilder(builder: (context, box) {
            final size = box.biggest;
            Offset at(Offset p) =>
                Offset(p.dx / size.width, p.dy / size.height);
            return GestureDetector(
              key: const ValueKey('room-editor'),
              onPanDown: (d) =>
                  _grab = _room!.nearest(at(d.localPosition), 1 / _aspect),
              onPanUpdate: (d) {
                if (_grab < 0) return;
                setState(
                    () => _room = _room!.moved(_grab, at(d.localPosition)));
              },
              onPanEnd: (_) => _grab = -1,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Stack(fit: StackFit.expand, children: [
                  Image.memory(_bytes!,
                      fit: BoxFit.fill, gaplessPlayback: true),
                  CustomPaint(painter: _GuidePainter(_room!)),
                ]),
              ),
            );
          }),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final ready = _bytes != null;
    return Scaffold(
      appBar: AppBar(
        title: const Text('우리 집 사진으로 꾸미기'),
        actions: [
          if (widget.c.room != null)
            TextButton(onPressed: _off, child: const Text('원래 방으로')),
        ],
      ),
      body: Padding(
        padding: AppSpacing.page.copyWith(top: 8, bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              ready
                  ? '맞은편 벽의 네 모서리에 흰 네모를 맞추고, 보라 점은 바닥 선들이 멀리서 만나는 곳에 놓아 주세요.'
                  : '방 한쪽 끝에 서서 바닥과 맞은편 벽이 같이 나오게 찍어 주세요.',
              style: t.bodyLarge,
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ready
                  ? _editor()
                  : const Center(
                      child: Icon(Icons.add_a_photo_outlined,
                          size: 72, color: AppColors.primary)),
            ),
            const SizedBox(height: 12),
            Text(
                '사진은 이 기기에만 저장되고 어디에도 보내지 않아요. 가구는 사진 속 그림이라 강아지가 뒤로 숨거나 올라갈 수는 없어요.',
                style: t.bodySmall),
          ],
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (ready) ...[
            PetorialPrimaryButton(
                key: const ValueKey('room-save'),
                label: '이 방에서 같이 살기',
                onPressed: _save),
            const SizedBox(height: 4),
          ],
          Row(children: [
            Expanded(
                child: TextButton.icon(
                    onPressed: () => _pick(ImageSource.camera),
                    icon: const Icon(Icons.photo_camera_rounded),
                    label: const Text('사진 찍기'))),
            Expanded(
                child: TextButton.icon(
                    key: const ValueKey('room-gallery'),
                    onPressed: () => _pick(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_rounded),
                    label: const Text('앨범에서 고르기'))),
          ]),
        ]),
      ),
    );
  }
}

class _GuidePainter extends CustomPainter {
  _GuidePainter(this.room);
  final RoomPhoto room;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(
        Offset.zero & size, Paint()..color = const Color(0x33000000));
    final p = [
      for (final h in room.handles)
        Offset(h.dx * size.width, h.dy * size.height)
    ];
    final eye = p[4];
    for (final (w, c) in const [
      (5.0, Color(0x88000000)),
      (2.5, Colors.white)
    ]) {
      final line = Paint()
        ..color = c
        ..strokeWidth = w
        ..style = PaintingStyle.stroke;
      canvas.drawRect(Rect.fromPoints(p[0], p[2]), line);
      for (final q in p.take(4)) {
        canvas.drawLine(q, eye + (q - eye) * 4, line);
      }
    }
    for (final (i, q) in p.indexed) {
      canvas
        ..drawCircle(q, 13, Paint()..color = Colors.white)
        ..drawCircle(
            q,
            10,
            Paint()
              ..color = i == 4 ? AppColors.primary : const Color(0xFF4B3322))
        ..drawCircle(q, i == 4 ? 0 : 7, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(_GuidePainter old) => old.room != room;
}
