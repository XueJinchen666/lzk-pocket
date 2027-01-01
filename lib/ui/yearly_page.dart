import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../core/format.dart';
import '../core/theme.dart';
import 'widgets/soft_card.dart';

/// 年度账单：一年的收支、每月支出柱状图、花钱最多的分类。
class YearlyPage extends StatefulWidget {
  YearlyPage({super.key});

  @override
  State<YearlyPage> createState() => _YearlyPageState();
}

class _YearlyPageState extends State<YearlyPage> {
  late int _year;

  @override
  void initState() {
    super.initState();
    _year = DateTime.now().year;
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final all = store.records;
    final records = all.where((r) => r.createdAt.year == _year).toList();
    final years = <int>{DateTime.now().year, ...all.map((r) => r.createdAt.year)}.toList()..sort();
    final index = years.indexOf(_year);
    final income = records.where((r) => r.isIncome).fold<double>(0, (s, r) => s + r.amount);
    final expense = records.where((r) => !r.isIncome).fold<double>(0, (s, r) => s + r.amount);
    final days = records.map((r) => '${r.createdAt.month}-${r.createdAt.day}').toSet().length;

    final monthlyExpense = List<double>.filled(12, 0);
    for (final r in records) {
      if (!r.isIncome) monthlyExpense[r.createdAt.month - 1] += r.amount;
    }
    final maxMonth = monthlyExpense.fold<double>(0, math.max);

    final categoryTotals = <String, double>{};
    for (final r in records.where((r) => !r.isIncome)) {
      categoryTotals[r.category] = (categoryTotals[r.category] ?? 0) + r.amount;
    }
    final topCategories = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final top = topCategories.take(5).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text('年度账单'),
        actions: [
          IconButton(
            tooltip: '上一年',
            onPressed: index > 0 ? () => setState(() => _year = years[index - 1]) : null,
            icon: Icon(Icons.chevron_left_rounded),
          ),
          Center(
            child: Text(
              '$_year 年',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.ink),
            ),
          ),
          IconButton(
            tooltip: '下一年',
            onPressed: index < years.length - 1
                ? () => setState(() => _year = years[index + 1])
                : null,
            icon: Icon(Icons.chevron_right_rounded),
          ),
          SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(20, 8, 20, 30 + MediaQuery.paddingOf(context).bottom),
        children: [
          Text(
            '这一年你记账 $days 天，一共记了 ${records.length} 笔。',
            style: TextStyle(fontSize: 13, color: AppColors.hint, height: 1.6),
          ),
          SizedBox(height: 14),
          SoftCard(
            color: AppColors.primarySoft,
            padding: EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$_year 年结余', style: TextStyle(fontSize: 13, color: AppColors.inkSoft)),
                SizedBox(height: 6),
                Text(
                  yuan(income - expense),
                  style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700, color: AppColors.ink),
                ),
                SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(child: _MoneyColumn(label: '总收入', value: yuan(income), color: AppColors.green)),
                    Expanded(child: _MoneyColumn(label: '总支出', value: yuan(expense), color: AppColors.red)),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(height: 24),
          Text('每月支出', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.ink)),
          SizedBox(height: 10),
          SoftCard(
            padding: EdgeInsets.fromLTRB(14, 18, 14, 12),
            child: Column(
              children: [
                SizedBox(
                  height: 130,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var i = 0; i < 12; i++)
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: 3),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Expanded(
                                  child: Align(
                                    alignment: Alignment.bottomCenter,
                                    child: Container(
                                      height: maxMonth <= 0
                                          ? 2
                                          : math.max(2, monthlyExpense[i] / maxMonth * 78),
                                      decoration: BoxDecoration(
                                        color: monthlyExpense[i] > 0 ? AppColors.primary : AppColors.line,
                                        borderRadius: BorderRadius.circular(5),
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(height: 6),
                                Text(
                                  '${i + 1}',
                                  style: TextStyle(fontSize: 10, color: AppColors.hint),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text('单位：元 · 数字是月份', style: TextStyle(fontSize: 11, color: AppColors.hint)),
                ),
              ],
            ),
          ),
          SizedBox(height: 24),
          Text('花钱最多的分类', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.ink)),
          SizedBox(height: 10),
          if (top.isEmpty)
            SoftCard(
              child: Text(
                '这一年还没有支出记录。',
                style: TextStyle(fontSize: 13, color: AppColors.inkSoft),
              ),
            )
          else
            SoftCard(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Column(
                children: [
                  for (var i = 0; i < top.length; i++)
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 11),
                      child: Row(
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: i == 0 ? AppColors.primary : AppColors.surfaceAlt,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              '${i + 1}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: i == 0 ? Theme.of(context).colorScheme.onPrimary : AppColors.inkSoft,
                              ),
                            ),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              top[i].key,
                              style: TextStyle(fontSize: 14, color: AppColors.ink, fontWeight: FontWeight.w500),
                            ),
                          ),
                          Text(
                            '${expense <= 0 ? '0%' : percent(top[i].value / expense)} · ${yuan(top[i].value)}',
                            style: TextStyle(fontSize: 12.5, color: AppColors.inkSoft),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _MoneyColumn extends StatelessWidget {
  _MoneyColumn({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: AppColors.inkSoft)),
        SizedBox(height: 3),
        Text(value, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: color)),
      ],
    );
  }
}
