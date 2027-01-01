import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../data/store.dart';
import 'album_page.dart';
import 'appearance_page.dart';
import 'backup_page.dart';
import 'categories_page.dart';
import 'footprint_page.dart';
import 'ledger_page.dart';
import 'profile_page.dart';
import 'recurring_page.dart';
import 'security_page.dart';
import 'trash_page.dart';
import 'yearly_page.dart';
import 'widgets/common.dart';
import 'widgets/soft_card.dart';
import 'widgets/user_avatar.dart';

/// 「我的」页：个人资料、可开关的四张卡片，以及账本工具和回忆入口。
class MePage extends StatelessWidget {
  MePage({super.key});

  void _push(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final settings = store.settings;
    final name = settings.displayName.trim();
    final signature = settings.signature.trim();
    final hasCards = settings.showCardOverview ||
        settings.showCardFootprint ||
        settings.showCardGoal ||
        settings.showCardTopCategory;
    final themeLabel = switch (settings.themeMode) {
      'dark' => '深色',
      'system' => '跟随系统',
      _ => '浅色',
    };
    return SingleChildScrollView(
      padding: EdgeInsets.only(bottom: 120),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PageHeader(title: '我的'),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: SoftCard(
                onTap: () => _push(context, ProfileEditPage()),
                radius: 24,
                padding: EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 24,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: 92),
                  child: Row(
                    children: [
                      UserAvatar(avatarBase64: settings.avatarBase64, size: 84),
                      SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              name.isEmpty ? '未设置名字' : name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink,
                                height: 1.2,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              signature.isEmpty
                                  ? '点击编辑名字、头像和签名'
                                  : '“$signature”',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.hint,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 8),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.hint,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (hasCards) ...[
              Padding(
                padding: EdgeInsets.fromLTRB(24, 26, 24, 10),
                child: Text(
                  '我的卡片',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ),
              if (settings.showCardOverview)
                Padding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: _OverviewCard(store: store),
                ),
              if (settings.showCardFootprint)
                Padding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: _FootprintCard(store: store),
                ),
              if (settings.showCardGoal)
                Padding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: _GoalCard(store: store),
                ),
              if (settings.showCardTopCategory)
                Padding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: _TopCategoryCard(store: store),
                ),
            ],
            _GroupTitle('账本与工具'),
            _MenuGroup(
              children: [
                _MenuRow(
                  icon: Icons.dark_mode_outlined,
                  title: '外观与显示',
                  subtitle: '深色模式、主题颜色、字体和金额隐私遮罩',
                  value: themeLabel,
                  onTap: () => _push(context, AppearancePage()),
                ),
                _MenuRow(
                  icon: Icons.menu_book_outlined,
                  title: '账本管理',
                  subtitle: '分开记不同账本，记录和目标互不影响',
                  value: store.currentBookName,
                  onTap: () => _push(context, LedgerPage()),
                ),
                _MenuRow(
                  icon: Icons.category_outlined,
                  title: '分类管理',
                  subtitle: '添加或删除自己的收支分类',
                  value: '${store.customCategories.length} 个',
                  onTap: () => _push(context, CategoriesPage()),
                ),
                _MenuRow(
                  icon: Icons.event_repeat_rounded,
                  title: '周期记账',
                  subtitle: '房租、话费、会员订阅到期自动记一笔',
                  value: '${store.recurringRules.length} 条',
                  onTap: () => _push(context, RecurringPage()),
                ),
                _MenuRow(
                  icon: Icons.backup_outlined,
                  title: '备份与恢复',
                  subtitle: '手动导出本地备份，换手机时再恢复',
                  value: 'JSON',
                  onTap: () => _push(context, BackupPage()),
                ),
              ],
            ),
            _GroupTitle('记录与回忆'),
            _MenuGroup(
              children: [
                _MenuRow(
                  icon: Icons.route_outlined,
                  title: '记账足迹',
                  subtitle: '看看今年哪几天、哪几个月记过账',
                  value: '按年回看',
                  onTap: () => _push(context, FootprintPage()),
                ),
                _MenuRow(
                  icon: Icons.calendar_month_outlined,
                  title: '年度账单',
                  subtitle: '这一年的总收入、总支出和花钱最多的分类',
                  value: '按年汇总',
                  onTap: () => _push(context, YearlyPage()),
                ),
                _MenuRow(
                  icon: Icons.delete_outline_rounded,
                  title: '最近删除',
                  subtitle: '删掉的流水保留 30 天，可以恢复',
                  value: '${store.trashRecords.length} 条',
                  onTap: () => _push(context, TrashPage()),
                ),
              ],
            ),
            _GroupTitle('个人与安全'),
            _MenuGroup(
              children: [
                _MenuRow(
                  icon: Icons.lock_outline_rounded,
                  title: '登录密码',
                  subtitle: '打开 App 需要输入；修改时需验证旧密码',
                  value: settings.passwordHash.isEmpty ? '未设置' : '已设置',
                  onTap: () => _push(context, SecurityPage()),
                ),
                _MenuRow(
                  icon: Icons.photo_library_outlined,
                  title: 'App 相册',
                  subtitle: '管理保存在这个 App 里的图片',
                  value: '${store.photos.length} 张',
                  onTap: () => _push(context, AlbumPage()),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupTitle extends StatelessWidget {
  _GroupTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 26, 24, 10),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
      ),
    );
  }
}

class _MenuGroup extends StatelessWidget {
  _MenuGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20),
      child: SoftCard(
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              children[i],
              if (i != children.length - 1) Divider(height: 1, indent: 46),
            ],
          ],
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  _MenuRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.value,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.ink.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 19, color: AppColors.ink),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.ink,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 11.5, color: AppColors.hint),
                  ),
                ],
              ),
            ),
            if (value != null) ...[
              SizedBox(width: 8),
              Text(value!, style: TextStyle(fontSize: 12.5, color: AppColors.inkSoft)),
            ],
            SizedBox(width: 2),
            Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.hint),
          ],
        ),
      ),
    );
  }
}

class _CardHeader extends StatelessWidget {
  _CardHeader({required this.icon, required this.title, this.trailing});

  final IconData icon;
  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 17, color: AppColors.primary),
        SizedBox(width: 7),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.inkSoft,
            ),
          ),
        ),
        if (trailing != null)
          Text(trailing!, style: TextStyle(fontSize: 11.5, color: AppColors.hint)),
      ],
    );
  }
}

class _OverviewCard extends StatelessWidget {
  _OverviewCard({required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final balance = store.monthIncome - store.monthExpense;
    return SoftCard(
      padding: EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardHeader(
            icon: Icons.account_balance_wallet_outlined,
            title: '本月收支',
            trailing: '${now.year} 年 ${now.month} 月',
          ),
          SizedBox(height: 14),
          Text(
            yuan(balance),
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
              height: 1.1,
            ),
          ),
          SizedBox(height: 4),
          Text('本月结余', style: TextStyle(fontSize: 11.5, color: AppColors.hint)),
          SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _MiniValue(
                  label: '收入',
                  value: yuan(store.monthIncome),
                  color: AppColors.green,
                ),
              ),
              Expanded(
                child: _MiniValue(
                  label: '支出',
                  value: yuan(store.monthExpense),
                  color: AppColors.red,
                ),
              ),
              Expanded(
                child: _MiniValue(
                  label: '存钱率',
                  value: percent(store.monthSavingsRate),
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniValue extends StatelessWidget {
  _MiniValue({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 11.5, color: AppColors.hint)),
        SizedBox(height: 3),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: color),
        ),
      ],
    );
  }
}

class _FootprintCard extends StatelessWidget {
  _FootprintCard({required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final records = store.records;
    final yearRecords =
        records.where((r) => r.createdAt.year == now.year).toList();
    final days = yearRecords
        .map((r) => '${r.createdAt.month}-${r.createdAt.day}')
        .toSet()
        .length;
    final today = DateTime(now.year, now.month, now.day);
    final week = List.generate(7, (i) => today.subtract(Duration(days: 6 - i)));
    const labels = ['一', '二', '三', '四', '五', '六', '日'];
    return SoftCard(
      padding: EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardHeader(
            icon: Icons.route_outlined,
            title: '记账足迹',
            trailing: '${now.year} 年',
          ),
          SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _MiniValue(
                  label: '连续记账',
                  value: '${store.currentStreak} 天',
                  color: AppColors.ink,
                ),
              ),
              Expanded(
                child: _MiniValue(
                  label: '今年记账',
                  value: '$days 天',
                  color: AppColors.ink,
                ),
              ),
              Expanded(
                child: _MiniValue(
                  label: '今年笔数',
                  value: '${yearRecords.length} 笔',
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
          SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final day in week)
                Column(
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: records.any((r) {
                              final d = r.createdAt;
                              return d.year == day.year && d.month == day.month && d.day == day.day;
                            })
                            ? AppColors.primary
                            : AppColors.surfaceAlt,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.check_rounded,
                        size: 14,
                        color: records.any((r) {
                              final d = r.createdAt;
                              return d.year == day.year && d.month == day.month && d.day == day.day;
                            })
                            ? Theme.of(context).colorScheme.onPrimary
                            : AppColors.hint,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(labels[day.weekday - 1], style: TextStyle(fontSize: 10.5, color: AppColors.hint)),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GoalCard extends StatelessWidget {
  _GoalCard({required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    final goals = store.activeGoals;
    return SoftCard(
      padding: EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardHeader(
            icon: Icons.savings_outlined,
            title: '存钱目标',
            trailing: goals.isEmpty ? null : '${goals.length} 个进行中',
          ),
          SizedBox(height: 14),
          if (goals.isEmpty)
            Text(
              '还没有进行中的目标，想买什么就先定一个吧。',
              style: TextStyle(fontSize: 13, color: AppColors.inkSoft, height: 1.5),
            )
          else ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    goals.first.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.ink),
                  ),
                ),
                Text(
                  percent(goals.first.progress),
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.primary),
                ),
              ],
            ),
            SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: goals.first.progress.clamp(0.0, 1.0),
                minHeight: 8,
                backgroundColor: AppColors.surfaceAlt,
                color: AppColors.primary,
              ),
            ),
            SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '已存 ${yuan(goals.first.savedAmount)}',
                    style: TextStyle(fontSize: 12, color: AppColors.inkSoft),
                  ),
                ),
                Text(
                  '还差 ${yuan(goals.first.remaining)}',
                  style: TextStyle(fontSize: 12, color: AppColors.hint),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _TopCategoryCard extends StatelessWidget {
  _TopCategoryCard({required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    final totals = store.monthExpenseByCategory;
    final sorted = totals.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final totalExpense = store.monthExpense;
    final top = sorted.isEmpty ? null : sorted.first;
    return SoftCard(
      padding: EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardHeader(icon: Icons.pie_chart_outline_rounded, title: '本月花得最多'),
          SizedBox(height: 14),
          if (top == null)
            Text(
              '这个月还没有支出记录。',
              style: TextStyle(fontSize: 13, color: AppColors.inkSoft),
            )
          else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Text(
                    top.key,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.ink),
                  ),
                ),
                Text(
                  yuan(top.value),
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.ink),
                ),
              ],
            ),
            SizedBox(height: 8),
            Text(
              totalExpense <= 0
                  ? '本月支出还没有开始'
                  : '占本月支出的 ${percent(top.value / totalExpense)}',
              style: TextStyle(fontSize: 12.5, color: AppColors.hint),
            ),
          ],
        ],
      ),
    );
  }
}
