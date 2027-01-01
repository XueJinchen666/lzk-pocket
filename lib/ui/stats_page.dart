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
import 'compound_page.dart';
import 'monthly_share.dart';
import 'widgets/charts.dart';
import 'widgets/common.dart';
import 'widgets/soft_card.dart';

/// 统计：只做本月收支汇总和分类饼图，不堆复杂报表。
class StatsPage extends StatelessWidget {
  StatsPage({super.key});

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
              SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showDateRangePicker(
                    context: context,
                    firstDate: DateTime(2020),
                    lastDate: now.add(Duration(days: 1)),
                    initialDateRange: range,
                  );
                  if (picked != null) setLocal(() => range = picked);
                },
                icon: Icon(Icons.date_range_outlined, size: 18),
                label: Text('选择日期范围'),
              ),
              SizedBox(height: 4),
              CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                value: includePhotos,
                onChanged: (v) => setLocal(() => includePhotos = v ?? true),
                title: Text('包含照片'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text('导出'),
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
    ).add(Duration(days: 1));
    final records = store.rangeRecords(from, to);
    if (records.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('这个日期范围内没有记录')));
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
            .showSnackBar(SnackBar(content: Text('导出没有成功，请稍后再试')));
      }
    }
  }

  Future<void> _chooseTheme(BuildContext context) async {
    final store = AppScope.of(context);
    final presets = <Color>[
      Color(0xFF111111),
      Color(0xFF3C7561),
      Color(0xFF3F6FA8),
      Color(0xFF8A5A9E),
      Color(0xFFB4553D),
      Color(0xFF8C6D3F),
    ];
    final picked = await showModalBottomSheet<Color>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(22, 14, 22, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '主题颜色',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              SizedBox(height: 6),
              Text(
                '选一个颜色，按钮、选中状态和首页卡片会一起变化。',
                style: TextStyle(fontSize: 12.5, color: AppColors.hint),
              ),
              SizedBox(height: 16),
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
              SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: () async {
                  final photo = await pickPhoto(ImageSource.gallery);
                  if (photo == null) return;
                  final color = await _colorFromImage(photo.base64);
                  if (sheetContext.mounted) {
                    Navigator.of(sheetContext).pop(color);
                  }
                },
                icon: Icon(Icons.image_outlined, size: 18),
                label: Text('从图片提取颜色'),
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
      if (data == null) return Color(0xFF3C7561);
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
      if (count == 0) return Color(0xFF3C7561);
      final hsl = HSLColor.fromColor(
        Color.fromARGB(255, r ~/ count, g ~/ count, b ~/ count),
      );
      return hsl
          .withLightness(hsl.lightness.clamp(0.24, 0.42))
          .withSaturation(hsl.saturation.clamp(0.25, 0.62))
          .toColor();
    } catch (_) {
      return Color(0xFF3C7561);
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
          title: Text('字体设置'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '字体大小：${(scale * 100).round()}%',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              Slider(
                value: scale.clamp(0.85, 1.35),
                min: 0.85,
                max: 1.35,
                divisions: 10,
                label: '${(scale * 100).round()}%',
                onChanged: (v) => setLocal(() => scale = v),
              ),
              SizedBox(height: 8),
              Text('字体样式', style: TextStyle(fontWeight: FontWeight.w600)),
              SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final item in [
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
              child: Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text('保存'),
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
    // 对比上月：直接从流水里按自然月汇总，不额外存报表。
    final prevStart = DateTime(now.year, now.month - 1, 1);
    final thisStart = DateTime(now.year, now.month, 1);
    var prevIncome = 0.0;
    var prevExpense = 0.0;
    for (final record in store.records) {
      if (record.createdAt.isBefore(prevStart) ||
          !record.createdAt.isBefore(thisStart)) {
        continue;
      }
      if (record.isIncome) {
        prevIncome += record.amount;
      } else {
        prevExpense += record.amount;
      }
    }
    final prevBalance = prevIncome - prevExpense;
    final prevHasRecords = store.records.any(
      (r) => !r.createdAt.isBefore(prevStart) && r.createdAt.isBefore(thisStart),
    );

    return SingleChildScrollView(
      padding: EdgeInsets.only(bottom: 120),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PageHeader(title: '统计', subtitle: monthLabel(now)),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: SoftCard(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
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
                          padding: EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceAlt,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            monthLabel(now),
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppColors.inkSoft,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 16),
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
                        SizedBox(width: 18),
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
                    SizedBox(height: 16),
                    Divider(height: 1),
                    SizedBox(height: 12),
                    Row(
                      children: [
                        Icon(
                          Icons.savings_outlined,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        SizedBox(width: 7),
                        Text(
                          '这个月结余',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: AppColors.inkSoft,
                          ),
                        ),
                        Spacer(),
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
                    SizedBox(height: 5),
                    Text(
                      '存钱率 ${percent(rate.clamp(0.0, 1.0))}，存下来的每一块都算数。',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.hint,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SectionHeader(title: '和上个月比'),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: SoftCard(
                padding: EdgeInsets.fromLTRB(16, 14, 16, 12),
                child: !prevHasRecords
                    ? Row(
                        children: [
                          Icon(
                            Icons.compare_arrows_rounded,
                            size: 18,
                            color: AppColors.hint,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '上个月还没有记录，下个月这时候就能对比了。',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: AppColors.hint,
                              ),
                            ),
                          ),
                        ],
                      )
                    : Column(
                        children: [
                          _CompareRow(
                            label: '收入',
                            now: monthIncome,
                            before: prevIncome,
                            upIsGood: true,
                          ),
                          Divider(height: 18),
                          _CompareRow(
                            label: '支出',
                            now: monthExpense,
                            before: prevExpense,
                            upIsGood: false,
                          ),
                          Divider(height: 18),
                          _CompareRow(
                            label: '结余',
                            now: balance,
                            before: prevBalance,
                            upIsGood: true,
                          ),
                        ],
                      ),
              ),
            ),
            SectionHeader(title: '小工具'),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: SoftCard(
                padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(Icons.ios_share_rounded),
                      title: Text('分享本月账单'),
                      subtitle: Text('生成一张干净的月度账单图片，自己留存或分享'),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.hint,
                      ),
                      onTap: () => showMonthlyShareDialog(context, store),
                    ),
                    Divider(height: 1, indent: 16),
                    ListTile(
                      leading: Icon(Icons.calculate_outlined),
                      title: Text('复利计算器'),
                      subtitle: Text('估算长期积累的效果，只是数学演示'),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.hint,
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => CompoundPage()),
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
              SectionHeader(title: '实用工具'),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: SoftCard(
                  padding: EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 2,
                  ),
                  child: Column(
                    children: [
                      if (settings.enableMap)
                        ListTile(
                          leading: Icon(Icons.map_outlined),
                          title: Text('地图导航'),
                          subtitle: Text('已在“记一笔”中启用地点，流水详情里可打开地图'),
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.hint,
                          ),
                          onTap: () => showDialog<void>(
                            context: context,
                            builder: (_) => AlertDialog(
                              title: Text('地图导航'),
                              content: Text(
                                '记一笔时可以填写地点；在流水里打开任意一条带地点的记录，点击“在地图中查看”即可跳转到高德地图搜索该地点。',
                              ),
                              actions: [
                                FilledButton(
                                  onPressed: () => Navigator.of(context).pop(),
                                  child: Text('知道了'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (settings.enableExcel)
                        ListTile(
                          leading: Icon(Icons.table_chart_outlined),
                          title: Text('导出 Excel'),
                          subtitle: Text('按日期范围导出收入、支出、分类、备注和照片'),
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.hint,
                          ),
                          onTap: () => _export(context, excel: true),
                        ),
                      if (settings.enablePdf)
                        ListTile(
                          leading: Icon(Icons.picture_as_pdf_outlined),
                          title: Text('导出 PDF 账单'),
                          subtitle: Text('按日期范围生成带照片的 PDF 账单'),
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.hint,
                          ),
                          onTap: () => _export(context, excel: false),
                        ),
                      if (settings.enableTheme)
                        ListTile(
                          leading: Icon(Icons.palette_outlined),
                          title: Text('主题颜色'),
                          subtitle: Text('选择主题色，或从一张图片里提取颜色'),
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.hint,
                          ),
                          onTap: () => _chooseTheme(context),
                        ),
                      if (settings.enableFont)
                        ListTile(
                          leading: Icon(Icons.format_size_rounded),
                          title: Text('字体设置'),
                          subtitle: Text('调整全局字体大小和样式'),
                          trailing: Icon(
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
            SectionHeader(title: '钱花在哪里'),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: SoftCard(
                padding: EdgeInsets.fromLTRB(16, 18, 16, 12),
                child: monthExpense <= 0 || slices.isEmpty
                    ? EmptyState(
                        icon: Icons.pie_chart_outline_rounded,
                        title: '这个月还没有支出',
                        message: '记下第一笔支出后，这里会显示各个分类的比例。',
                        padding: EdgeInsets.symmetric(vertical: 28),
                      )
                    : Column(
                        children: [
                          SpendingDonut(slices: slices, total: monthExpense),
                          SizedBox(height: 18),
                          Divider(height: 1),
                          for (final entry in sorted)
                            Padding(
                              padding: EdgeInsets.symmetric(vertical: 9),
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
  _MoneyColumn({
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
            SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(fontSize: 12.5, color: AppColors.inkSoft),
            ),
          ],
        ),
        SizedBox(height: 5),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: TextStyle(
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

class _CompareRow extends StatelessWidget {
  const _CompareRow({
    required this.label,
    required this.now,
    required this.before,
    required this.upIsGood,
  });

  final String label;
  final double now;
  final double before;
  final bool upIsGood;

  @override
  Widget build(BuildContext context) {
    final diff = now - before;
    final good = diff >= 0 ? upIsGood : !upIsGood;
    final color = diff == 0
        ? AppColors.hint
        : (good ? AppColors.green : AppColors.red);
    String change;
    if (PrivacyMode.active) {
      change = '金额已隐藏';
    } else if (diff.abs() < 0.005) {
      change = '和上月一样';
    } else {
      final word = diff > 0 ? '多了' : '少了';
      change = '$word ${yuan(diff.abs())}';
      if (before != 0 && before.abs() > 0.005) {
        final rate = (diff.abs() / before.abs() * 100).round();
        change = '$change（$rate%）';
      }
    }
    return Row(
      children: [
        SizedBox(
          width: 38,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.inkSoft,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          child: Text(
            yuan(now),
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              change,
              style: TextStyle(
                fontSize: 11.5,
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 2),
            Text(
              '上月 ${yuan(before)}',
              style: TextStyle(fontSize: 10.5, color: AppColors.hint),
            ),
          ],
        ),
      ],
    );
  }
}

class _LegendRow extends StatelessWidget {
  _LegendRow({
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
        SizedBox(width: 10),
        Expanded(
          child: Text(
            category,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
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
            style: TextStyle(fontSize: 12, color: AppColors.hint),
          ),
        ),
        SizedBox(width: 12),
        SizedBox(
          width: 76,
          child: Text(
            yuan(amount),
            textAlign: TextAlign.right,
            style: TextStyle(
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
