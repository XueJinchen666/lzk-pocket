import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// 原创表情包。图片都在 assets/images/stickers/ 下，没有使用官方素材。
class AgentSticker extends StatelessWidget {
  const AgentSticker(
    this.name, {
    super.key,
    this.size = 96,
  });

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/stickers/$name.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      semanticLabel: '小金库表情包',
    );
  }
}

/// 带一句短话的表情包卡片，适合空状态和弹窗。
class StickerBubble extends StatelessWidget {
  const StickerBubble({
    super.key,
    required this.name,
    required this.text,
    this.size = 104,
    this.background = AppColors.surfaceAlt,
  });

  final String name;
  final String text;
  final double size;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          AgentSticker(name, size: size),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                height: 1.55,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
