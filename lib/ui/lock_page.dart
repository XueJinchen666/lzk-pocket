import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../core/theme.dart';
import '../services/security.dart';

/// 启动门禁：只有设置过密码时才在启动时拦一道。
class AppLockGate extends StatefulWidget {
  const AppLockGate({super.key, required this.child});

  final Widget child;

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> {
  bool _initialized = false;
  bool _unlocked = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _unlocked = AppScope.of(context).settings.passwordHash.isEmpty;
    }
  }

  @override
  Widget build(BuildContext context) {
    final hash = AppScope.of(context).settings.passwordHash;
    if (hash.isEmpty || _unlocked) return widget.child;
    return _LockView(
      expectedHash: hash,
      onUnlocked: () => setState(() => _unlocked = true),
    );
  }
}

class _LockView extends StatefulWidget {
  const _LockView({required this.expectedHash, required this.onUnlocked});

  final String expectedHash;
  final VoidCallback onUnlocked;

  @override
  State<_LockView> createState() => _LockViewState();
}

class _LockViewState extends State<_LockView> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  String? _error;
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _unlock() {
    if (verifyPassword(_controller.text, widget.expectedHash)) {
      widget.onUnlocked();
    } else {
      setState(() {
        _error = '密码不对，再试一次';
        _controller.clear();
      });
      _focus.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 30),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.lock_outline_rounded,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  '小金库',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  '输入密码后才能查看账本',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13.5, color: AppColors.inkSoft),
                ),
                const SizedBox(height: 26),
                TextField(
                  controller: _controller,
                  focusNode: _focus,
                  obscureText: _obscure,
                  autofillHints: const [AutofillHints.password],
                  onSubmitted: (_) => _unlock(),
                  onChanged: (_) {
                    if (_error != null) setState(() => _error = null);
                  },
                  decoration: InputDecoration(
                    hintText: '登录密码',
                    errorText: _error,
                    prefixIcon: const Icon(Icons.key_outlined),
                    suffixIcon: IconButton(
                      tooltip: _obscure ? '显示密码' : '隐藏密码',
                      onPressed: () => setState(() => _obscure = !_obscure),
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton(onPressed: _unlock, child: const Text('解锁')),
                const SizedBox(height: 16),
                const Text(
                  '密码只保存在这台手机上',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AppColors.hint),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
