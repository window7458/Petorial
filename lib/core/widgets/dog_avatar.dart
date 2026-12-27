import 'dart:convert';

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../models/dog.dart';

/// 반려견 사진 동그라미. 사진이 없으면 발바닥 아이콘.
class DogAvatar extends StatelessWidget {
  const DogAvatar({super.key, this.dog, this.photoBase64, this.size = 56});

  final Dog? dog;
  final String? photoBase64;
  final double size;

  @override
  Widget build(BuildContext context) {
    final photo = photoBase64 ?? dog?.photoBase64;
    final virtual = dog?.isVirtual ?? false;
    final bg = virtual ? AppColors.peach : AppColors.primaryLight;
    const fg = AppColors.primary;

    Widget inner;
    if (photo != null && photo.isNotEmpty) {
      inner = Image.memory(
        base64Decode(photo),
        fit: BoxFit.cover,
        width: size,
        height: size,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => _icon(fg),
      );
    } else if (virtual && breedPhotoOf(dog!.breed) != null) {
      inner = Image.asset(breedPhotoOf(dog!.breed)!, fit: BoxFit.cover);
    } else {
      inner = _icon(fg);
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      clipBehavior: Clip.antiAlias,
      child: inner,
    );
  }

  Widget _icon(Color c) =>
      Center(child: Icon(Icons.pets_rounded, color: c, size: size * 0.5));
}
