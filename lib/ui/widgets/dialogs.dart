import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/format.dart';
import '../../core/theme.dart';

/// 统一的确认弹窗。危险操作把确认按钮变成珊瑚红。
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String cancelLabel = '取消',
  String confirmLabel = '确定',
  bool danger = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: Text(title),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Text(message),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(cancelLabel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: danger ? AppColors.red : AppColors.ink,
            ),
            child: Text(confirmLabel),
          ),
        ],
      );
    },
  );
  return result ?? false;
}

/// 修改金额类设置（每周餐饮预算、大额提醒线）。
Future<double?> showAmountSettingDialog(
  BuildContext context, {
  required String title,
  required String helper,
  required double initial,
  String suffix = '元',
  double min = 1,
  double max = 100000,
}) {
  return showDialog<double>(
    context: context,
    builder: (dialogContext) => _AmountSettingDialog(
      title: title,
      helper: helper,
      initial: initial,
      suffix: suffix,
      min: min,
      max: max,
    ),
  );
}

/// 先选预算分类，再设置每周金额。
Future<({String category, double amount})?> showBudgetEditor(
  BuildContext context, {
  required String initialCategory,
  required double initialAmount,
  required List<String> categories,
}) async {
  if (categories.isEmpty) return null;
  final selected = categories.contains(initialCategory)
      ? initialCategory
      : categories.first;
  final category = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) {
      final bottom = MediaQuery.paddingOf(sheetContext).bottom;
      return SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 12, 20, 16 + bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.line,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                '每周预算统计哪一类',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              for (final item in categories)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  dense: true,
                  title: Text(
                    item,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: item == selected
                          ? FontWeight.w600
                          : FontWeight.w400,
                      color: AppColors.ink,
                    ),
                  ),
                  trailing: item == selected
                      ? const Icon(Icons.check_rounded, color: AppColors.ink)
                      : null,
                  onTap: () => Navigator.of(sheetContext).pop(item),
                ),
            ],
          ),
        ),
      );
    },
  );
  if (category == null || !context.mounted) return null;
  final value = await showAmountSettingDialog(
    context,
    title: '每周$category预算',
    helper: '只统计“$category”支出，按周一到周日计算。',
    initial: initialAmount,
    min: 1,
    max: 10000,
  );
  if (value == null) return null;
  return (category: category, amount: value);
}

class _AmountSettingDialog extends StatefulWidget {
  const _AmountSettingDialog({
    required this.title,
    required this.helper,
    required this.initial,
    required this.suffix,
    required this.min,
    required this.max,
  });

  final String title;
  final String helper;
  final double initial;
  final String suffix;
  final double min;
  final double max;

  @override
  State<_AmountSettingDialog> createState() => _AmountSettingDialogState();
}

class _AmountSettingDialogState extends State<_AmountSettingDialog> {
  late final TextEditingController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: amount(widget.initial));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final value = double.tryParse(_controller.text.trim());
    if (value == null || !value.isFinite || value < widget.min) {
      setState(() => _error = '请输入不小于 ${amount(widget.min)} 的数字');
      return;
    }
    if (value > widget.max) {
      setState(() => _error = '最多 ${amount(widget.max)}，请重新输入');
      return;
    }
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.helper,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.5,
                color: AppColors.inkSoft,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _controller,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              decoration: InputDecoration(
                prefixText: '¥ ',
                suffixText: widget.suffix,
                errorText: _error,
              ),
              onSubmitted: (_) => _submit(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        TextButton(onPressed: _submit, child: const Text('保存')),
      ],
    );
  }
}
