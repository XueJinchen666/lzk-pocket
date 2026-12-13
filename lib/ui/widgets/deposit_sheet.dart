import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app_scope.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../../services/sound.dart';
import 'charts.dart';
import 'common.dart';
import 'soft_card.dart';

/// 打开“往目标里存钱”的弹窗。
Future<GoalDepositOutcome?> showDepositSheet(
  BuildContext context,
  SavingGoal goal,
) {
  return showModalBottomSheet<GoalDepositOutcome>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    constraints: const BoxConstraints(maxWidth: 560),
    builder: (sheetContext) {
      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: _DepositSheet(goal: goal),
      );
    },
  );
}

class _DepositSheet extends StatefulWidget {
  const _DepositSheet({required this.goal});

  final SavingGoal goal;

  @override
  State<_DepositSheet> createState() => _DepositSheetState();
}

class _DepositSheetState extends State<_DepositSheet> {
  final TextEditingController _controller = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _setAmount(double value) {
    _controller.text = value.toStringAsFixed(2);
    _controller.selection = TextSelection.fromPosition(
      TextPosition(offset: _controller.text.length),
    );
  }

  Future<void> _submit() async {
    if (_saving) return;
    final value = double.tryParse(_controller.text.trim());
    if (value == null || !value.isFinite || value <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('先填一个大于 0 的金额')),
      );
      return;
    }
    final store = AppScope.of(context);
    if (value > store.availableBalance + 0.001) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('现在能自由花的钱不够，先留一点日常开销吧')),
      );
      return;
    }
    // 一个目标最多存到目标金额，避免进度条满了还在往里塞钱。
    if (value > widget.goal.remaining + 0.001) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('这个目标最多再存 ${yuan(widget.goal.remaining)} 就满啦'),
        ),
      );
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    final outcome = await store.depositToGoal(widget.goal.id, value);
    if (!mounted) return;
    if (outcome == null) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('没存进去，刷新一下再试')),
      );
      return;
    }
    await AppSounds.coin();
    if (!mounted) return;
    Navigator.of(context).pop(outcome);
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final goal = widget.goal;
    final available = store.availableBalance;
    final allIn = math.min(available, goal.remaining);
    final progressPercent = (goal.progress * 100).round();

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const SheetHandle(),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '存进「${goal.name}」',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                  tooltip: '关闭',
                ),
              ],
            ),
            const SizedBox(height: 4),
            SoftCard(
              color: AppColors.surfaceAlt,
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: const BoxDecoration(
                          color: AppColors.mintSoft,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.savings_outlined,
                          size: 20,
                          color: AppColors.mintInk,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '已存 ${yuan(goal.savedAmount)} / ${yuan(goal.targetAmount)}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                      Text(
                        '$progressPercent%',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.mintInk,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SoftProgressBar(
                    value: goal.progress,
                    color: AppColors.mint,
                    background: AppColors.surface,
                  ),
                  const SizedBox(height: 9),
                  Row(
                    children: [
                      Text(
                        '还差 ${yuan(goal.remaining)}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.inkSoft,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '能自由花 ${yuan(available)}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.inkSoft,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              '这次存多少',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.inkSoft,
              ),
            ),
            TextField(
              controller: _controller,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              cursorColor: AppColors.coral,
              style: const TextStyle(
                fontSize: 32,
                height: 1.3,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
              decoration: const InputDecoration(
                hintText: '0.00',
                hintStyle: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  color: AppColors.hint,
                ),
                prefixText: '¥ ',
                prefixStyle: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.inkSoft,
                ),
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 4),
              ),
              onChanged: (_) => setState(() {}),
            ),
            Container(height: 1, color: AppColors.line),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final quick in [10.0, 20.0, 50.0])
                  _QuickAmount(
                    label: '¥${amount(quick, sign: false)}',
                    // 余额或剩余目标金额不够时，快捷按钮直接置灰。
                    onTap: quick <= allIn + 0.001
                        ? () => _setAmount(quick)
                        : null,
                  ),
                _QuickAmount(
                  label: '全部',
                  onTap: allIn > 0 ? () => _setAmount(allIn) : null,
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 14,
                  color: AppColors.hint,
                ),
                SizedBox(width: 5),
                Expanded(
                  child: Text(
                    '存进目标后 这笔钱会从能自由花里预留出来 目标完成时自动释放',
                    style: TextStyle(
                      fontSize: 11,
                      height: 1.5,
                      color: AppColors.hint,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving ? null : _submit,
                child: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('存进去'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAmount extends StatelessWidget {
  const _QuickAmount({required this.label, this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceAlt,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: onTap == null ? AppColors.hint : AppColors.ink,
            ),
          ),
        ),
      ),
    );
  }
}
