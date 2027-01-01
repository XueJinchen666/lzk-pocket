import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../core/theme.dart';
import '../services/security.dart';
import 'widgets/soft_card.dart';

/// 设置 → 安全：设置、修改、关闭登录密码。
class SecurityPage extends StatefulWidget {
  const SecurityPage({super.key});

  @override
  State<SecurityPage> createState() => _SecurityPageState();
}

class _SecurityPageState extends State<SecurityPage> {
  final _old = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  String? _error;
  bool _saving = false;
  bool _showNew = false;

  @override
  void dispose() {
    _old.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final store = AppScope.of(context);
    final hasPassword = store.settings.passwordHash.isNotEmpty;
    if (hasPassword &&
        !verifyPassword(_old.text, store.settings.passwordHash)) {
      setState(() => _error = '旧密码不对');
      return;
    }
    final invalid = validateNewPassword(_new.text);
    if (invalid != null) {
      setState(() => _error = invalid);
      return;
    }
    if (_new.text != _confirm.text) {
      setState(() => _error = '两次输入的新密码不一样');
      return;
    }
    if (hasPassword && _new.text == _old.text) {
      setState(() => _error = '新密码不能和旧密码一样');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    await store.updateSettings(
      store.settings.copyWith(passwordHash: hashPassword(_new.text)),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(hasPassword ? '密码已修改' : '登录密码已设置')));
    Navigator.of(context).pop();
  }

  Future<void> _disable() async {
    final store = AppScope.of(context);
    final controller = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text('关闭登录密码'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('请输入当前密码确认。关闭后，打开 App 将不再需要密码。'),
              const SizedBox(height: 14),
              TextField(
                controller: controller,
                obscureText: true,
                autofocus: true,
                decoration: const InputDecoration(hintText: '当前密码'),
                onSubmitted: (_) {
                  if (verifyPassword(
                    controller.text,
                    store.settings.passwordHash,
                  )) {
                    Navigator.of(dialogContext).pop(true);
                  } else {
                    setLocal(() {});
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () {
                if (verifyPassword(
                  controller.text,
                  store.settings.passwordHash,
                )) {
                  Navigator.of(dialogContext).pop(true);
                } else {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(const SnackBar(content: Text('密码不对')));
                }
              },
              child: const Text('确认关闭'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (ok != true) return;
    await store.updateSettings(store.settings.copyWith(passwordHash: ''));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('已关闭登录密码')));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final hasPassword = store.settings.passwordHash.isNotEmpty;
    return Scaffold(
      appBar: AppBar(title: const Text('安全')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          SoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.lock_outline_rounded,
                      color: AppColors.ink,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      hasPassword ? '登录密码保护中' : '还没有设置登录密码',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  hasPassword
                      ? '下次打开小金库，要先输入密码才能查看账本。'
                      : '设置后，每次打开小金库都需要先输入密码。密码只保存在这台手机上。',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.inkSoft,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (hasPassword) ...[
            TextField(
              controller: _old,
              obscureText: true,
              decoration: InputDecoration(
                labelText: '旧密码',
                prefixIcon: const Icon(Icons.key_outlined),
              ),
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _new,
            obscureText: !_showNew,
            decoration: InputDecoration(
              labelText: hasPassword ? '新密码（4-12位）' : '密码（4-12位）',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                tooltip: _showNew ? '隐藏密码' : '显示密码',
                onPressed: () => setState(() => _showNew = !_showNew),
                icon: Icon(
                  _showNew
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _confirm,
            obscureText: true,
            onSubmitted: (_) => _save(),
            decoration: const InputDecoration(
              labelText: '再输一次',
              prefixIcon: Icon(Icons.verified_user_outlined),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: const TextStyle(color: AppColors.red, fontSize: 13),
            ),
          ],
          const SizedBox(height: 18),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(hasPassword ? '保存新密码' : '设置登录密码'),
          ),
          if (hasPassword) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: _saving ? null : _disable,
              style: TextButton.styleFrom(foregroundColor: AppColors.red),
              child: const Text('关闭登录密码'),
            ),
          ],
          const SizedBox(height: 8),
          const Text(
            '忘记密码只能清空所有数据后重新开始，请记牢。',
            style: TextStyle(fontSize: 12, color: AppColors.hint),
          ),
        ],
      ),
    );
  }
}
