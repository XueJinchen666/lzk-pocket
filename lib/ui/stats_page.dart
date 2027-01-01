import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../app_scope.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../data/catalog.dart';
import '../services/export_service.dart';
import '../services/photo_picker.dart';
import 'widgets/charts.dart';
import 'widgets/common.dart';
import 'widgets/soft_card.dart';

/// 统计：只做本月收支汇总和分类饼图，不堆复杂报表。
class StatsPage extends StatelessWidget {
  const StatsPage({super.key});

  Future<void> _export(BuildContext context, {required bool excel}) async {
    final store = AppScope.of(context);
    final now = DateTime.now();
    var range = DateTimeRange(start: DateTime(now.year, now.month), end: now);
    var includePhotos = true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: Text(excel ? '导出 Excel' : '导出 PDF'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('${dateLabel(range.start)} 至 ${dateLabel(range.end)}'),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showDateRangePicker(
                    context: context,
                    firstDate: DateTime(2020),
                    lastDate: now.add(const Duration(days: 1)),
                    initialDateRange: range,
                  );
                  if (picked != null) setLocal(() => range = picked);
                },
                icon: const Icon(Icons.date_range_outlined, size: 18),
                label: const Text('选择日期范围'),
              ),
              const SizedBox(height: 4),
              CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                value: includePhotos,
                onChanged: (v) => setLocal(() => includePhotos = v ?? true),
                title: const Text('包含照片'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('导出'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    final from = DateTime(range.start.year, range.start.month, range.start.day);
    final to = DateTime(
      range.end.year,
      range.end.month,
      range.end.day,
    ).add(const Duration(days: 1));
    final records = store.rangeRecords(from, to);
    if (records.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('这个日期范围内没有记录')));
      return;
    }
    try {
      if (excel) {
        await exportRecordsToExcel(records, includePhotos: includePhotos);
      } else {
        await exportRecordsToPdf(records, includePhotos: includePhotos);
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('导出没有成功，请稍后再试')));
      }
    }
  }

  Future<void> _chooseTheme(BuildContext context) async {
    final store = AppScope.of(context);
    final presets = <Color>[
      const Color(0xFF111111),
      const Color(0xFF3C7561),
      const Color(0xFF3F6FA8),
      const Color(0xFF8A5A9E),
      const Color(0xFFB4553D),
      const Color(0xFF8C6D3F),
    ];
    final picked = await showModalBottomSheet<Color>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '主题颜色',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              const Text(
                '选一个颜色，按钮、选中状态和首页卡片会一起变化。',
                style: TextStyle(fontSize: 12.5, color: AppColors.hint),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 14,
                runSpacing: 14,
                children: [
                  for (final c in presets)
                    GestureDetector(
                      onTap: () => Navigator.of(sheetContext).pop(c),
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: c,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: store.settings.themeSeed == c.toARGB32()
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
                    Navigator.of(sheetContext).pop(color);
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
    if (picked == null || !context.mounted) return;
    await store.updateSettings(
      store.settings.copyWith(themeSeed: picked.toARGB32()),
    );
  }

  Future<Color> _colorFromImage(String base64Data) async {
    try {
      final bytes = base64Decode(base64Data);
      final image = await decodeImageFromList(bytes);
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (data == null) return const Color(0xFF3C7561);
      final pixels = data.buffer.asUint8List();
      var r = 0;
      var g = 0;
      var b = 0;
      var count = 0;
      for (var i = 0; i + 3 < pixels.length; i += 4 * 53) {
        final alpha = pixels[i + 3];
        final rr = pixels[i];
        final gg = pixels[i + 1];
        final bb = pixels[i + 2];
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
      if (count == 0) return const Color(0xFF3C7561);
      final hsl = HSLColor.fromColor(
        Color.fromARGB(255, r ~/ count, g ~/ count, b ~/ count),
      );
      return hsl
          .withLightness(hsl.lightness.clamp(0.24, 0.42))
          .withSaturation(hsl.saturation.clamp(0.25, 0.62))
          .toColor();
    } catch (_) {
      return const Color(0xFF3C7561);
    }
  }

  Future<void> _chooseFont(BuildContext context) async {
    final store = AppScope.of(context);
    var scale = store.settings.enableFont ? store.settings.fontScale : 1.0;
    var family = store.settings.fontFamily;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text('字体设置'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '字体大小：${(scale * 100).round()}%',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              Slider(
                value: scale.clamp(0.85, 1.35),
                min: 0.85,
                max: 1.35,
                divisions: 10,
                label: '${(scale * 100).round()}%',
                onChanged: (v) => setLocal(() => scale = v),
              ),
              const SizedBox(height: 8),
              const Text('字体样式', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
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
                      selected: family == item.$1,
                      onSelected: (_) => setLocal(() => family = item.$1),
                    ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('保存'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    await store.updateSettings(
      store.settings.copyWith(
        fontScale: scale.clamp(0.85, 1.35),
        fontFamily: family,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final settings = store.settings;
    final now = DateTime.now();
    final monthIncome = store.monthIncome;
    final monthExpense = store.monthExpense;
    final balance = monthIncome - monthExpense;
    final rate = store.monthSavingsRate;
    final byCategory = store.monthExpenseByCategory;
    final sorted = byCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final slices = <SpendingSlice>[
      for (var i = 0; i < sorted.length; i++)
        SpendingSlice(
          label: sorted[i].key,
          value: sorted[i].value,
          color: chartPalette[i % chartPalette.length],
        ),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 120),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PageHeader(title: '统计', subtitle: monthLabel(now)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SoftCard(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            '本月收支',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceAlt,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            monthLabel(now),
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.inkSoft,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _MoneyColumn(
                            label: '收入',
                            value: yuan(monthIncome),
                            icon: Icons.south_west_rounded,
                            color: AppColors.green,
                          ),
                        ),
                        Container(width: 1, height: 42, color: AppColors.line),
                        const SizedBox(width: 18),
                        Expanded(
                          child: _MoneyColumn(
                            label: '支出',
                            value: yuan(monthExpense),
                            icon: Icons.north_east_rounded,
                            color: AppColors.orange,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Divider(height: 1),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(
                          Icons.savings_outlined,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 7),
                        const Text(
                          '这个月结余',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: AppColors.inkSoft,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          yuan(balance),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: balance < 0 ? AppColors.red : AppColors.ink,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '存钱率 ${percent(rate.clamp(0.0, 1.0))}，存下来的每一块都算数。',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.hint,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (settings.enableMap ||
                settings.enableExcel ||
                settings.enablePdf ||
                settings.enableTheme ||
                settings.enableFont) ...[
              const SectionHeader(title: '实用工具'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: SoftCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 2,
                  ),
                  child: Column(
                    children: [
                      if (settings.enableMap)
                        ListTile(
                          leading: const Icon(Icons.map_outlined),
                          title: const Text('地图导航'),
                          subtitle: const Text('已在“记一笔”中启用地点，流水详情里可打开地图'),
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.hint,
                          ),
                          onTap: () => showDialog<void>(
                            context: context,
                            builder: (_) => AlertDialog(
                              title: const Text('地图导航'),
                              content: const Text(
                                '记一笔时可以填写地点；在流水里打开任意一条带地点的记录，点击“在地图中查看”即可跳转到高德地图搜索该地点。',
                              ),
                              actions: [
                                FilledButton(
                                  onPressed: () => Navigator.of(context).pop(),
                                  child: const Text('知道了'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (settings.enableExcel)
                        ListTile(
                          leading: const Icon(Icons.table_chart_outlined),
                          title: const Text('导出 Excel'),
                          subtitle: const Text('按日期范围导出收入、支出、分类、备注和照片'),
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.hint,
                          ),
                          onTap: () => _export(context, excel: true),
                        ),
                      if (settings.enablePdf)
                        ListTile(
                          leading: const Icon(Icons.picture_as_pdf_outlined),
                          title: const Text('导出 PDF 账单'),
                          subtitle: const Text('按日期范围生成带照片的 PDF 账单'),
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.hint,
                          ),
                          onTap: () => _export(context, excel: false),
                        ),
                      if (settings.enableTheme)
                        ListTile(
                          leading: const Icon(Icons.palette_outlined),
                          title: const Text('主题颜色'),
                          subtitle: const Text('选择主题色，或从一张图片里提取颜色'),
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.hint,
                          ),
                          onTap: () => _chooseTheme(context),
                        ),
                      if (settings.enableFont)
                        ListTile(
                          leading: const Icon(Icons.format_size_rounded),
                          title: const Text('字体设置'),
                          subtitle: const Text('调整全局字体大小和样式'),
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.hint,
                          ),
                          onTap: () => _chooseFont(context),
                        ),
                    ],
                  ),
                ),
              ),
            ],
            const SectionHeader(title: '钱花在哪里'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SoftCard(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
                child: monthExpense <= 0 || slices.isEmpty
                    ? const EmptyState(
                        icon: Icons.pie_chart_outline_rounded,
                        title: '这个月还没有支出',
                        message: '记下第一笔支出后，这里会显示各个分类的比例。',
                        padding: EdgeInsets.symmetric(vertical: 28),
                      )
                    : Column(
                        children: [
                          SpendingDonut(slices: slices, total: monthExpense),
                          const SizedBox(height: 18),
                          const Divider(height: 1),
                          for (final entry in sorted)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 9),
                              child: _LegendRow(
                                category: entry.key,
                                amount: entry.value,
                                percentValue: monthExpense <= 0
                                    ? 0
                                    : entry.value / monthExpense,
                                color:
                                    chartPalette[sorted.indexOf(entry) %
                                        chartPalette.length],
                              ),
                            ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MoneyColumn extends StatelessWidget {
  const _MoneyColumn({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 5),
            Text(
              label,
              style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft),
            ),
          ],
        ),
        const SizedBox(height: 5),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ),
      ],
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({
    required this.category,
    required this.amount,
    required this.percentValue,
    required this.color,
  });

  final String category;
  final double amount;
  final double percentValue;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final info = categoryFor(category, false);
    return Row(
      children: [
        CategoryAvatar(category: info, size: 34),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            category,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13.5,
              color: AppColors.ink,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        SizedBox(
          width: 42,
          child: Text(
            percent(percentValue),
            textAlign: TextAlign.right,
            style: const TextStyle(fontSize: 12, color: AppColors.hint),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 76,
          child: Text(
            yuan(amount),
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
        ),
      ],
    );
  }
}
