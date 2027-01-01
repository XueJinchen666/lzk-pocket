import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../app_info.dart';
import '../core/format.dart';
import '../data/store.dart';
import '../services/share_image_service.dart';

/// 弹出可分享的月度账单卡片，点击后把卡片渲染成 PNG 并交给系统分享。
Future<void> showMonthlyShareDialog(BuildContext context, AppStore store) {
  return showDialog<void>(
    context: context,
    builder: (_) => _MonthlyShareDialog(store: store),
  );
}

class _MonthlyShareDialog extends StatefulWidget {
  const _MonthlyShareDialog({required this.store});

  final AppStore store;

  @override
  State<_MonthlyShareDialog> createState() => _MonthlyShareDialogState();
}

class _MonthlyShareDialogState extends State<_MonthlyShareDialog> {
  final _cardKey = GlobalKey();
  bool _sharing = false;

  Future<void> _share() async {
    if (_sharing) return;
    setState(() => _sharing = true);
    try {
      await WidgetsBinding.instance.endOfFrame;
      final boundary =
          _cardKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2.4);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw StateError('生成图片失败');
      final now = DateTime.now();
      await sharePngBytes(
        data.buffer.asUint8List(),
        name: 'xiaojinku_${now.year}_${now.month}.png',
        text: '小金库 · ${monthLabel(now)}账单',
      );
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) setState(() => _sharing = false);
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(content: Text('这张账单暂时没能分享出去')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RepaintBoundary(
              key: _cardKey,
              child: _MonthlyBillCard(store: widget.store),
            ),
            const SizedBox(height: 10),
            Container(
              width: 328,
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              decoration: BoxDecoration(
                color: const Color(0xFF121817),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton(
                    onPressed:
                        _sharing ? null : () => Navigator.of(context).pop(),
                    child: const Text(
                      '先不分享',
                      style: TextStyle(color: Color(0xFFBFB8AA)),
                    ),
                  ),
                  const SizedBox(width: 6),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      backgroundColor: const Color(0xFFF5F1E8),
                      foregroundColor: const Color(0xFF12201F),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      shape: const StadiumBorder(),
                    ),
                    onPressed: _sharing ? null : _share,
                    icon: _sharing
                        ? const SizedBox(
                            width: 15,
                            height: 15,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.ios_share_rounded, size: 17),
                    label: Text(
                      _sharing ? '正在生成…' : '分享这张账单',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthlyBillCard extends StatelessWidget {
  const _MonthlyBillCard({required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final income = store.monthIncome;
    final expense = store.monthExpense;
    final balance = income - expense;
    final categories = store.monthExpenseByCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final top = categories.take(3).toList();
    final signature = store.settings.signature.trim();
    final records = store.records
        .where((r) =>
            r.createdAt.year == now.year &&
            r.createdAt.month == now.month &&
            r.createdAt.isBefore(
              DateTime(now.year, now.month + 1),
            ))
        .length;
    const cream = Color(0xFFF5F1E8);
    const ink = Color(0xFF0D1B1A);
    const accent = Color(0xFF4E8B73);
    const coral = Color(0xFFC45C3C);

    return Container(
      width: 328,
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 22),
      decoration: BoxDecoration(
        color: ink,
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(
            color: Color(0x44000000),
            blurRadius: 28,
            offset: Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.savings_outlined,
                  size: 16,
                  color: cream,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                '小金库',
                style: TextStyle(
                  color: cream,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  letterSpacing: 1,
                ),
              ),
              const Spacer(),
              Text(
                monthLabel(now),
                style: TextStyle(color: cream.withValues(alpha: 0.6), fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 26),
          Text(
            '这个月，钱都去了哪里',
            style: TextStyle(color: cream.withValues(alpha: 0.62), fontSize: 12),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                yuanRaw(expense),
                style: const TextStyle(
                  color: cream,
                  fontSize: 34,
                  fontWeight: FontWeight.w700,
                  height: 1.1,
                ),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Text(
                  '总支出',
                  style: TextStyle(color: cream.withValues(alpha: 0.55), fontSize: 11),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(height: 1, color: cream.withValues(alpha: 0.12)),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _BillNumber(
                  label: '收入',
                  value: yuanRaw(income),
                  color: cream,
                ),
              ),
              Expanded(
                child: _BillNumber(
                  label: '结余',
                  value: yuanRaw(balance),
                  color: balance < 0 ? const Color(0xFFE18A72) : cream,
                ),
              ),
              Expanded(
                child: _BillNumber(
                  label: '记账',
                  value: '$records 笔',
                  color: cream,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (top.isNotEmpty) ...[
            Text(
              '花得最多的三类',
              style: TextStyle(
                color: cream.withValues(alpha: 0.55),
                fontSize: 11,
              ),
            ),
            const SizedBox(height: 8),
            for (var i = 0; i < top.length; i++) ...[
              Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: i == 0 ? coral : accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      top[i].key,
                      style: const TextStyle(color: cream, fontSize: 12.5),
                    ),
                  ),
                  Text(
                    '${expense <= 0 ? 0 : (top[i].value / expense * 100).round()}%',
                    style: TextStyle(
                      color: cream.withValues(alpha: 0.55),
                      fontSize: 11.5,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    yuanRaw(top[i].value),
                    style: const TextStyle(color: cream, fontSize: 12.5),
                  ),
                ],
              ),
              const SizedBox(height: 9),
            ],
          ] else
            Text(
              '这个月还没有支出记录。',
              style: TextStyle(color: cream.withValues(alpha: 0.6), fontSize: 12),
            ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                '存钱率 ${percent((store.monthSavingsRate).clamp(0.0, 1.0))}',
                style: TextStyle(
                  color: cream.withValues(alpha: 0.72),
                  fontSize: 11.5,
                ),
              ),
              const Spacer(),
              Flexible(
                child: Text(
                  signature.isEmpty ? '小金库 v${AppInfo.version}' : '— $signature',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    color: cream.withValues(alpha: signature.isEmpty ? 0.42 : 0.72),
                    fontSize: 10.5,
                    fontStyle: signature.isEmpty ? FontStyle.normal : FontStyle.italic,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BillNumber extends StatelessWidget {
  const _BillNumber({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: color.withValues(alpha: 0.55),
            fontSize: 10.5,
          ),
        ),
        const SizedBox(height: 5),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
