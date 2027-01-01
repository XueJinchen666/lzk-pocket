import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app_scope.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/catalog.dart';
import '../../data/models.dart';
import 'common.dart';
import 'dialogs.dart';

/// 记一笔弹窗：收入/支出、金额、分类、备注，时间自动记录。
Future<bool?> showAddRecordSheet(BuildContext context) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const _AddRecordSheet(),
  );
}

class _MoneyInputFormatter extends TextInputFormatter {
  static final _pattern = RegExp(r'^\d{0,9}(\.\d{0,2})?$');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) return newValue;
    if (!_pattern.hasMatch(newValue.text)) return oldValue;
    return newValue;
  }
}

class _AddRecordSheet extends StatefulWidget {
  const _AddRecordSheet();

  @override
  State<_AddRecordSheet> createState() => _AddRecordSheetState();
}

class _AddRecordSheetState extends State<_AddRecordSheet> {
  RecordType _type = RecordType.expense;
  late String _category = expenseCategories.first.label;
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  String? _error;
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
      _category = categoriesFor(type).first.label;
      _error = null;
    });
  }

  Future<void> _submit() async {
    if (_saving) return;
    final store = AppScope.of(context);
    final value = double.tryParse(_amountController.text.trim());
    if (value == null || !value.isFinite || value <= 0) {
      setState(() => _error = '请输入大于 0 的金额');
      return;
    }
    if (value > 9999999) {
      setState(() => _error = '金额太大了，请检查一下');
      return;
    }
    setState(() {
      _error = null;
      _saving = true;
    });

    // 大额支出先温和确认一次，不拦着用户，也不评判。
    if (_type == RecordType.expense &&
        value >= store.settings.largeExpenseThreshold) {
      if (!mounted) return;
      final ok = await showConfirmDialog(
        context,
        title: '这笔支出金额较大',
        message:
            '金额 ${yuan(value)}，超过了你设置的提醒线（${yuan(store.settings.largeExpenseThreshold)}）。请确认金额没有输错，再决定是否记下。',
        cancelLabel: '先检查一下',
        confirmLabel: '确认记下',
      );
      if (!ok) {
        if (mounted) setState(() => _saving = false);
        return;
      }
    }
    if (!mounted) return;
    await store.addRecord(
      type: _type,
      amount: value,
      category: _category,
      note: _noteController.text.trim(),
    );
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final categories = categoriesFor(_type);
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
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '记一笔',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '记下来，才知道钱去了哪里',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.inkSoft,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: '关闭',
                  onPressed: () => Navigator.of(context).pop(false),
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppColors.inkSoft,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _TypeToggle(value: _type, onChanged: _switchType),
            const SizedBox(height: 22),
            const Text(
              '金额',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.inkSoft,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _amountController,
              autofocus: false,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [_MoneyInputFormatter()],
              style: const TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
              decoration: InputDecoration(
                prefixText: '¥ ',
                prefixStyle: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
                hintText: '0.00',
                errorText: _error,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
              ),
            ),
            const SizedBox(height: 22),
            Text(
              _type == RecordType.expense ? '花在哪里' : '收入来源',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.inkSoft,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in categories)
                  _CategoryChip(
                    category: c,
                    selected: c.label == _category,
                    onTap: () => setState(() => _category = c.label),
                  ),
              ],
            ),
            const SizedBox(height: 22),
            TextField(
              controller: _noteController,
              maxLength: 60,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                hintText: '备注（可不填），例如：午饭、超市采购',
                prefixIcon: Icon(Icons.edit_note_rounded, size: 21),
                counterText: '',
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.schedule_rounded,
                  size: 16,
                  color: AppColors.hint,
                ),
                const SizedBox(width: 6),
                Text(
                  '时间会自动记为现在 · ${dateTimeLabel(DateTime.now())}',
                  style: const TextStyle(fontSize: 12, color: AppColors.hint),
                ),
              ],
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _saving ? null : _submit,
              child: Text(_type == RecordType.expense ? '记下这笔支出' : '记下这笔收入'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeToggle extends StatelessWidget {
  const _TypeToggle({required this.value, required this.onChanged});

  final RecordType value;
  final ValueChanged<RecordType> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 46,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          _option(RecordType.expense, '支出', Icons.arrow_upward_rounded),
          _option(RecordType.income, '收入', Icons.arrow_downward_rounded),
        ],
      ),
    );
  }

  Widget _option(RecordType type, String label, IconData icon) {
    final selected = value == type;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(type),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          decoration: BoxDecoration(
            color: selected ? AppColors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
            border: selected ? Border.all(color: AppColors.line) : null,
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected
                    ? (type == RecordType.expense
                          ? AppColors.red
                          : AppColors.primary)
                    : AppColors.hint,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  color: selected ? AppColors.ink : AppColors.inkSoft,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final SpendCategory category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? category.soft : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? category.color.withValues(alpha: 0.7)
                : AppColors.line,
            width: selected ? 1.2 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              category.icon,
              size: 17,
              color: selected ? category.color : AppColors.inkSoft,
            ),
            const SizedBox(width: 6),
            Text(
              category.label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                color: selected ? AppColors.ink : AppColors.inkSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
