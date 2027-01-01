import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_info.dart';
import '../app_scope.dart';
import '../core/theme.dart';
import '../services/links.dart';
import 'widgets/soft_card.dart';

/// 反馈与建议：内容先在本地整理好，再由用户选择用邮件或 GitHub 提交。
class FeedbackPage extends StatefulWidget {
  const FeedbackPage({super.key});

  @override
  State<FeedbackPage> createState() => _FeedbackPageState();
}

class _FeedbackPageState extends State<FeedbackPage> {
  static const _types = ['功能建议', '使用问题', '页面样式', '其他'];
  static const _feelings = ['挺满意', '一般', '不太顺手'];

  String _type = '功能建议';
  String _feeling = '挺满意';
  final _contentController = TextEditingController();
  final _nameController = TextEditingController();
  final _contactController = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _contentController.dispose();
    _nameController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  String _compose() {
    final content = _contentController.text.trim();
    final name = _nameController.text.trim();
    final contact = _contactController.text.trim();
    return [
      '反馈类型：$_type',
      '使用感受：$_feeling',
      '',
      '具体内容：',
      content,
      '',
      if (name.isNotEmpty) '怎么称呼：$name',
      if (contact.isNotEmpty) '联系方式：$contact',
      '版本：${AppInfo.versionLabel}（${AppInfo.buildNumber}）',
    ].join('\n');
  }

  Future<void> _copy(String body) async {
    await Clipboard.setData(ClipboardData(text: body));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('反馈内容已经复制，粘贴到聊天里也能发')),
    );
  }

  Future<void> _openIssues(String body) async {
    final url = Uri.https(
      'github.com',
      '/XueJinchen666/lzk-pocket/issues/new',
      {'title': '[反馈] $_type', 'body': body},
    ).toString();
    final ok = await AppLinks.openExternal(url);
    if (!ok && mounted) {
      await _copy(body);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('当前环境不能打开浏览器，先用复制的内容也一样')),
      );
    }
  }

  Future<void> _showSendOptions(String body) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('把反馈发出去'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 330, maxHeight: 300),
          child: SingleChildScrollView(
            child: Text(
              body,
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: AppColors.inkSoft,
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await _copy(body);
              if (dialogContext.mounted) Navigator.of(dialogContext).pop();
            },
            child: const Text('复制内容'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              _openIssues(body);
            },
            child: const Text('去 GitHub 提交'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('关闭'),
          ),
        ],
      ),
    );
  }

  Future<void> _send() async {
    if (_sending) return;
    if (_contentController.text.trim().length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('多写两句吧，四个字以上我们才看得懂')),
      );
      return;
    }
    setState(() => _sending = true);
    final store = AppScope.of(context);
    final body = _compose();
    final email = store.settings.feedbackEmail.trim().isNotEmpty
        ? store.settings.feedbackEmail.trim()
        : AppInfo.feedbackEmail.trim();
    final subject = '[小金库反馈] $_type';
    if (email.isNotEmpty) {
      final opened = await AppLinks.openFeedbackEmail(
        email: email,
        subject: subject,
        body: body,
      );
      if (!mounted) return;
      setState(() => _sending = false);
      if (opened) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已经打开邮件应用，检查一下再点发送')),
        );
        return;
      }
    }
    if (!mounted) return;
    setState(() => _sending = false);
    await _showSendOptions(body);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('反馈与建议'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          Text(
            '用着哪里不顺手，或者希望加点什么，都可以写在这里。',
            style: TextStyle(
              fontSize: 13.5,
              height: 1.55,
              color: AppColors.inkSoft,
            ),
          ),
          const SizedBox(height: 16),
          SoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '反馈类型',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final type in _types)
                      ChoiceChip(
                        label: Text(type),
                        selected: _type == type,
                        onSelected: (_) => setState(() => _type = type),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  '整体感觉',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final feeling in _feelings)
                      ChoiceChip(
                        label: Text(feeling),
                        selected: _feeling == feeling,
                        onSelected: (_) =>
                            setState(() => _feeling = feeling),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _contentController,
                  minLines: 5,
                  maxLines: 8,
                  maxLength: 800,
                  decoration: const InputDecoration(
                    labelText: '具体内容',
                    hintText: '比如：哪里看不懂、哪里点不动、希望加上什么…',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _nameController,
                  maxLength: 20,
                  decoration: const InputDecoration(
                    labelText: '怎么称呼你（可不填）',
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _contactController,
                  maxLength: 60,
                  decoration: const InputDecoration(
                    labelText: '联系方式（可不填）',
                    hintText: '邮箱、QQ 或电话都可以',
                    counterText: '',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: FilledButton.icon(
              onPressed: _sending ? null : _send,
              icon: _sending
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send_rounded, size: 18),
              label: Text(_sending ? '正在整理…' : '发送反馈'),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            kIsWeb
                ? '网页预览不能直接发邮件，但可以复制内容或跳转 GitHub。'
                : '不会在后台收集或上传任何东西；点发送后由你确认邮箱或 GitHub。',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11.5, color: AppColors.hint),
          ),
          const SizedBox(height: 4),
          Center(
            child: TextButton(
              onPressed: () => _openIssues(_composeForIssue()),
              child: const Text('直接去 GitHub Issues 留言'),
            ),
          ),
        ],
      ),
    );
  }

  String _composeForIssue() {
    if (_contentController.text.trim().isEmpty) {
      return '我想给小金库提一点建议：\n\n（请写下你的想法）';
    }
    return _compose();
  }
}
