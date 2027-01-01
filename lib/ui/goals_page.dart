import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../app_scope.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../services/photo_picker.dart';
import 'widgets/charts.dart';
import 'widgets/common.dart';
import 'widgets/dialogs.dart';
import 'widgets/deposit_sheet.dart';
import 'widgets/soft_card.dart';

/// 存钱目标：可以建多个目标，存满会有一个简短的祝贺提示。
class GoalsPage extends StatelessWidget {
  const GoalsPage({super.key});

  Future<void> _newGoal(BuildContext context) async {
    final store = AppScope.of(context);
    final draft = await showModalBottomSheet<_GoalDraft>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _NewGoalSheet(),
    );
    if (draft == null || !context.mounted) return;
    await store.addGoal(
      name: draft.name,
      targetAmount: draft.target,
      photoBase64: draft.photoBase64,
      photoName: draft.photoName,
    );
  }

  Future<void> _deposit(BuildContext context, SavingGoal goal) async {
    final outcome = await showDepositSheet(context, goal);
    if (outcome == null || !context.mounted) return;
    if (outcome.justCompleted) {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _GoalDoneDialog(goal: outcome.goal),
      );
    }
  }

  Future<void> _deleteGoal(BuildContext context, SavingGoal goal) async {
    final store = AppScope.of(context);
    final ok = await showConfirmDialog(
      context,
      title: '删除这个目标？',
      message: goal.isCompleted
          ? '删除后，这条完成记录也会一起消失。'
          : '删除后，已经为它预留的 ${yuan(goal.savedAmount)} 会回到可用余额，记录不会丢。',
      confirmLabel: '删除',
      danger: true,
    );
    if (!ok || !context.mounted) return;
    await store.deleteGoal(goal.id);
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final active = store.activeGoals;
    final completed = store.completedGoals;

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 120),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PageHeader(title: '存钱目标', subtitle: '给想买的东西定个目标，慢慢攒'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.savings_outlined,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '进行中 ${active.length} 个目标',
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '已经预留 ${yuan(store.reservedInGoals)}，需要用的时候可以取回',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.inkSoft,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SectionHeader(
              title: '进行中',
              actionLabel: '新建目标',
              onAction: () => _newGoal(context),
            ),
            if (active.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: SoftCard(
                  child: EmptyState(
                    icon: Icons.flag_outlined,
                    title: '还没有进行中的目标',
                    message: '想要什么？先写个名字，再定一个能够到的金额。',
                    actionLabel: '新建目标',
                    onAction: () => _newGoal(context),
                    padding: const EdgeInsets.symmetric(vertical: 24),
                  ),
                ),
              )
            else
              for (final goal in active)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: _GoalCard(
                    goal: goal,
                    onDeposit: () => _deposit(context, goal),
                    onDelete: () => _deleteGoal(context, goal),
                  ),
                ),
            if (completed.isNotEmpty) ...[
              const SectionHeader(title: '已经完成'),
              for (final goal in completed)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                  child: _CompletedGoal(
                    goal: goal,
                    onDelete: () => _deleteGoal(context, goal),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({
    required this.goal,
    required this.onDeposit,
    required this.onDelete,
  });

  final SavingGoal goal;
  final VoidCallback onDeposit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (goal.photoBase64.isNotEmpty) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.memory(
                    base64Decode(goal.photoBase64),
                    width: 32,
                    height: 32,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              const Icon(
                Icons.savings_outlined,
                color: AppColors.primary,
                size: 23,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  goal.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ),
              Text(
                '目标 ${yuan(goal.targetAmount)}',
                style: const TextStyle(fontSize: 12.5, color: AppColors.hint),
              ),
              PopupMenuButton<int>(
                tooltip: '目标操作',
                padding: EdgeInsets.zero,
                iconSize: 20,
                icon: const Icon(
                  Icons.more_horiz_rounded,
                  color: AppColors.hint,
                ),
                onSelected: (value) {
                  if (value == 1) onDelete();
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 1,
                    child: Row(
                      children: [
                        Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                          color: AppColors.red,
                        ),
                        SizedBox(width: 8),
                        Text('删除目标', style: TextStyle(color: AppColors.red)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(child: SoftProgressBar(value: goal.progress, height: 8)),
              const SizedBox(width: 10),
              Text(
                percent(goal.progress),
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  '已存 ${yuan(goal.savedAmount)}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.inkSoft,
                  ),
                ),
              ),
              Text(
                '还差 ${yuan(goal.remaining)}',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.inkSoft,
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onDeposit,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('往里存钱'),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompletedGoal extends StatelessWidget {
  const _CompletedGoal({required this.goal, required this.onDelete});

  final SavingGoal goal;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final done = goal.completedAt;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.check_circle_rounded,
            color: AppColors.green,
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  goal.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  done == null
                      ? '已经存满 ${yuan(goal.targetAmount)}'
                      : '${done.month}月${done.day}日完成 · 共存下 ${yuan(goal.targetAmount)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.inkSoft,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: '删除目标',
            onPressed: onDelete,
            icon: const Icon(
              Icons.delete_outline_rounded,
              size: 19,
              color: AppColors.hint,
            ),
          ),
        ],
      ),
    );
  }
}

class _GoalDraft {
  const _GoalDraft(this.name, this.target, this.photoBase64, this.photoName);

  final String name;
  final double target;
  final String photoBase64;
  final String photoName;
}

class _NewGoalSheet extends StatefulWidget {
  const _NewGoalSheet();

  @override
  State<_NewGoalSheet> createState() => _NewGoalSheetState();
}

class _NewGoalSheetState extends State<_NewGoalSheet> {
  final _nameController = TextEditingController();
  final _amountController = TextEditingController();
  String? _nameError;
  String? _amountError;
  String _photoBase64 = '';
  String _photoName = '';

  Future<void> _pickPhoto(ImageSource source) async {
    final picked = await pickPhoto(source);
    if (picked == null || !mounted) return;
    setState(() {
      _photoBase64 = picked.base64;
      _photoName = picked.name;
    });
    if (mounted) {
      await AppScope.of(context)
          .addPhoto(name: '存钱目标-${picked.name}', base64: picked.base64);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _nameController.text.trim();
    final target = double.tryParse(_amountController.text.trim());
    setState(() {
      _nameError = name.isEmpty ? '给目标起个名字' : null;
      _amountError = target == null || target <= 0 ? '请输入大于 0 的金额' : null;
    });
    if (name.isEmpty || target == null || target <= 0) return;
    if (target > 9999999) {
      setState(() => _amountError = '金额太大了，请检查一下');
      return;
    }
    Navigator.of(context)
        .pop(_GoalDraft(name, target, _photoBase64, _photoName));
  }

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(22, 0, 22, 20 + keyboard + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SheetHandle(),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    '新建存钱目标',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: '关闭',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppColors.inkSoft,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _nameController,
              maxLength: 24,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: '想买什么',
                hintText: '例如：新球鞋',
                errorText: _nameError,
                counterText: '',
              ),
            ),
            const SizedBox(height: 16),
            _photoBase64.isEmpty
                ? Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickPhoto(ImageSource.camera),
                          icon: const Icon(
                            Icons.photo_camera_outlined,
                            size: 18,
                          ),
                          label: const Text('拍一张目标图片'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickPhoto(ImageSource.gallery),
                          icon: const Icon(
                            Icons.photo_library_outlined,
                            size: 18,
                          ),
                          label: const Text('从相册选择'),
                        ),
                      ),
                    ],
                  )
                : Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.memory(
                          base64Decode(_photoBase64),
                          width: 60,
                          height: 60,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          '目标图片已添加',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.inkSoft,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: '移除图片',
                        onPressed: () => setState(() {
                          _photoBase64 = '';
                          _photoName = '';
                        }),
                        icon: const Icon(Icons.close_rounded, size: 18),
                      ),
                    ],
                  ),
            const SizedBox(height: 16),
            TextField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: '目标金额',
                prefixText: '¥ ',
                hintText: '0.00',
                errorText: _amountError,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              '存进去的钱会从可用余额里预留出来，目标完成后自动释放。',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.hint,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(onPressed: _submit, child: const Text('创建目标')),
          ],
        ),
      ),
    );
  }
}

class _GoalDoneDialog extends StatelessWidget {
  const _GoalDoneDialog({required this.goal});

  final SavingGoal goal;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      contentPadding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.4, end: 1),
            duration: const Duration(milliseconds: 650),
            curve: Curves.easeOutBack,
            builder: (context, value, child) =>
                Transform.scale(scale: value, child: child),
            child: Container(
              width: 76,
              height: 76,
              decoration: const BoxDecoration(
                color: AppColors.primarySoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_rounded,
                size: 42,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            '目标完成',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '「${goal.name}」\n已经存满 ${yuan(goal.targetAmount)} 了。',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.inkSoft,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('好的'),
            ),
          ),
        ],
      ),
    );
  }
}
