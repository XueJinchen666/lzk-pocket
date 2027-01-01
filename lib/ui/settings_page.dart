import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import '../app_info.dart';
import '../app_scope.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../core/widget_snapshot.dart';
import '../data/catalog.dart';
import '../services/app_notifications.dart';
import '../services/links.dart';
import '../services/update_models.dart';
import '../services/update_service.dart';
import 'album_page.dart';
import 'appearance_page.dart';
import 'feedback_page.dart';
import 'profile_page.dart';
import 'security_page.dart';
import 'widgets/dialogs.dart';
import 'widgets/soft_card.dart';

/// 手动/自动检查更新共用的弹窗入口。
Future<void> showUpdateDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _UpdateDialog(),
  );
}

/// 设置：预算、提醒、更新和数据管理。
class SettingsPage extends StatelessWidget {
  SettingsPage({super.key});

  Future<void> _editBudget(BuildContext context) async {
    final store = AppScope.of(context);
    final result = await showBudgetEditor(
      context,
      initialCategory: store.settings.budgetCategory,
      initialAmount: store.settings.weeklyBudget,
      categories: expenseCategories.map((c) => c.label).toList(),
    );
    if (result == null || !context.mounted) return;
    await store.updateSettings(
      store.settings.copyWith(
        weeklyBudget: result.amount,
        budgetCategory: result.category,
      ),
    );
  }

  Future<void> _editThreshold(BuildContext context) async {
    final store = AppScope.of(context);
    final value = await showAmountSettingDialog(
      context,
      title: '大额支出提醒线',
      helper: '单笔支出达到这个金额时，记账前会再向你确认一次。',
      initial: store.settings.largeExpenseThreshold,
      min: 10,
      max: 100000,
    );
    if (value == null || !context.mounted) return;
    await store.updateSettings(
      store.settings.copyWith(largeExpenseThreshold: value),
    );
  }

  Future<void> _editRepository(BuildContext context) async {
    final store = AppScope.of(context);
    final current = store.settings.updateUrl.trim().isEmpty
        ? AppInfo.defaultUpdateUrl
        : store.settings.updateUrl.trim();
    final value = await showDialog<String>(
      context: context,
      builder: (_) => _RepositoryDialog(initial: current),
    );
    if (value == null || !context.mounted) return;
    final normalized = value.trim();
    await store.updateSettings(
      store.settings.copyWith(
        updateUrl: normalized == AppInfo.defaultUpdateUrl ? '' : normalized,
      ),
    );
  }

  Future<void> _checkUpdate(BuildContext context) async {
    await showUpdateDialog(context);
  }

  Future<void> _clearAll(BuildContext context) async {
    final store = AppScope.of(context);
    final ok = await showConfirmDialog(
      context,
      title: '清空所有数据？',
      message: '所有流水、存钱目标和设置都会被删除，而且找不回来。确定要从头开始吗？',
      cancelLabel: '取消',
      confirmLabel: '全部清空',
      danger: true,
    );
    if (!ok || !context.mounted) return;
    await store.clearAllData();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('数据已清空')));
  }

  String _notifySummary(int daily, int record, int minutes) {
    if (daily > 0 && record > 0) return '全部开启';
    if (daily > 0) return '每天 ${_timeLabel(minutes)}';
    if (record > 0) return '每笔开启';
    return '未开启';
  }

  String _timeLabel(int minutes) {
    final h = (minutes ~/ 60).toString().padLeft(2, '0');
    final m = (minutes % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }

  Future<void> _openNotifySheet(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => const _NotifySheet(),
    );
  }

  Future<void> _openUpdateSheet(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final store = AppScope.of(ctx);
          final settings = store.settings;
          final repo =
              settings.updateUrl.trim().isEmpty ? '已内置' : '已自定义';
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '软件更新',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    '需要时来点一下，或者让它每次打开时悄悄帮你看看',
                    style: TextStyle(fontSize: 12.5, color: AppColors.hint),
                  ),
                  SizedBox(height: 10),
                  _SettingRow(
                    icon: Icons.system_update_alt_rounded,
                    iconColor: AppColors.primary,
                    title: '检查更新',
                    subtitle: '查找并安装新版 APK',
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _checkUpdate(context);
                    },
                  ),
                  Divider(height: 1, indent: 46),
                  _SwitchSettingRow(
                    icon: Icons.sync_rounded,
                    iconColor: AppColors.primary,
                    title: '自动检查更新',
                    subtitle: '每次打开时在后台检查，可随时关闭',
                    value: settings.autoCheckUpdate,
                    onChanged: (on) async {
                      await store.updateSettings(
                        store.settings.copyWith(autoCheckUpdate: on),
                      );
                      setSheet(() {});
                    },
                  ),
                  Divider(height: 1, indent: 46),
                  _SettingRow(
                    icon: Icons.link_rounded,
                    iconColor: AppColors.inkSoft,
                    title: '更新仓库',
                    subtitle: '默认使用内置的 GitHub 仓库',
                    value: repo,
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _editRepository(context);
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _pickWidgetStyle(BuildContext context) async {
    final store = AppScope.of(context);
    final current = store.settings.desktopWidgetStyle;
    final picked = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _WidgetStyleSheet(current: current),
    );
    if (picked == null || !context.mounted) return;
    await store.updateSettings(
      store.settings.copyWith(desktopWidgetStyle: picked),
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('桌面卡片已换成「${widgetStyleNames[picked]}」')),
    );
  }

  Future<void> _openFeedback(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => FeedbackPage()),
    );
  }

  void _showDataInfo(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('数据保存在哪里'),
        content: Text(
          '流水、存钱目标和设置都保存在这台手机上的 Hive 数据库里，不需要登录，也不会上传到任何服务器。\n\n删除 App 或清除应用数据后，记录无法恢复。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text('知道了'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final settings = store.settings;
    final themeLabel = switch (settings.themeMode) {
      'dark' => '深色',
      'system' => '跟随系统',
      _ => '浅色',
    };

    return Scaffold(
      appBar: AppBar(title: Text('设置')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          20,
          8,
          20,
          28 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          _GroupTitle('预算与提醒'),
          SoftCard(
            padding: EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            child: Column(
              children: [
                _SettingRow(
                  icon: Icons.local_cafe_outlined,
                  iconColor: AppColors.amber,
                  title: '每周预算',
                  subtitle: '只统计“${settings.budgetCategory}”这一类的支出',
                  value: yuan(settings.weeklyBudget),
                  onTap: () => _editBudget(context),
                ),
                Divider(height: 1, indent: 46),
                _SettingRow(
                  icon: Icons.notifications_none_rounded,
                  iconColor: AppColors.orange,
                  title: '大额支出提醒',
                  subtitle: '单笔支出达到这个数时，先确认一次',
                  value: yuan(settings.largeExpenseThreshold),
                  onTap: () => _editThreshold(context),
                ),
              ],
            ),
          ),
          _GroupTitle('桌面与显示'),
          SoftCard(
            padding: EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            child: Column(
              children: [
                _SettingRow(
                  icon: Icons.widgets_outlined,
                  iconColor: AppColors.primary,
                  title: '桌面卡片',
                  subtitle: '把余额、月报、目标或预算放到手机桌面',
                  value: widgetStyleNames[settings.desktopWidgetStyle],
                  onTap: () => _pickWidgetStyle(context),
                ),
                Divider(height: 1, indent: 46),
                _SettingRow(
                  icon: Icons.dark_mode_outlined,
                  iconColor: AppColors.ink,
                  title: '外观与显示',
                  subtitle: '深色模式、主题颜色、字体和金额隐私遮罩',
                  value: themeLabel,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => AppearancePage()),
                  ),
                ),
              ],
            ),
          ),
          _GroupTitle('记账通知'),
          SoftCard(
            padding: EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            child: _SettingRow(
              icon: Icons.notifications_none_rounded,
              iconColor: AppColors.orange,
              title: '记账通知',
              subtitle: '每日收支提醒、每笔记账提醒和提醒时间',
              value: _notifySummary(
                settings.dailyNotifyEnabled ? 1 : 0,
                settings.recordNotifyEnabled ? 1 : 0,
                settings.dailyNotifyMinutes,
              ),
              onTap: () => _openNotifySheet(context),
            ),
          ),
          _GroupTitle('个人与安全'),
          SoftCard(
            padding: EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            child: Column(
              children: [
                _SettingRow(
                  icon: Icons.person_outline_rounded,
                  iconColor: AppColors.ink,
                  title: '我的资料',
                  subtitle: '设置头像和名字，首页会同步显示',
                  value: settings.displayName.isEmpty
                      ? '未设置'
                      : settings.displayName,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ProfileEditPage(),
                    ),
                  ),
                ),
                Divider(height: 1, indent: 46),
                _SettingRow(
                  icon: Icons.lock_outline_rounded,
                  iconColor: AppColors.ink,
                  title: '登录密码',
                  subtitle: '打开 App 需要输入；修改时需验证旧密码',
                  value: settings.passwordHash.isEmpty ? '未设置' : '已设置',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => SecurityPage(),
                    ),
                  ),
                ),
                Divider(height: 1, indent: 46),
                _SettingRow(
                  icon: Icons.photo_library_outlined,
                  iconColor: AppColors.ink,
                  title: 'App 相册',
                  subtitle: '管理保存在这个 App 里的图片',
                  value: '${store.photos.length} 张',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => AlbumPage()),
                  ),
                ),
              ],
            ),
          ),
          _GroupTitle('记账辅助'),
          SoftCard(
            padding: EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            child: Column(
              children: [
                _SwitchSettingRow(
                  icon: Icons.document_scanner_outlined,
                  iconColor: AppColors.ink,
                  title: '拍照识别金额',
                  subtitle: '拍小票或选图后，自动识别消费金额和备注',
                  value: settings.receiptScanEnabled,
                  onChanged: (on) => store.updateSettings(
                    store.settings.copyWith(receiptScanEnabled: on),
                  ),
                ),
                Divider(height: 1, indent: 46),
                _SwitchSettingRow(
                  icon: Icons.map_outlined,
                  iconColor: AppColors.ink,
                  title: '地图导航',
                  subtitle: '记账时可以写地点，记录详情里能打开地图',
                  value: settings.enableMap,
                  onChanged: (on) => store.updateSettings(
                    store.settings.copyWith(enableMap: on),
                  ),
                ),
              ],
            ),
          ),
          _GroupTitle('软件更新'),
          SoftCard(
            padding: EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            child: _SettingRow(
              icon: Icons.system_update_alt_rounded,
              iconColor: AppColors.primary,
              title: '软件更新',
              subtitle: '检查更新、自动检查和仓库地址',
              value: settings.autoCheckUpdate ? '自动检查' : '手动',
              onTap: () => _openUpdateSheet(context),
            ),
          ),
          _GroupTitle('帮助与反馈'),
          SoftCard(
            padding: EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            child: _SettingRow(
              icon: Icons.chat_bubble_outline_rounded,
              iconColor: AppColors.primary,
              title: '反馈与建议',
              subtitle: '遇到问题，或者希望加点什么，都可以告诉我们',
              onTap: () => _openFeedback(context),
            ),
          ),
          _GroupTitle('数据'),
          SoftCard(
            padding: EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            child: Column(
              children: [
                _SettingRow(
                  icon: Icons.phone_android_rounded,
                  iconColor: AppColors.inkSoft,
                  title: '数据保存在哪里',
                  subtitle: '只存在本机，卸载后不会保留',
                  value: '本地',
                  onTap: () => _showDataInfo(context),
                ),
                Divider(height: 1, indent: 46),
                _SettingRow(
                  icon: Icons.delete_outline_rounded,
                  iconColor: AppColors.red,
                  title: '清空所有数据',
                  subtitle: '流水、目标和设置都会删除',
                  titleColor: AppColors.red,
                  onTap: () => _clearAll(context),
                ),
              ],
            ),
          ),
          _GroupTitle('关于'),
          SoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(
                        Icons.savings_outlined,
                        color: AppColors.primary,
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '小金库',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            '简单、安静的本地记账本',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppColors.inkSoft,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceAlt,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        '本地优先',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.inkSoft,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 14),
                _InfoLine(
                  icon: Icons.info_outline_rounded,
                  text: '版本 ${AppInfo.versionLabel}',
                ),
                SizedBox(height: 6),
                _InfoLine(icon: Icons.layers_outlined, text: AppInfo.techStack),
                SizedBox(height: 6),
                _InfoLine(
                  icon: Icons.description_outlined,
                  text: '${AppInfo.license} License',
                ),
                SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => _showDataInfo(context),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.symmetric(horizontal: 0),
                    ),
                    child: Text('了解数据说明'),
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

class _GroupTitle extends StatelessWidget {
  _GroupTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(4, 18, 4, 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          color: AppColors.inkSoft,
        ),
      ),
    );
  }
}

class _SettingRow extends StatelessWidget {
  _SettingRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.value,
    this.titleColor,
    this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String? value;
  final Color? titleColor;
  final VoidCallback? onTap;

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
                color: iconColor.withValues(alpha: 0.11),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 19, color: iconColor),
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
                      color: titleColor ?? AppColors.ink,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppColors.hint,
                    ),
                  ),
                ],
              ),
            ),
            if (value != null) ...[
              SizedBox(width: 8),
              Text(
                value!,
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.inkSoft,
                ),
              ),
            ],
            if (onTap != null) ...[
              SizedBox(width: 2),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: AppColors.hint,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SwitchSettingRow extends StatelessWidget {
  _SwitchSettingRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 19, color: iconColor),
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
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeTrackColor: Theme.of(context).colorScheme.primary,
          ),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  _InfoLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 15, color: AppColors.hint),
        SizedBox(width: 7),
        Text(
          text,
          style: TextStyle(fontSize: 12.5, color: AppColors.inkSoft),
        ),
      ],
    );
  }
}

class _RepositoryDialog extends StatefulWidget {
  _RepositoryDialog({required this.initial});

  final String initial;

  @override
  State<_RepositoryDialog> createState() => _RepositoryDialogState();
}

class _RepositoryDialogState extends State<_RepositoryDialog> {
  late final TextEditingController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initial);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final parsed =
        parseGithubRepo(_controller.text) ??
        parseGithubRepo('https://github.com/${_controller.text.trim()}');
    if (parsed == null) {
      setState(() => _error = '请输入 GitHub 仓库地址，例如 owner/repo');
      return;
    }
    Navigator.of(context).pop('https://github.com/$parsed');
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('更新仓库'),
      content: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 320),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '填写 GitHub 仓库地址；默认使用内置仓库，也可以改成你自己的仓库。例如：\nhttps://github.com/你的用户名/lzk-pocket',
              style: TextStyle(
                fontSize: 13,
                height: 1.55,
                color: AppColors.inkSoft,
              ),
            ),
            SizedBox(height: 14),
            TextField(
              controller: _controller,
              autofocus: true,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                labelText: 'GitHub 仓库',
                hintText: 'https://github.com/用户名/仓库名',
                errorText: _error,
              ),
              onSubmitted: (_) => _save(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('取消'),
        ),
        TextButton(onPressed: _save, child: Text('保存')),
      ],
    );
  }
}

class _UpdateDialog extends StatefulWidget {
  _UpdateDialog();

  @override
  State<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<_UpdateDialog> {
  String _phase = 'checking';
  String _message = '正在检查新版本…';
  String _status = '';
  double _progress = 0;
  UpdateInfo? _info;
  bool _cancelled = false;
  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    _check();
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelled = true;
    super.dispose();
  }

  void _set(VoidCallback update) {
    if (_disposed || !mounted) return;
    setState(update);
  }

  String _repository() {
    final store = AppScope.of(context);
    final custom = store.settings.updateUrl.trim();
    return custom.isEmpty ? AppInfo.defaultUpdateUrl : custom;
  }

  Future<void> _check() async {
    _set(() {
      _phase = 'checking';
      _message = '正在检查新版本…';
    });
    try {
      final info = await UpdateService.check(_repository());
      if (!mounted) return;
      _set(() {
        _info = info;
        final hasNew = info != null && info.isNewerThanCurrent;
        _phase = hasNew ? 'available' : 'latest';
        _message = hasNew ? '发现新版本 ${info.version}' : '已经是最新版本';
      });
    } on UpdateException catch (error) {
      _set(() {
        _phase = 'error';
        _message = error.message;
      });
    } catch (_) {
      _set(() {
        _phase = 'error';
        _message = '检查更新失败，请检查网络后再试';
      });
    }
  }

  Future<void> _download() async {
    final info = _info;
    if (info == null) return;
    _set(() {
      _phase = 'downloading';
      _progress = 0;
      _status = '正在准备下载…';
      _cancelled = false;
    });
    try {
      final result = await UpdateService.download(
        info,
        onProgress: (progress) =>
            _set(() => _progress = progress.clamp(0.0, 1.0)),
        onStatus: (status) => _set(() => _status = status),
        isCancelled: () => _cancelled,
      );
      if (!mounted) return;
      await UpdateService.install(result.path);
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('已打开系统安装器，按提示完成安装')));
    } on UpdateException catch (error) {
      _set(() {
        _phase = 'error';
        _message = error.message;
      });
    } catch (_) {
      _set(() {
        _phase = 'error';
        _message = '下载或安装没有成功，请稍后重试';
      });
    }
  }

  void _openBrowser() {
    final info = _info;
    final url = info?.htmlUrl ?? '${_repository()}/releases/latest';
    AppLinks.openExternal(url);
  }

  @override
  Widget build(BuildContext context) {
    final info = _info;
    Widget content;
    if (_phase == 'checking') {
      content = Row(
        children: [
          SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.4),
          ),
          SizedBox(width: 14),
          Expanded(child: Text('正在检查新版本…')),
        ],
      );
    } else if (_phase == 'latest') {
      content = Row(
        children: [
          Icon(
            Icons.check_circle_outline_rounded,
            color: AppColors.primary,
            size: 26,
          ),
          SizedBox(width: 12),
          Expanded(child: Text('已经是最新版本')),
        ],
      );
    } else if (_phase == 'available' && info != null) {
      content = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '新版本 ${info.version}${info.sizeLabel.isEmpty ? '' : ' · ${info.sizeLabel}'}',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
          SizedBox(height: 8),
          Text(
            '修复已知问题',
            style: TextStyle(
              fontSize: 13,
              color: AppColors.inkSoft,
              height: 1.5,
            ),
          ),
          SizedBox(height: 12),
          Text(
            '下载完成后会打开系统安装器。',
            style: TextStyle(fontSize: 12, color: AppColors.hint),
          ),
        ],
      );
    } else if (_phase == 'downloading') {
      final percentText = '${(_progress * 100).round()}%';
      content = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _status,
            style: TextStyle(fontSize: 13, color: AppColors.inkSoft),
          ),
          SizedBox(height: 12),
          LinearProgressIndicator(
            value: _progress <= 0 ? null : _progress,
            minHeight: 7,
            backgroundColor: AppColors.surfaceAlt,
          ),
          SizedBox(height: 8),
          Text(
            percentText,
            style: TextStyle(fontSize: 12.5, color: AppColors.hint),
          ),
        ],
      );
    } else {
      content = Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.error_outline_rounded,
            color: AppColors.red,
            size: 24,
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              _message,
              style: TextStyle(
                fontSize: 14,
                color: AppColors.inkSoft,
                height: 1.5,
              ),
            ),
          ),
        ],
      );
    }

    return AlertDialog(
      title: Text('检查更新'),
      content: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 320),
        child: content,
      ),
      actions: switch (_phase) {
        'checking' => [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('关闭'),
          ),
        ],
        'available' => [
          TextButton(onPressed: _openBrowser, child: Text('浏览器打开')),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('暂不更新'),
          ),
          TextButton(onPressed: _download, child: Text('下载并安装')),
        ],
        'downloading' => [
          TextButton(
            onPressed: () {
              _cancelled = true;
              _set(() {
                _phase = 'error';
                _message = '已取消下载';
              });
            },
            child: Text('取消下载'),
          ),
        ],
        'error' => [
          TextButton(onPressed: _openBrowser, child: Text('浏览器打开')),
          TextButton(onPressed: _check, child: Text('重试')),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('关闭'),
          ),
        ],
        _ => [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('关闭'),
          ),
        ],
      },
    );
  }
}

/// 记账通知：每日收支提醒、每笔提醒和提醒时间。
class _NotifySheet extends StatelessWidget {
  const _NotifySheet();

  String _timeLabel(int minutes) {
    final h = (minutes ~/ 60).toString().padLeft(2, '0');
    final m = (minutes % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }

  Future<void> _toggle(
    BuildContext context, {
    bool? daily,
    bool? record,
  }) async {
    final store = AppScope.of(context);
    final settings = store.settings;
    final wantDaily = daily ?? settings.dailyNotifyEnabled;
    final wantRecord = record ?? settings.recordNotifyEnabled;
    if (!kIsWeb && (daily == true || record == true)) {
      final granted = await AppNotifications.requestPermission();
      if (!granted) {
        if (!context.mounted) return;
        await showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text('需要通知权限'),
            content: Text('请允许“小金库”发送通知，才能按时提醒你记账。'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text('暂不开启'),
              ),
              TextButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  AppNotifications.openSettings();
                },
                child: Text('去设置'),
              ),
            ],
          ),
        );
        return;
      }
    }
    if (!context.mounted) return;
    await store.updateSettings(
      store.settings.copyWith(
        dailyNotifyEnabled: wantDaily,
        recordNotifyEnabled: wantRecord,
      ),
    );
  }

  Future<void> _pickTime(BuildContext context) async {
    final store = AppScope.of(context);
    final current = store.settings.dailyNotifyMinutes;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
    );
    if (picked == null || !context.mounted) return;
    await store.updateSettings(
      store.settings.copyWith(
        dailyNotifyMinutes: picked.hour * 60 + picked.minute,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final settings = store.settings;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '记账通知',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            SizedBox(height: 4),
            Text(
              '让它在合适的时候，轻轻提醒你一下',
              style: TextStyle(fontSize: 12.5, color: AppColors.hint),
            ),
            SizedBox(height: 10),
            _SwitchSettingRow(
              icon: Icons.wb_sunny_outlined,
              iconColor: AppColors.orange,
              title: '每日收支提醒',
              subtitle: '每天提醒一次昨天的总收入和总支出',
              value: settings.dailyNotifyEnabled,
              onChanged: (on) => _toggle(context, daily: on),
            ),
            Divider(height: 1, indent: 46),
            _SwitchSettingRow(
              icon: Icons.edit_note_rounded,
              iconColor: AppColors.ink,
              title: '每笔记账提醒',
              subtitle: '记完一笔后，立刻提醒刚刚的收入或支出',
              value: settings.recordNotifyEnabled,
              onChanged: (on) => _toggle(context, record: on),
            ),
            Divider(height: 1, indent: 46),
            _SettingRow(
              icon: Icons.schedule_rounded,
              iconColor: AppColors.inkSoft,
              title: '每日提醒时间',
              subtitle: '只在打开“每日收支提醒”后生效',
              value: _timeLabel(settings.dailyNotifyMinutes),
              onTap: settings.dailyNotifyEnabled
                  ? () => _pickTime(context)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

/// 桌面小组件样式选择。
class _WidgetStyleSheet extends StatelessWidget {
  _WidgetStyleSheet({required this.current});

  final int current;

  static const _backgrounds = [
    Color(0xFF1C1D1F),
    Color(0xFFFFFFFF),
    Color(0xFF294D44),
    Color(0xFFF2E6D8),
  ];

  static const _foregrounds = [
    Color(0xFFF3EFE6),
    Color(0xFF1B1C1E),
    Color(0xFFF7F4EC),
    Color(0xFF2B2620),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '桌面卡片',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            SizedBox(height: 4),
            Text(
              '长按桌面空白处 → 添加小部件 → 小金库，选好后回这里挑样式',
              style: TextStyle(fontSize: 12.5, color: AppColors.hint),
            ),
            SizedBox(height: 14),
            for (var i = 0; i < widgetStyleNames.length; i++) ...[
              _styleOption(context, i),
              if (i < widgetStyleNames.length - 1) SizedBox(height: 8),
            ],
          ],
        ),
      ),
    );
  }

  Widget _styleOption(BuildContext context, int index) {
    final selected = current == index;
    final bg = _backgrounds[index];
    final fg = _foregrounds[index];
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Navigator.of(context).pop(index),
      child: Container(
        padding: EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? AppColors.primary : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 84,
              height: 54,
              padding: EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '小金库',
                    style: TextStyle(fontSize: 8, color: fg.withValues(alpha: 0.7)),
                  ),
                  Container(
                    width: 48,
                    height: 7,
                    decoration: BoxDecoration(
                      color: fg.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  Container(
                    width: 32,
                    height: 4,
                    decoration: BoxDecoration(
                      color: fg.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widgetStyleNames[index],
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    widgetStyleDescriptions[index],
                    style: TextStyle(fontSize: 11.5, color: AppColors.hint),
                  ),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.check_circle_rounded
                  : Icons.circle_outlined,
              size: 21,
              color: selected ? AppColors.primary : AppColors.hint,
            ),
          ],
        ),
      ),
    );
  }
}
