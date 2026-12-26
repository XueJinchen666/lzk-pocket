import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_scope.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../data/catalog.dart';
import '../data/models.dart';
import 'widgets/badge_dialogs.dart';
import 'widgets/celebration.dart';
import 'widgets/charts.dart';
import 'widgets/collapsing_header.dart';
import 'widgets/common.dart';
import 'widgets/deposit_celebration.dart';
import 'widgets/deposit_sheet.dart';
import 'widgets/dialogs.dart';
import 'widgets/soft_card.dart';
import 'widgets/liquid_glass.dart';

/// 存钱目标页。目标可以有多个，存满一个就释放一份“预留”，
/// 之后真正买东西时再正常记一笔支出。
class GoalsPage extends StatefulWidget {
  const GoalsPage({super.key});

  @override
  State<GoalsPage> createState() => _GoalsPageState();
}

class _GoalsPageState extends State<GoalsPage> {
  Future<void> _addGoal() async {
    final draft = await showGlassSheet<GoalDraft>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (_) => const _NewGoalSheet(),
    );
    if (!mounted || draft == null) return;

    final store = AppScope.of(context);
    try {
      await store.addGoal(name: draft.name, targetAmount: draft.target);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('目标立好了 ${draft.name} 开始往里存吧')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('没存上：$error')));
    }
  }

  Future<void> _deposit(SavingGoal goal) async {
    final outcome = await showDepositSheet(context, goal);
    if (!mounted || outcome == null) return;

    if (outcome.justCompleted) {
      await showAceCelebration(
        context,
        title: '目标达成：${outcome.goal.name}',
        subtitle: '李政坤 这波你赢了 存钱也能拿 ACE',
      );
    } else {
      await showDepositCelebration(
        context,
        amount: outcome.deposited,
        goalName: outcome.goal.name,
      );
    }
    if (!mounted) return;
    await showPendingBadges(context);
  }

  Future<void> _deleteGoal(SavingGoal goal) async {
    final ok = await showConfirmDialog(
      context,
      title: '删掉这个目标？',
      message: goal.isCompleted
          ? '“${goal.name}”的完成记录会消失 已经花掉的钱不受影响'
          : '“${goal.name}”里预留的 ${yuan(goal.savedAmount)} 会回到可用余额',
      confirmLabel: '删掉',
      danger: true,
    );
    if (!ok || !mounted) return;

    await AppScope.of(context).deleteGoal(goal.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('目标删掉了 钱回到可用余额')));
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final active = store.activeGoals;
    final completed = store.completedGoals;

    return CollapsingHeader(
      title: '存钱目标',
      trailing: IconButton(
        onPressed: _addGoal,
        tooltip: '新建目标',
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints.tightFor(width: 34, height: 34),
        icon: const Icon(Icons.add_rounded, size: 21),
      ),
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 150),
          children: [
            PageHeader(
              title: '存钱目标',
              subtitle: '想买的东西 慢慢攒出来',
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
              trailing: TextButton.icon(
                onPressed: _addGoal,
                icon: const Icon(Icons.add_rounded, size: 19),
                label: const Text('新建'),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
              child: SoftCard(
                color: AppColors.navy,
                borderColor: Colors.transparent,
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '进行中 ${active.length} 个目标',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.surface,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '已经预留 ${yuan(store.reservedInGoals)}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xB3FFFDF8),
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            '预留的钱还算你的 只是先锁在目标里',
                            style: TextStyle(
                              fontSize: 10.5,
                              height: 1.4,
                              color: Color(0x80FFFDF8),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: const Color(0x1AFFFFFF),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: const Icon(
                        Icons.savings_rounded,
                        color: AppColors.coral,
                        size: 26,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (active.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                child: SoftCard(
                  padding: EdgeInsets.zero,
                  child: EmptyState(
                    icon: Icons.flag_outlined,
                    title: '还没有进行中的目标',
                    message: '想买什么？先给它起个名字 再定个够得着的金额',
                    actionLabel: '新建目标',
                    onAction: _addGoal,
                  ),
                ),
              )
            else ...[
              const SectionHeader(title: '进行中'),
              for (final goal in active)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: _GoalCard(
                    goal: goal,
                    onDeposit: () => _deposit(goal),
                    onDelete: () => _deleteGoal(goal),
                  ),
                ),
            ],
            if (completed.isNotEmpty) ...[
              SectionHeader(
                title: '已经完成',
                actionLabel: '${completed.length} 个',
              ),
              for (final goal in completed)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                  child: _CompletedGoalCard(
                    goal: goal,
                    onDelete: () => _deleteGoal(goal),
                  ),
                ),
            ],
            const Padding(
              padding: EdgeInsets.fromLTRB(28, 26, 28, 10),
              child: Text(
                '存钱不是不花 是把钱花在更想的地方',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11.5,
                  height: 1.5,
                  color: AppColors.hint,
                ),
              ),
            ),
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
    final progress = goal.progress;
    final color = progress >= 0.85
        ? AppColors.mint
        : progress >= 0.45
        ? AppColors.coral
        : AppColors.amber;
    final percent = (progress * 100).round();

    return SoftCard(
      padding: const EdgeInsets.fromLTRB(16, 15, 12, 14),
      onTap: onDeposit,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.blueSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  goalIcon(goal.name),
                  color: AppColors.blueInk,
                  size: 23,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '目标 ${yuan(goal.targetAmount)}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.hint,
                      ),
                    ),
                  ],
                ),
              ),
              Pill(
                text: '$percent%',
                color: color == AppColors.mint
                    ? AppColors.mintInk
                    : color == AppColors.coral
                    ? AppColors.coralInk
                    : AppColors.amberInk,
                background: color == AppColors.mint
                    ? AppColors.mintSoft
                    : color == AppColors.coral
                    ? AppColors.coralSoft
                    : AppColors.amberSoft,
              ),
              PopupMenuButton<String>(
                tooltip: '更多',
                icon: const Icon(
                  Icons.more_horiz_rounded,
                  color: AppColors.hint,
                  size: 21,
                ),
                padding: EdgeInsets.zero,
                onSelected: (_) => onDelete(),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'delete', child: Text('删除这个目标')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          SoftProgressBar(value: progress, color: color, height: 10),
          const SizedBox(height: 9),
          Row(
            children: [
              Text(
                '已存 ${yuan(goal.savedAmount)}',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkSoft,
                ),
              ),
              const Spacer(),
              Text(
                goal.remaining <= 0.005 ? '存满啦' : '还差 ${yuan(goal.remaining)}',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: color == AppColors.mint
                      ? AppColors.mintInk
                      : AppColors.inkSoft,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonalIcon(
              onPressed: onDeposit,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(42),
                backgroundColor: AppColors.blueSoft,
                foregroundColor: AppColors.blueInk,
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('往里存钱'),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompletedGoalCard extends StatelessWidget {
  const _CompletedGoalCard({required this.goal, required this.onDelete});

  final SavingGoal goal;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final completedAt = goal.completedAt;
    return SoftCard(
      color: AppColors.surfaceAlt,
      borderColor: AppColors.line,
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: AppColors.mintSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_rounded,
              color: AppColors.mintInk,
              size: 21,
            ),
          ),
          const SizedBox(width: 11),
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
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkSoft,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  completedAt == null
                      ? '已经存满'
                      : '完成于 ${shortMonthDay(completedAt)} · ${yuan(goal.targetAmount)}',
                  style: const TextStyle(fontSize: 10.5, color: AppColors.hint),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onDelete,
            tooltip: '删除',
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

/// 新建目标时从底部弹窗返回的数据。
class GoalDraft {
  const GoalDraft({required this.name, required this.target});

  final String name;
  final double target;
}

class _NewGoalSheet extends StatefulWidget {
  const _NewGoalSheet();

  @override
  State<_NewGoalSheet> createState() => _NewGoalSheetState();
}

class _NewGoalSheetState extends State<_NewGoalSheet> {
  final _nameController = TextEditingController();
  final _amountController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _nameController.text.trim();
    final target = double.tryParse(_amountController.text.trim()) ?? 0;
    if (name.isEmpty) {
      setState(() => _error = '先给它起个名字吧');
      return;
    }
    if (name.length > 16) {
      setState(() => _error = '名字短一点 16 个字以内就够啦');
      return;
    }
    if (target <= 0) {
      setState(() => _error = '目标金额要大于 0');
      return;
    }
    Navigator.of(context).pop(GoalDraft(name: name, target: target));
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const SheetHandle(),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      '新建存钱目标',
                      style: TextStyle(
                        fontSize: 19,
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
              const Text(
                '写一个你真正想要的东西 不用太贵 够得着就好',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.5,
                  color: AppColors.hint,
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _nameController,
                autofocus: true,
                textInputAction: TextInputAction.next,
                maxLength: 16,
                decoration: const InputDecoration(
                  labelText: '目标名字',
                  hintText: '比如：新球鞋、给妈妈买围巾',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textInputAction: TextInputAction.done,
                inputFormatters: [
                  TextInputFormatter.withFunction((oldValue, newValue) {
                    if (RegExp(r'^\d{0,6}(\.\d{0,2})?$')
                        .hasMatch(newValue.text)) {
                      return newValue;
                    }
                    return oldValue;
                  }),
                ],
                onSubmitted: (_) => _submit(),
                decoration: const InputDecoration(
                  labelText: '目标金额',
                  hintText: '300',
                  prefixText: '¥ ',
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final value in [50.0, 100.0, 200.0, 500.0])
                    _QuickAmount(
                      value: value,
                      selected:
                          _amountController.text.trim() ==
                          value.toStringAsFixed(0),
                      onTap: () => setState(() {
                        _amountController.text = value.toStringAsFixed(0);
                        _error = null;
                      }),
                    ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.coralInk,
                  ),
                ),
              ],
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _submit,
                  child: const Text('立下目标'),
                ),
              ),
              const SizedBox(height: 6),
              const Center(
                child: Text(
                  '立下目标不用花钱 先想清楚就行',
                  style: TextStyle(fontSize: 10.5, color: AppColors.hint),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickAmount extends StatelessWidget {
  const _QuickAmount({
    required this.value,
    required this.selected,
    required this.onTap,
  });

  final double value;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.navy : AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          '¥${value.toStringAsFixed(0)}',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? AppColors.surface : AppColors.inkSoft,
          ),
        ),
      ),
    );
  }
}
