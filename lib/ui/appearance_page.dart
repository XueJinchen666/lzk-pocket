import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../app_scope.dart';
import '../core/theme.dart';
import '../services/photo_picker.dart';
import 'widgets/soft_card.dart';

/// 外观：深浅色、主题色、字体和金额隐私遮罩。
class AppearancePage extends StatelessWidget {
  AppearancePage({super.key});

  Future<void> _pickColor(BuildContext context) async {
    final store = AppScope.of(context);
    const presets = <int>[
      0xFF111111,
      0xFF3F8F6F,
      0xFF3F6FA8,
      0xFF8A5A9E,
      0xFFB4553D,
      0xFF8C6D3F,
    ];
    final picked = await showModalBottomSheet<int>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '主题颜色',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '选一个颜色，按钮、开关和选中状态会跟着变化。',
                style: TextStyle(fontSize: 12.5, color: AppColors.hint),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 14,
                runSpacing: 14,
                children: [
                  for (final value in presets)
                    GestureDetector(
                      onTap: () => Navigator.of(sheetContext).pop(value),
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: Color(value),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: store.settings.themeSeed == value ||
                                    (value == 0xFF111111 &&
                                        store.settings.themeSeed == 0)
                                ? AppColors.ink
                                : Colors.transparent,
                            width: 2.5,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: () async {
                  final photo = await pickPhoto(ImageSource.gallery);
                  if (photo == null) return;
                  final color = await _colorFromImage(photo.base64);
                  if (sheetContext.mounted) {
                    Navigator.of(sheetContext).pop(color.toARGB32());
                  }
                },
                icon: const Icon(Icons.image_outlined, size: 18),
                label: const Text('从图片提取颜色'),
              ),
            ],
          ),
        ),
      ),
    );
    if (picked == null) return;
    final normalized = picked == 0xFF111111 ? 0 : picked;
    await store.updateSettings(store.settings.copyWith(themeSeed: normalized));
  }

  Future<Color> _colorFromImage(String base64Data) async {
    try {
      final image = await decodeImageFromList(base64Decode(base64Data));
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (data == null) return const Color(0xFF3F8F6F);
      final pixels = data.buffer.asUint8List();
      var r = 0, g = 0, b = 0, count = 0;
      for (var i = 0; i + 3 < pixels.length; i += 4 * 53) {
        final alpha = pixels[i + 3];
        final rr = pixels[i], gg = pixels[i + 1], bb = pixels[i + 2];
        final maxC = rr > gg ? (rr > bb ? rr : bb) : (gg > bb ? gg : bb);
        final minC = rr < gg ? (rr < bb ? rr : bb) : (gg < bb ? gg : bb);
        final brightness = (rr + gg + bb) / 3;
        if (alpha > 128 && maxC - minC > 22 && brightness < 225) {
          r += rr;
          g += gg;
          b += bb;
          count++;
        }
      }
      if (count == 0) return const Color(0xFF3F8F6F);
      final hsl = HSLColor.fromColor(
        Color.fromARGB(255, r ~/ count, g ~/ count, b ~/ count),
      );
      return hsl
          .withLightness(hsl.lightness.clamp(0.24, 0.42))
          .withSaturation(hsl.saturation.clamp(0.25, 0.62))
          .toColor();
    } catch (_) {
      return const Color(0xFF3F8F6F);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final s = store.settings;
    final mode = const ['light', 'dark', 'system'].contains(s.themeMode)
        ? s.themeMode
        : 'light';
    return Scaffold(
      appBar: AppBar(title: const Text('外观与显示')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
        children: [
          Text(
            '主题模式',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AppColors.inkSoft,
            ),
          ),
          const SizedBox(height: 8),
          SoftCard(
            child: SegmentedButton<String>(
              showSelectedIcon: false,
              expandedInsets: EdgeInsets.zero,
              style: ButtonStyle(
                foregroundColor: WidgetStateProperty.resolveWith(
                  (states) => states.contains(WidgetState.selected)
                      ? AppColors.bg
                      : AppColors.ink,
                ),
                backgroundColor: WidgetStateProperty.resolveWith(
                  (states) => states.contains(WidgetState.selected)
                      ? AppColors.primary
                      : Colors.transparent,
                ),
                side: WidgetStateProperty.all(
                  BorderSide(color: AppColors.line),
                ),
                padding: WidgetStateProperty.all(
                  const EdgeInsets.symmetric(horizontal: 8),
                ),
                visualDensity: VisualDensity.compact,
              ),
              segments: const [
                ButtonSegment(
                  value: 'light',
                  label: Text('浅色'),
                ),
                ButtonSegment(
                  value: 'dark',
                  label: Text('深色'),
                ),
                ButtonSegment(
                  value: 'system',
                  label: Text('跟随系统'),
                ),
              ],
              selected: {mode},
              onSelectionChanged: (value) => store.updateSettings(
                store.settings.copyWith(themeMode: value.first),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            '主题颜色',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AppColors.inkSoft,
            ),
          ),
          const SizedBox(height: 8),
          SoftCard(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              enabled: s.enableTheme,
              leading: CircleAvatar(
                backgroundColor:
                    s.themeSeed == 0 ? AppColors.primary : Color(s.themeSeed),
                radius: 16,
              ),
              title: const Text('选择主题色'),
              subtitle: Text(
                s.enableTheme
                    ? '也可以从图片里提取颜色'
                    : '先在设置里打开“主题颜色”开关',
                style: TextStyle(fontSize: 11.5, color: AppColors.hint),
              ),
              trailing: Icon(
                Icons.chevron_right_rounded,
                color: s.enableTheme ? AppColors.ink : AppColors.hint,
              ),
              onTap: s.enableTheme ? () => _pickColor(context) : null,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            '字体',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AppColors.inkSoft,
            ),
          ),
          const SizedBox(height: 8),
          SoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '字体大小',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: s.enableFont ? AppColors.ink : AppColors.hint,
                        ),
                      ),
                    ),
                    Text(
                      '${(s.fontScale * 100).round()}%',
                      style: TextStyle(fontSize: 12.5, color: AppColors.inkSoft),
                    ),
                  ],
                ),
                Slider(
                  value: s.fontScale.clamp(0.85, 1.35),
                  min: 0.85,
                  max: 1.35,
                  divisions: 10,
                  onChanged: s.enableFont
                      ? (v) => store.updateSettings(
                          store.settings.copyWith(fontScale: v),
                        )
                      : null,
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final item in const [
                      ('system', '默认'),
                      ('serif', '衬线'),
                      ('monospace', '等宽'),
                    ])
                      ChoiceChip(
                        label: Text(item.$2),
                        selected: s.fontFamily == item.$1,
                        onSelected: s.enableFont
                            ? (_) => store.updateSettings(
                                store.settings.copyWith(fontFamily: item.$1),
                              )
                            : null,
                      ),
                  ],
                ),
                if (!s.enableFont) ...[
                  const SizedBox(height: 8),
                  Text(
                    '先在设置里打开“字体设置”开关',
                    style: TextStyle(fontSize: 11.5, color: AppColors.hint),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          SoftCard(
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('金额隐私模式'),
              subtitle: const Text('打开后，流水列表里的金额都会显示成圆点。'),
              value: s.privacyMode,
              onChanged: (v) => store.updateSettings(
                store.settings.copyWith(privacyMode: v),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
