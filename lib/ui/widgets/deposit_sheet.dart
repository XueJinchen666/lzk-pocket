import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app_scope.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import 'common.dart';

/// 往存钱目标里存钱。返回存入结果，由页面决定是否弹完成提示。
Future<GoalDepositOutcome?> showDepositSheet(
  BuildContext context,
  SavingGoal goal,
) {
  return showModalBottomSheet<GoalDepositOutcome>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _DepositSheet(goal: goal),
  );
}

class _DepositSheet extends StatefulWidget {
  _DepositSheet({required this.goal});

  final SavingGoal goal;

  @override
  State<_DepositSheet> createState() => _DepositSheetState();
}

class _DepositSheetState extends State<_DepositSheet> {
  final _controller = TextEditingController();
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _setAmount(double value) {
    _controller.text = amount(value);
    _controller.selection = TextSelection.collapsed(
      offset: _controller.text.length,
    );
    setState(() => _error = null);
  }

  Future<void> _submit() async {
    if (_saving) return;
    final store = AppScope.of(context);
    final value = double.tryParse(_controller.text.trim());
    if (value == null || !value.isFinite || value <= 0) {
      setState(() => _error = '请输入大于 0 的金额');
      return;
    }
    final available = store.availableBalance;
    if (value > available + 0.001) {
      setState(() => _error = '现在能自由用的钱是 ${yuan(available)}');
      return;
    }
    if (value > widget.goal.remaining + 0.001) {
      setState(() => _error = '这个目标还差 ${yuan(widget.goal.remaining)}');
      return;
    }
    setState(() => _saving = true);
    final outcome = await store.depositToGoal(widget.goal.id, value);
    if (!mounted) return;
    if (outcome == null) {
      setState(() {
        _error = '存入没有成功，请再试一次';
        _saving = false;
      });
      return;
    }
    Navigator.of(context).pop(outcome);
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final available = store.availableBalance;
    final allIn = math.min(available, widget.goal.remaining);
    final maxDeposit = allIn < 0 ? 0.0 : allIn;

    Widget quick(double value) {
      final enabled = value > 0 && value <= maxDeposit + 0.001;
      return Expanded(
        child: OutlinedButton(
          onPressed: enabled ? () => _setAmount(value) : null,
          style: OutlinedButton.styleFrom(
            minimumSize: Size.fromHeight(42),
            padding: EdgeInsets.symmetric(horizontal: 4),
            textStyle: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          child: Text('¥${amount(value).replaceAll('.00', '')}'),
        ),
      );
    }

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(22, 0, 22, 20 + keyboard + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SheetHandle(),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '存进「${widget.goal.name}」',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: '关闭',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(
                    Icons.close_rounded,
                    color: AppColors.inkSoft,
                  ),
                ),
              ],
            ),
            SizedBox(height: 10),
            Container(
              padding: EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '已存 ${yuan(widget.goal.savedAmount)} / ${yuan(widget.goal.targetAmount)}',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: AppColors.inkSoft,
                          ),
                        ),
                      ),
                      Text(
                        percent(widget.goal.progress),
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 9),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: widget.goal.progress,
                      minHeight: 8,
                      backgroundColor: AppColors.line,
                      color: AppColors.primary,
                    ),
                  ),
                  SizedBox(height: 9),
                  Row(
                    children: [
                      Text(
                        '还差 ${yuan(widget.goal.remaining)}',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.inkSoft,
                        ),
                      ),
                      Spacer(),
                      Text(
                        '可自由支配 ${yuan(available)}',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.inkSoft,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: 20),
            Text(
              '这次存多少',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.inkSoft,
                fontWeight: FontWeight.w500,
              ),
            ),
            SizedBox(height: 6),
            TextField(
              controller: _controller,
              keyboardType: TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
              decoration: InputDecoration(
                prefixText: '¥ ',
                prefixStyle: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
                hintText: '0.00',
                errorText: _error,
              ),
            ),
            SizedBox(height: 14),
            Row(
              children: [
                quick(10),
                SizedBox(width: 8),
                quick(20),
                SizedBox(width: 8),
                quick(50),
                SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: maxDeposit > 0
                        ? () => _setAmount(maxDeposit)
                        : null,
                    style: OutlinedButton.styleFrom(
                      minimumSize: Size.fromHeight(42),
                      padding: EdgeInsets.symmetric(horizontal: 4),
                      textStyle: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    child: Text('全部'),
                  ),
                ),
              ],
            ),
            SizedBox(height: 12),
            Text(
              '存入目标后，这笔钱会先预留出来，不再计入可自由支配的余额。',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.hint,
                height: 1.5,
              ),
            ),
            SizedBox(height: 18),
            FilledButton(
              onPressed: _saving || maxDeposit <= 0 ? null : _submit,
              child: Text(maxDeposit <= 0 ? '暂时没有可存入的金额' : '存进去'),
            ),
          ],
        ),
      ),
    );
  }
}
