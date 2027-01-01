import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// 圆形用户头像：读取本地保存的 base64 图片，失败时显示默认人形图标。
class UserAvatar extends StatelessWidget {
  UserAvatar({
    super.key,
    required this.avatarBase64,
    this.size = 48,
    this.iconColor,
    this.backgroundColor,
  });

  final String avatarBase64;
  final double size;
  final Color? iconColor;
  final Color? backgroundColor;

  Uint8List? _decode() {
    final raw = avatarBase64.trim();
    if (raw.isEmpty) return null;
    try {
      return base64Decode(raw);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _decode();
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor ?? AppColors.surfaceAlt,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: bytes == null
          ? Icon(
              Icons.person_outline_rounded,
              size: size * 0.52,
              color: iconColor ?? AppColors.ink,
            )
          : Image.memory(
              bytes,
              width: size,
              height: size,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => Icon(
                Icons.person_outline_rounded,
                size: size * 0.52,
                color: iconColor ?? AppColors.ink,
              ),
            ),
    );
  }
}
