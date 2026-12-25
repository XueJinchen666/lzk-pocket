import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/format.dart';
import '../../core/theme.dart';

/// 统一的确认弹窗。危险操作把确认按钮变成珊瑚红。
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String cancelLabel = '再想想',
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
              foregroundColor: danger ? AppColors.coralInk : AppColors.ink,
            ),
            child: Text(confirmLabel),
          ),
        ],
      );
    },
  );
  return result ?? false;
}

/// 修改金额类设置（零食预算、大额提醒线）。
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
      setState(() => _error = '最多 ${amount(widget.max)}，别填太大');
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
