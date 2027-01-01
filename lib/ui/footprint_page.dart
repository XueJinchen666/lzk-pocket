import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../core/format.dart';
import '../core/logic.dart';
import '../core/theme.dart';
import '../data/models.dart';
import 'widgets/soft_card.dart';

/// 记账足迹：按年回看哪天记过账、哪个月记得最多。
class FootprintPage extends StatefulWidget {
  FootprintPage({super.key});

  @override
  State<FootprintPage> createState() => _FootprintPageState();
}

class _FootprintPageState extends State<FootprintPage> {
  late int _year;

  @override
  void initState() {
    super.initState();
    _year = DateTime.now().year;
  }

  String _key(DateTime date) => '${date.year}-${date.month}-${date.day}';

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final all = store.records;
    final records = all.where((r) => r.createdAt.year == _year).toList();
    final days = records.map((r) => _key(r.createdAt)).toSet().length;
    final years = <int>{DateTime.now().year, ...all.map((r) => r.createdAt.year)}.toList()
      ..sort();
    final index = years.indexOf(_year);

    return Scaffold(
      appBar: AppBar(
        title: Text('记账足迹'),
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
            '每一天记下的一笔，都是你认真生活过的证据。',
            style: TextStyle(fontSize: 13, color: AppColors.hint, height: 1.6),
          ),
          SizedBox(height: 14),
          SoftCard(
            padding: EdgeInsets.all(20),
            child: Row(
              children: [
                _Stat(label: '记账天数', value: '$days 天', icon: Icons.route_outlined),
                _Stat(
                  label: '连续记账',
                  value: _year == DateTime.now().year ? '${streakDays(all)} 天' : '—',
                  icon: Icons.local_fire_department_outlined,
                ),
                _Stat(label: '一共记了', value: '${records.length} 笔', icon: Icons.edit_note_rounded),
              ],
            ),
          ),
          SizedBox(height: 24),
          Text('每月足迹', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.ink)),
          SizedBox(height: 10),
          SoftCard(
            child: GridView.builder(
              shrinkWrap: true,
              physics: NeverScrollableScrollPhysics(),
              itemCount: 12,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                mainAxisExtent: 92,
              ),
              itemBuilder: (_, i) {
                final month = i + 1;
                final list = records.where((r) => r.createdAt.month == month).toList();
                final count = list.map((r) => _key(r.createdAt)).toSet().length;
                final expense = list.where((r) => !r.isIncome).fold<double>(0, (s, r) => s + r.amount);
                final active = count > 0;
                return Container(
                  padding: EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: active ? AppColors.primarySoft : AppColors.surfaceAlt,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$month 月',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: active ? AppColors.primary : AppColors.inkSoft,
                        ),
                      ),
                      Spacer(),
                      Text(
                        active ? '$count 天' : '没有记账',
                        style: TextStyle(fontSize: 12, color: AppColors.ink),
                      ),
                      SizedBox(height: 2),
                      Text(
                        active ? '支出 ${yuan(expense)}' : '—',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, color: AppColors.hint),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          SizedBox(height: 24),
          Text('每月明细', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.ink)),
          SizedBox(height: 10),
          SoftCard(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Column(
              children: [
                for (var m = 12; m >= 1; m--)
                  _MonthRow(
                    month: m,
                    records: records.where((r) => r.createdAt.month == m).toList(),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  _Stat({required this.label, required this.value, required this.icon});

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          SizedBox(height: 7),
          Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.ink)),
          SizedBox(height: 3),
          Text(label, style: TextStyle(fontSize: 11, color: AppColors.hint)),
        ],
      ),
    );
  }
}

class _MonthRow extends StatelessWidget {
  _MonthRow({required this.month, required this.records});

  final int month;
  final List<MoneyRecord> records;

  @override
  Widget build(BuildContext context) {
    final days = records.map((r) => r.createdAt.day).toSet().length;
    final income = records.where((r) => r.isIncome).fold<double>(0, (s, r) => s + r.amount);
    final expense = records.where((r) => !r.isIncome).fold<double>(0, (s, r) => s + r.amount);
    return Container(
      padding: EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.line, width: 1)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 46,
            child: Text('$month 月', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.ink)),
          ),
          Expanded(
            child: Text(
              records.isEmpty ? '这个月还没有记账' : '$days 天 · ${records.length} 笔',
              style: TextStyle(fontSize: 12, color: AppColors.hint),
            ),
          ),
          if (records.isNotEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('收 ${yuan(income)}', style: TextStyle(fontSize: 11.5, color: AppColors.green)),
                SizedBox(height: 2),
                Text('支 ${yuan(expense)}', style: TextStyle(fontSize: 11.5, color: AppColors.inkSoft)),
              ],
            ),
        ],
      ),
    );
  }
}
