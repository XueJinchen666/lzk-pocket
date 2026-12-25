import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app_scope.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/catalog.dart';
import '../../data/models.dart';
import '../../services/sound.dart';
import 'common.dart';
import 'liquid_glass.dart';

/// 打开“记一笔”底部弹窗，返回 true 表示真的记下了。
Future<bool?> showAddRecordSheet(BuildContext context) {
  return showGlassSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 620),
    builder: (sheetContext) {
      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: const _AddRecordSheet(),
      );
    },
  );
}

class _AddRecordSheet extends StatefulWidget {
  const _AddRecordSheet();

  @override
  State<_AddRecordSheet> createState() => _AddRecordSheetState();
}

class _AddRecordSheetState extends State<_AddRecordSheet> {
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  RecordType _type = RecordType.expense;
  String _category = expenseCategories.first.name;
  bool _saving = false;

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _switchType(RecordType type) {
    if (_type == type) return;
    setState(() {
      _type = type;
      _category = categoriesFor(type).first.name;
    });
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _save() async {
    if (_saving) return;
    final value = double.tryParse(_amountController.text.trim());
    if (value == null || !value.isFinite || value <= 0) {
      _toast('先填一个大于 0 的金额');
      return;
    }
    if (value > 999999) {
      _toast('这个数有点大，先确认一下');
      return;
    }

    FocusScope.of(context).unfocus();
    final store = AppScope.of(context);

    if (_type == RecordType.expense && store.isLargeExpense(value)) {
      AppSounds.alert();
      final decision = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('等一下，李政坤'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 330),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  store.largeExpenseMessage(value),
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.65,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  '不急着现在决定 收手 放冷静清单 或者真的想清楚再花',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.5,
                    color: AppColors.inkSoft,
                  ),
                ),
              ],
            ),
          ),
          actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
          actions: [
            SizedBox(
              width: double.infinity,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FilledButton(
                    onPressed: () => Navigator.of(dialogContext).pop('letGo'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.mint,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 44),
                    ),
                    child: const Text('这波收手，先不买'),
                  ),
                  const SizedBox(height: 6),
                  OutlinedButton(
                    onPressed: () => Navigator.of(dialogContext).pop('cooling'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.ink,
                      minimumSize: const Size(0, 42),
                      side: const BorderSide(color: AppColors.line),
                    ),
                    child: const Text('先放冷静清单，三天后再看'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop('spend'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.coralInk,
                      minimumSize: const Size(0, 38),
                    ),
                    child: const Text('还是想买，记上'),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
      if (!mounted || decision == null) return;

      if (decision == 'letGo') {
        await store.recordResistedUrge();
        await AppSounds.hold();
        if (!mounted) return;
        _toast('这波收手 算你赢 周末战绩里会记一笔');
        if (mounted) Navigator.of(context).pop(false);
        return;
      }

      if (decision == 'cooling') {
        final note = _noteController.text.trim();
        await store.addCoolingItem(
          name: note.isEmpty ? '一件想买的东西' : note,
          amount: value,
          category: _category,
          note: note,
        );
        await AppSounds.pop();
        if (!mounted) return;
        _toast('放进冷静清单了 三天后再决定 先别急着付钱');
        if (mounted) Navigator.of(context).pop(false);
        return;
      }

      if (decision != 'spend') return;
    }

    setState(() => _saving = true);
    try {
      await store.addRecord(
        type: _type,
        amount: value,
        category: _category,
        note: _noteController.text,
      );
      await AppSounds.play(_type == RecordType.income ? 'coin' : 'pop');
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _toast('没记上，再试一次');
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = categoriesFor(_type);
    final isExpense = _type == RecordType.expense;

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
                const Expanded(
                  child: Text(
                    '记一笔',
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
                  tooltip: '关闭',
                ),
              ],
            ),
            const Text(
              '记下来 才知道钱去哪了',
              style: TextStyle(fontSize: 12.5, color: AppColors.inkSoft),
            ),
            const SizedBox(height: 18),

            // 收入 / 支出切换
            LiquidGlass(
              padding: const EdgeInsets.all(4),
              borderRadius: BorderRadius.circular(24),
              tint: Colors.white,
              opacity: 0.34,
              blur: 14,
              shadowBlur: 14,
              gloss: 0.9,
              child: Row(
                children: [
                  Expanded(
                    child: _TypeOption(
                      label: '支出',
                      icon: Icons.arrow_upward_rounded,
                      selected: isExpense,
                      color: AppColors.coral,
                      onTap: () => _switchType(RecordType.expense),
                    ),
                  ),
                  Expanded(
                    child: _TypeOption(
                      label: '收入',
                      icon: Icons.arrow_downward_rounded,
                      selected: !isExpense,
                      color: AppColors.mint,
                      onTap: () => _switchType(RecordType.income),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // 金额
            const Text(
              '多少钱',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.inkSoft,
              ),
            ),
            TextField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [_MoneyInputFormatter()],
              cursorColor: AppColors.coral,
              style: const TextStyle(
                fontSize: 36,
                height: 1.25,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
              decoration: const InputDecoration(
                hintText: '0.00',
                hintStyle: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  color: AppColors.hint,
                ),
                prefixText: '¥ ',
                prefixStyle: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.inkSoft,
                ),
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 6),
              ),
              onChanged: (_) => setState(() {}),
            ),
            Container(height: 1, color: AppColors.line),
            const SizedBox(height: 18),

            // 分类
            Text(
              isExpense ? '花在哪了' : '钱从哪来',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.inkSoft,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final category in categories)
                  _CategoryChoice(
                    category: category,
                    selected: _category == category.name,
                    onTap: () => setState(() => _category = category.name),
                  ),
              ],
            ),
            const SizedBox(height: 18),

            // 备注
            TextField(
              controller: _noteController,
              maxLength: 30,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                hintText: '备注（可不填），比如：和同学买了奶茶',
                prefixIcon: Icon(Icons.edit_note_rounded, size: 20),
                counterText: '',
              ),
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(
                  Icons.schedule_rounded,
                  size: 15,
                  color: AppColors.hint,
                ),
                const SizedBox(width: 5),
                Text(
                  '时间会自动记成现在 · ${dateTimeLabel(DateTime.now())}',
                  style: const TextStyle(fontSize: 11.5, color: AppColors.hint),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(isExpense ? '记下这笔支出' : '记下这笔收入'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeOption extends StatelessWidget {
  const _TypeOption({
    required this.label,
    required this.icon,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 46,
        decoration: BoxDecoration(
          color: selected ? color : Colors.transparent,
          borderRadius: BorderRadius.circular(19),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 17,
              color: selected ? Colors.white : AppColors.inkSoft,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: selected ? Colors.white : AppColors.inkSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryChoice extends StatelessWidget {
  const _CategoryChoice({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final SpendCategory category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? category.soft : AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? category.color : AppColors.line,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                category.icon,
                size: 16,
                color: selected ? category.color : AppColors.hint,
              ),
              const SizedBox(width: 5),
              Text(
                category.name,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: selected ? category.color : AppColors.inkSoft,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 只允许输入整数或两位小数，最多 7 位整数。
class _MoneyInputFormatter extends TextInputFormatter {
  static final RegExp _pattern = RegExp(r'^\d{0,7}(\.\d{0,2})?$');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) return newValue;
    return _pattern.hasMatch(newValue.text) ? newValue : oldValue;
  }
}
