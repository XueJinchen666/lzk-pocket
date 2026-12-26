import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../app_info.dart';
import '../app_scope.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../services/links.dart';
import '../services/update_models.dart';
import '../services/update_service.dart';
import 'nav/dock_core.dart';
import 'nav/dock_lab_page.dart';
import 'widgets/common.dart';
import 'widgets/dialogs.dart';
import 'widgets/soft_card.dart';

/// 设置页。所有选项都只影响这台手机，不登录、不上传。
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final settings = store.settings;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
          tooltip: '返回',
        ),
        title: const Text(
          '设置',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 40),
        children: [
          const SectionHeader(title: '外观'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: SoftCard(
              padding: EdgeInsets.zero,
              child: _SettingRow(
                icon: Icons.view_week_outlined,
                iconColor: AppColors.lavenderInk,
                iconBackground: AppColors.lavenderSoft,
                title: '导航底栏',
                subtitle: '十种动态底栏，都可以试一试',
                value: dockStyleOf(settings.dockStyle).title,
                onTap: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => const DockLabPage())),
              ),
            ),
          ),
          const SectionHeader(title: '花钱提醒'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: SoftCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _SettingRow(
                    icon: Icons.icecream_outlined,
                    iconColor: AppColors.amberInk,
                    iconBackground: AppColors.amberSoft,
                    title: '每周零食预算',
                    subtitle: '只统计“零食饮品”，周一到周日',
                    value: yuan(settings.weeklyBudget),
                    onTap: () => _editBudget(context, settings.weeklyBudget),
                  ),
                  const Divider(height: 1, indent: 64),
                  _SettingRow(
                    icon: Icons.notifications_active_outlined,
                    iconColor: AppColors.coralInk,
                    iconBackground: AppColors.coralSoft,
                    title: '大额提醒线',
                    subtitle: '超过这条线的支出，会先拦你一下',
                    value: yuan(settings.largeExpenseThreshold),
                    onTap: () =>
                        _editThreshold(context, settings.largeExpenseThreshold),
                  ),
                ],
              ),
            ),
          ),
          const SectionHeader(title: '使用习惯'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: SoftCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _SwitchRow(
                    icon: Icons.lightbulb_outline_rounded,
                    iconColor: AppColors.blueInk,
                    iconBackground: AppColors.blueSoft,
                    title: '随机财商小提示',
                    subtitle: '每次打开 App，随机说一句',
                    value: settings.showTips,
                    onChanged: (value) => store.updateSettings(
                      settings.copyWith(showTips: value),
                    ),
                  ),
                  const Divider(height: 1, indent: 64),
                  _SwitchRow(
                    icon: Icons.volume_up_outlined,
                    iconColor: AppColors.mintInk,
                    iconBackground: AppColors.mintSoft,
                    title: '音效',
                    subtitle: '存钱、达成目标时的小声音',
                    value: settings.soundEnabled,
                    onChanged: (value) => store.updateSettings(
                      settings.copyWith(soundEnabled: value),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SectionHeader(title: '更新'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: SoftCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _SettingRow(
                    icon: Icons.system_update_alt_rounded,
                    iconColor: AppColors.blueInk,
                    iconBackground: AppColors.blueSoft,
                    title: '检查更新',
                    subtitle: '点一下，自动找仓库里的最新版本',
                    value: '',
                    onTap: () => _checkUpdate(context, settings),
                  ),
                  const Divider(height: 1, indent: 64),
                  _SettingRow(
                    icon: Icons.link_rounded,
                    iconColor: AppColors.lavenderInk,
                    iconBackground: AppColors.lavenderSoft,
                    title: '更新仓库',
                    subtitle: '默认已内置 点开可以更换',
                    value: settings.updateUrl.trim().isEmpty
                        ? (AppInfo.defaultUpdateUrl.trim().isEmpty
                              ? '未设置'
                              : '已内置')
                        : '已自定义',
                    onTap: () =>
                        _editUpdateUrl(context, _effectiveRepo(settings)),
                  ),
                ],
              ),
            ),
          ),
          const SectionHeader(title: '数据'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: SoftCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _SettingRow(
                    icon: Icons.phone_android_rounded,
                    iconColor: AppColors.inkSoft,
                    iconBackground: AppColors.surfaceAlt,
                    title: '数据存在哪',
                    subtitle: '只在这台手机上，平时不联网',
                    value: '本地',
                    onTap: () => _showLocalData(context),
                  ),
                  const Divider(height: 1, indent: 64),
                  _SettingRow(
                    icon: Icons.delete_sweep_outlined,
                    iconColor: AppColors.coralInk,
                    iconBackground: AppColors.coralSoft,
                    title: '清空所有数据',
                    subtitle: '流水、目标、勋章都会删掉',
                    value: '',
                    danger: true,
                    onTap: () => _clearAll(context),
                  ),
                ],
              ),
            ),
          ),
          const SectionHeader(title: '关于'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: SoftCard(
              padding: const EdgeInsets.fromLTRB(18, 17, 18, 15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.coralSoft,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Icon(
                          Icons.savings_rounded,
                          color: AppColors.coralInk,
                          size: 23,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '小金库',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.ink,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              '李政坤专属 · ${AppInfo.versionLabel}',
                              style: TextStyle(
                                fontSize: 10.5,
                                color: AppColors.hint,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Pill(
                        text: '本地优先',
                        icon: Icons.shield_outlined,
                        color: AppColors.mintInk,
                        background: AppColors.mintSoft,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    '给初中生用的记账本 没广告 不卖理财 也不收集你的信息\n只有点检查更新时才联网',
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.55,
                      color: AppColors.inkSoft,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const _CreditLine(
                    icon: Icons.person_outline_rounded,
                    text: '制作人 ${AppInfo.producer}',
                  ),
                  const _CreditLine(
                    icon: Icons.sports_esports_outlined,
                    text: '首席体验官 ${AppInfo.experienceOfficer}',
                  ),
                  const _CreditLine(
                    icon: Icons.code_rounded,
                    text: AppInfo.techStack,
                  ),
                  const _CreditLine(
                    icon: Icons.description_outlined,
                    text: '${AppInfo.license} License',
                  ),
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: const [
                      Pill(text: '平时离线', icon: Icons.cloud_off_rounded),
                      Pill(text: '无广告', icon: Icons.block_rounded),
                      Pill(text: '不登录', icon: Icons.person_off_outlined),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () => _showPrivacy(context),
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(0, 36),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text(
                        '看看数据说明',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 设置里留空时自动使用 App 内置的仓库地址。
  String _effectiveRepo(AppSettings settings) {
    final custom = settings.updateUrl.trim();
    return custom.isEmpty ? AppInfo.defaultUpdateUrl.trim() : custom;
  }

  Future<void> _checkUpdate(BuildContext context, AppSettings settings) async {
    var repo = _effectiveRepo(settings);

    if (repo.isEmpty) {
      await _editUpdateUrl(context, settings.updateUrl);
      if (!context.mounted) return;
      repo = _effectiveRepo(AppScope.of(context).settings);
      if (repo.isEmpty) return;
    }

    if (parseGithubRepo(repo) == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('仓库地址不对，填 owner/repo 或 GitHub 链接')),
      );
      return;
    }

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _UpdateDialog(repo: repo),
    );
  }

  Future<void> _editUpdateUrl(BuildContext context, String current) async {
    final controller = TextEditingController(text: current);
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text(
          '更新仓库',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '默认已经填好小金库的 GitHub 仓库\n'
              '也可以换成自己的仓库（例如 owner/lzk-pocket）\n\n'
              '检查更新时会自动找最新 Release，下载并打开安装器\n'
              '留空保存就恢复内置仓库',
              style: TextStyle(
                fontSize: 12.5,
                height: 1.6,
                color: AppColors.inkSoft,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              minLines: 1,
              maxLines: 2,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                labelText: 'GitHub 仓库',
                hintText: 'https://github.com/.../lzk-pocket',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            style: TextButton.styleFrom(foregroundColor: AppColors.coralInk),
            child: const Text('保存'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result == null || !context.mounted) return;
    if (result.isNotEmpty && parseGithubRepo(result) == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('这个地址不像 GitHub 仓库，先检查一下')));
      return;
    }
    final store = AppScope.of(context);
    await store.updateSettings(store.settings.copyWith(updateUrl: result));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.isEmpty
              ? (AppInfo.defaultUpdateUrl.trim().isEmpty
                    ? '仓库地址清空了'
                    : '已恢复内置仓库')
              : '仓库地址保存了',
        ),
      ),
    );
  }

  Future<void> _editBudget(BuildContext context, double current) async {
    final value = await showAmountSettingDialog(
      context,
      title: '每周零食预算',
      helper: '只算零食饮品 周一到周日 设一个你觉得舒服的数',
      initial: current,
      min: 5,
      max: 500,
    );
    if (!context.mounted || value == null) return;
    final store = AppScope.of(context);
    await store.updateSettings(store.settings.copyWith(weeklyBudget: value));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('零食预算改成 ${yuan(value)} 了')));
  }

  Future<void> _editThreshold(BuildContext context, double current) async {
    final value = await showAmountSettingDialog(
      context,
      title: '大额提醒线',
      helper: '超过这个金额的支出 会先收到一句李政坤专属提醒',
      initial: current,
      min: 10,
      max: 1000,
    );
    if (!context.mounted || value == null) return;
    final store = AppScope.of(context);
    await store.updateSettings(
      store.settings.copyWith(largeExpenseThreshold: value),
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('提醒线调到 ${yuan(value)} 了')));
  }

  Future<void> _clearAll(BuildContext context) async {
    final ok = await showConfirmDialog(
      context,
      title: '清空所有数据？',
      message: '所有流水 存钱目标和勋章都会消失 找不回来 确定从头开始吗？',
      confirmLabel: '全部清空',
      danger: true,
    );
    if (!ok || !context.mounted) return;
    await AppScope.of(context).clearAllData();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('清空了 从第一笔重新开始吧')));
  }

  void _showLocalData(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text(
          '你的数据在哪',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        content: const Text(
          '流水 目标和设置都在这台手机里\n\n'
          '平时不联网 只有你点检查更新时才访问 GitHub\n'
          '不会上传记录 也不会同步到任何账号\n'
          '卸载 App 或清空数据 记录就真的没了',
          style: TextStyle(fontSize: 13, height: 1.7, color: AppColors.inkSoft),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('知道了'),
          ),
        ],
      ),
    );
  }

  void _showPrivacy(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text(
          '数据说明',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        content: const SingleChildScrollView(
          child: Text(
            '小金库不收集任何个人信息\n\n'
            '· 平时不联网 只有检查更新时访问 GitHub\n'
            '· 没有账号 登录 广告 统计 SDK 或第三方追踪\n'
            '· 记录只保存在本机 不会上传\n'
            '· 不读取通讯录 位置 相册\n\n'
            '只给李政坤一个人用 没有云端备份',
            style: TextStyle(
              fontSize: 13,
              height: 1.7,
              color: AppColors.inkSoft,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('好'),
          ),
        ],
      ),
    );
  }
}

enum _UpdateStage { checking, upToDate, available, downloading, done, error }

class _UpdateDialog extends StatefulWidget {
  const _UpdateDialog({required this.repo});

  final String repo;

  @override
  State<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<_UpdateDialog> {
  _UpdateStage _stage = _UpdateStage.checking;
  UpdateInfo? _info;
  String? _error;
  double _progress = 0;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    setState(() {
      _stage = _UpdateStage.checking;
      _error = null;
    });
    try {
      final info = await UpdateService.check(widget.repo);
      if (!mounted) return;
      if (info == null) {
        setState(() {
          _stage = _UpdateStage.error;
          _error = '这个仓库还没有可下载的版本';
        });
        return;
      }
      setState(() {
        _info = info;
        _stage = info.isNewerThanCurrent
            ? _UpdateStage.available
            : _UpdateStage.upToDate;
      });
    } on UpdateException catch (error) {
      if (!mounted) return;
      setState(() {
        _stage = _UpdateStage.error;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _stage = _UpdateStage.error;
        _error = '检查更新失败了，稍后再试';
      });
    }
  }

  Future<void> _downloadAndInstall() async {
    final info = _info;
    if (info == null) return;
    setState(() {
      _stage = _UpdateStage.downloading;
      _progress = 0;
      _error = null;
    });
    try {
      final downloaded = await UpdateService.download(
        info,
        onProgress: (value) {
          if (!mounted) return;
          setState(() => _progress = value);
        },
      );
      if (!mounted) return;
      await UpdateService.install(downloaded.path);
      if (!mounted) return;
      setState(() => _stage = _UpdateStage.done);
    } on UpdateException catch (error) {
      if (!mounted) return;
      setState(() {
        _stage = _UpdateStage.error;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _stage = _UpdateStage.error;
        _error = '下载或安装失败了，稍后再试';
      });
    }
  }

  Future<void> _openBrowser() async {
    final url = _info?.htmlUrl.isNotEmpty == true
        ? _info!.htmlUrl
        : 'https://github.com/${widget.repo}/releases/latest';
    final opened = await AppLinks.openExternal(url);
    if (!opened && mounted) {
      setState(() {
        _error = '打不开浏览器\n可以复制这个链接到手机浏览器：\n$url';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: const Text(
        '检查更新',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
      ),
      content: SizedBox(
        width: 300,
        child: SingleChildScrollView(child: _buildContent()),
      ),
      actions: _buildActions(context),
    );
  }

  Widget _buildContent() {
    switch (_stage) {
      case _UpdateStage.checking:
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 18),
          child: Row(
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2.4),
              ),
              SizedBox(width: 12),
              Text('正在找最新版本', style: TextStyle(fontSize: 13)),
            ],
          ),
        );
      case _UpdateStage.upToDate:
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '已经是最新版本',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              '现在用的是 ${AppInfo.versionLabel}',
              style: const TextStyle(fontSize: 12, color: AppColors.hint),
            ),
          ],
        );
      case _UpdateStage.available:
        final info = _info!;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.new_releases_outlined,
                  size: 18,
                  color: AppColors.coralInk,
                ),
                const SizedBox(width: 7),
                Text(
                  '发现 ${info.tag}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.coralInk,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (info.notes.isNotEmpty)
              Container(
                width: double.infinity,
                constraints: const BoxConstraints(maxHeight: 150),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: SingleChildScrollView(
                  child: Text(
                    info.notes,
                    style: const TextStyle(
                      fontSize: 11.5,
                      height: 1.55,
                      color: AppColors.inkSoft,
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 10),
            Text(
              info.sizeLabel.isEmpty
                  ? '下载后会打开系统安装器'
                  : '安装包 ${info.sizeLabel}，下载后打开系统安装器',
              style: const TextStyle(fontSize: 11, color: AppColors.hint),
            ),
          ],
        );
      case _UpdateStage.downloading:
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '正在下载新版本',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: _progress <= 0 ? null : _progress,
              minHeight: 8,
              borderRadius: BorderRadius.circular(99),
              backgroundColor: AppColors.surfaceAlt,
            ),
            const SizedBox(height: 8),
            Text(
              _progress <= 0
                  ? '准备下载'
                  : '${(_progress * 100).toStringAsFixed(0)}%',
              style: const TextStyle(fontSize: 11, color: AppColors.hint),
            ),
          ],
        );
      case _UpdateStage.done:
        return const Row(
          children: [
            Icon(
              Icons.check_circle_rounded,
              color: AppColors.mintInk,
              size: 22,
            ),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                '安装器打开了 按手机提示装完就行 数据会保留',
                style: TextStyle(fontSize: 13, height: 1.5),
              ),
            ),
          ],
        );
      case _UpdateStage.error:
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 26,
              color: AppColors.coralInk,
            ),
            const SizedBox(height: 8),
            Text(
              _error ?? '检查更新失败了',
              style: const TextStyle(
                fontSize: 13,
                height: 1.55,
                color: AppColors.inkSoft,
              ),
            ),
          ],
        );
    }
  }

  List<Widget> _buildActions(BuildContext context) {
    switch (_stage) {
      case _UpdateStage.checking:
        return [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('取消'),
          ),
        ];
      case _UpdateStage.upToDate:
        return [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('知道了'),
          ),
        ];
      case _UpdateStage.available:
        return [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('稍后'),
          ),
          FilledButton(
            onPressed: _downloadAndInstall,
            child: const Text('下载并安装'),
          ),
        ];
      case _UpdateStage.downloading:
        return const [];
      case _UpdateStage.done:
        return [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('好'),
          ),
        ];
      case _UpdateStage.error:
        return [
          TextButton(onPressed: _openBrowser, child: const Text('浏览器打开')),
          TextButton(onPressed: _check, child: const Text('重试')),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('关闭'),
          ),
        ];
    }
  }
}

class _CreditLine extends StatelessWidget {
  const _CreditLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        children: [
          Icon(icon, size: 14, color: AppColors.hint),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 10.5,
                height: 1.4,
                color: AppColors.inkSoft,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String title;
  final String subtitle;
  final String value;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconBackground,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, size: 19, color: iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: danger ? AppColors.coralInk : AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 10.5,
                      height: 1.35,
                      color: AppColors.hint,
                    ),
                  ),
                ],
              ),
            ),
            if (value.isNotEmpty) ...[
              const SizedBox(width: 8),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppColors.inkSoft,
                ),
              ),
            ],
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: AppColors.hint,
            ),
          ],
        ),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconBackground,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, size: 19, color: iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 10.5,
                      height: 1.35,
                      color: AppColors.hint,
                    ),
                  ),
                ],
              ),
            ),
            CupertinoSwitch(
              value: value,
              onChanged: onChanged,
              activeTrackColor: const Color(0xFF34C759),
              inactiveTrackColor: const Color(0x1F767680),
              thumbColor: Colors.white,
              inactiveThumbColor: Colors.white,
              trackOutlineColor: const WidgetStatePropertyAll(
                Colors.transparent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
