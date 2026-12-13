import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_scope.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../data/catalog.dart';
import '../data/models.dart';
import '../data/texts.dart';
import '../services/sound.dart';
import 'widgets/agent_sticker.dart';
import 'widgets/common.dart';
import 'widgets/dialogs.dart';
import 'widgets/soft_card.dart';

/// 冷静清单：想买但还没想清楚的东西，先放三天。
///
/// 能点“算了”是真本事，能点“还是买了”也算想清楚了。
class CoolingPage extends StatelessWidget {
  const CoolingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final due = store.dueCoolingItems;
    final waiting = store.coolingItems.where((item) => !item.isDue).toList();

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
          tooltip: '返回',
        ),
        title: const Text(
          '冷静清单',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: () => _add(context),
            icon: const Icon(Icons.add_rounded),
            tooltip: '放进冷静清单',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 40),
        children: [
          _IntroCard(onAdd: () => _add(context)),
          if (due.isNotEmpty) ...[
            const SectionHeader(title: '到期了，做个决定'),
            for (final item in due) ...[
              _CoolingCard(
                item: item,
                due: true,
                onPostpone: () => _postpone(context, item),
                onLetGo: () => _letGo(context, item),
                onBuy: () => _buy(context, item),
              ),
              const SizedBox(height: 9),
            ],
          ],
          if (waiting.isNotEmpty) ...[
            const SectionHeader(title: '还在冷静区'),
            for (final item in waiting) ...[
              _CoolingCard(
                item: item,
                due: false,
                onPostpone: () => _postpone(context, item),
                onLetGo: () => _letGo(context, item),
                onBuy: null,
              ),
              const SizedBox(height: 9),
            ],
          ],
          if (due.isEmpty && waiting.isEmpty) const _EmptyCooling(),
          const SizedBox(height: 18),
          Text(
            randomCoolingPrompt(),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 10.5,
              height: 1.6,
              color: AppColors.hint,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _add(BuildContext context) async {
    final draft = await showModalBottomSheet<_CoolingDraft>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      constraints: const BoxConstraints(maxWidth: 620),
      builder: (_) => const _AddCoolingSheet(),
    );
    if (draft == null || !context.mounted) return;
    final store = AppScope.of(context);
    final item = await store.addCoolingItem(
      name: draft.name,
      amount: draft.amount,
      category: draft.category,
      note: draft.note,
    );
    if (!context.mounted) return;
    if (item == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('名字和金额都填一下再放进去')),
      );
      return;
    }
    AppSounds.pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '放进冷静区了 ${shortMonthDay(item.decideAt)} 再来决定',
        ),
      ),
    );
  }

  Future<void> _postpone(BuildContext context, CoolingItem item) async {
    final store = AppScope.of(context);
    await store.postponeCoolingItem(item.id);
    if (!context.mounted) return;
    AppSounds.hold();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('再等三天 好东西不怕等')),
    );
  }

  Future<void> _letGo(BuildContext context, CoolingItem item) async {
    final store = AppScope.of(context);
    await store.letGoCoolingItem(item.id);
    if (!context.mounted) return;
    AppSounds.pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('「${item.name}」先不买了 这次收手算数')),
    );
  }

  Future<void> _buy(BuildContext context, CoolingItem item) async {
    final ok = await showConfirmDialog(
      context,
      title: '想清楚了？',
      message: '这笔 ${yuan(item.amount)} 会记成支出 然后从冷静清单里消失',
      cancelLabel: '再等等',
      confirmLabel: '买了',
    );
    if (!ok || !context.mounted) return;
    final store = AppScope.of(context);
    final done = await store.purchaseCoolingItem(item.id);
    if (!context.mounted) return;
    if (!done) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('这条已经不在清单里了')),
      );
      return;
    }
    AppSounds.coin();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('已记支出 ${yuan(item.amount)} 花得明白就行')),
    );
  }
}

class _IntroCard extends StatelessWidget {
  const _IntroCard({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      color: AppColors.navy,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Pill(
                      text: '想要 ≠ 需要',
                      color: Color(0xFFF4EBDC),
                      background: Color(0x1AFFFFFF),
                      icon: Icons.psychology_alt_outlined,
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      '先放三天\n再决定买不买',
                      style: TextStyle(
                        fontSize: 24,
                        height: 1.22,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.4,
                        color: Color(0xFFF4EBDC),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '三天后还想要 再买也不迟\n三天后忘了 就省下了',
                      style: TextStyle(
                        fontSize: 11.5,
                        height: 1.55,
                        color: const Color(0xFFF4EBDC).withValues(alpha: 0.68),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const AgentSticker('hold', size: 92),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonalIcon(
              onPressed: onAdd,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFF4EBDC),
                foregroundColor: AppColors.navy,
                minimumSize: const Size(0, 46),
              ),
              icon: const Icon(Icons.add_rounded, size: 19),
              label: const Text(
                '把想买的东西放进来',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CoolingCard extends StatelessWidget {
  const _CoolingCard({
    required this.item,
    required this.due,
    required this.onPostpone,
    required this.onLetGo,
    required this.onBuy,
  });

  final CoolingItem item;
  final bool due;
  final VoidCallback onPostpone;
  final VoidCallback onLetGo;
  final VoidCallback? onBuy;

  @override
  Widget build(BuildContext context) {
    final category = categoryFor(item.category, RecordType.expense);
    return SoftCard(
      padding: const EdgeInsets.fromLTRB(15, 14, 15, 13),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: category.soft,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(category.icon, size: 21, color: category.color),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${item.category} · ${shortMonthDay(item.decideAt)} 到期',
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppColors.hint,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                yuan(item.amount),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Pill(
                text: due ? '到期了' : '还剩 ${item.daysLeft} 天',
                color: due ? AppColors.coralInk : AppColors.amberInk,
                background: due ? AppColors.coralSoft : AppColors.amberSoft,
                icon: due
                    ? Icons.notifications_active_rounded
                    : Icons.hourglass_bottom_rounded,
              ),
              const Spacer(),
              Text(
                due ? '今天可以决定了' : '先别急着下单',
                style: const TextStyle(
                  fontSize: 10,
                  color: AppColors.hint,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onPostpone,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    foregroundColor: AppColors.inkSoft,
                    side: const BorderSide(color: AppColors.line),
                  ),
                  child: const Text(
                    '再等 3 天',
                    style: TextStyle(fontSize: 11.5),
                  ),
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: OutlinedButton(
                  onPressed: onLetGo,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    foregroundColor: AppColors.mintInk,
                    side: BorderSide(color: AppColors.mint.withValues(alpha: 0.5)),
                  ),
                  child: const Text(
                    '算了，不买',
                    style: TextStyle(fontSize: 11.5),
                  ),
                ),
              ),
              if (onBuy != null) ...[
                const SizedBox(width: 7),
                Expanded(
                  child: FilledButton(
                    onPressed: onBuy,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      backgroundColor: AppColors.coral,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text(
                      '还是买了',
                      style: TextStyle(fontSize: 11.5),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyCooling extends StatelessWidget {
  const _EmptyCooling();

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
      child: Column(
        children: [
          const AgentSticker('shh', size: 112),
          const SizedBox(height: 10),
          const Text(
            '清单是空的',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            '下次想买什么 先放进来 三天后再看\n很多非买不可会自己消失',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              height: 1.6,
              color: AppColors.hint,
            ),
          ),
        ],
      ),
    );
  }
}

class _CoolingDraft {
  const _CoolingDraft({
    required this.name,
    required this.amount,
    required this.category,
    required this.note,
  });

  final String name;
  final double amount;
  final String category;
  final String note;
}

class _AddCoolingSheet extends StatefulWidget {
  const _AddCoolingSheet();

  @override
  State<_AddCoolingSheet> createState() => _AddCoolingSheetState();
}

class _AddCoolingSheetState extends State<_AddCoolingSheet> {
  final _name = TextEditingController();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  String _category = '其他';
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    final amount = double.tryParse(_amount.text.trim()) ?? 0;
    if (name.isEmpty || amount <= 0) {
      setState(() => _error = '名字和金额都填一下');
      return;
    }
    Navigator.of(context).pop(
      _CoolingDraft(
        name: name,
        amount: amount,
        category: _category,
        note: _note.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const SheetHandle(),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      '放进冷静清单',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const Text(
                '先别付钱 放三天 再来看看还想不想要',
                style: TextStyle(fontSize: 12, color: AppColors.hint),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _name,
                autofocus: true,
                maxLength: 20,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: '想买什么',
                  hintText: '比如：新出的游戏皮肤',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _amount,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d{0,7}(\.\d{0,2})?')),
                ],
                decoration: const InputDecoration(
                  labelText: '多少钱',
                  prefixText: '¥ ',
                  hintText: '0.00',
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                '算哪一类',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkSoft,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final category in categoriesFor(RecordType.expense))
                    ChoiceChip(
                      label: Text(category.name),
                      selected: _category == category.name,
                      onSelected: (_) => setState(() => _category = category.name),
                      selectedColor: AppColors.coralSoft,
                      labelStyle: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: _category == category.name
                            ? AppColors.coralInk
                            : AppColors.inkSoft,
                      ),
                      side: BorderSide(
                        color: _category == category.name
                            ? AppColors.coral
                            : AppColors.line,
                      ),
                      showCheckmark: false,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _note,
                maxLength: 40,
                decoration: const InputDecoration(
                  labelText: '备注（可不填）',
                  hintText: '为什么想买？',
                  counterText: '',
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.coralInk,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _submit,
                  child: const Text('先放进冷静区'),
                ),
              ),
              const SizedBox(height: 7),
              const Center(
                child: Text(
                  '三天后 App 会提醒你 但不替你决定',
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
