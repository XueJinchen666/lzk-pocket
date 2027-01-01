import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../core/theme.dart';
import '../services/biometric_service.dart';
import '../services/security.dart';

/// 启动门禁：只有设置过密码时才在启动时拦一道。
class AppLockGate extends StatefulWidget {
  AppLockGate({super.key, required this.child});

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
      biometricEnabled: AppScope.of(context).settings.biometricEnabled,
      onUnlocked: () => setState(() => _unlocked = true),
    );
  }
}

class _LockView extends StatefulWidget {
  _LockView({
    required this.expectedHash,
    required this.biometricEnabled,
    required this.onUnlocked,
  });

  final String expectedHash;
  final bool biometricEnabled;
  final VoidCallback onUnlocked;

  @override
  State<_LockView> createState() => _LockViewState();
}

class _LockViewState extends State<_LockView> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  String? _error;
  bool _obscure = true;
  bool _bioAvailable = false;
  bool _bioBusy = false;
  bool _bioTried = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focus.requestFocus();
      _prepareBiometric();
    });
  }

  Future<void> _prepareBiometric() async {
    final available = await BiometricService.available();
    if (!mounted) return;
    setState(() => _bioAvailable = available);
    if (available && widget.biometricEnabled && !_bioTried) {
      _bioTried = true;
      await _unlockWithBiometric();
    }
  }

  Future<void> _unlockWithBiometric() async {
    if (!widget.biometricEnabled || _bioBusy) return;
    setState(() => _bioBusy = true);
    final verified = await BiometricService.authenticate(reason: '验证身份以解锁小金库');
    if (!mounted) return;
    setState(() => _bioBusy = false);
    if (verified) {
      widget.onUnlocked();
    } else if (_error == null) {
      setState(() => _error = '没有通过验证，也可以用密码解锁');
    }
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
            padding: EdgeInsets.symmetric(horizontal: 30),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.lock_outline_rounded,
                    color: Theme.of(context).colorScheme.onPrimary,
                    size: 30,
                  ),
                ),
                SizedBox(height: 22),
                Text(
                  '小金库',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  '输入密码后才能查看账本',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13.5, color: AppColors.inkSoft),
                ),
                SizedBox(height: 26),
                TextField(
                  controller: _controller,
                  focusNode: _focus,
                  obscureText: _obscure,
                  autofillHints: [AutofillHints.password],
                  onSubmitted: (_) => _unlock(),
                  onChanged: (_) {
                    if (_error != null) setState(() => _error = null);
                  },
                  decoration: InputDecoration(
                    hintText: '登录密码',
                    errorText: _error,
                    prefixIcon: Icon(Icons.key_outlined),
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
                SizedBox(height: 14),
                FilledButton(onPressed: _unlock, child: Text('解锁')),
                if (_bioAvailable && widget.biometricEnabled) ...[
                  SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _bioBusy ? null : _unlockWithBiometric,
                    icon: Icon(Icons.fingerprint_rounded),
                    label: Text('用指纹 / 面容解锁'),
                  ),
                ],
                SizedBox(height: 16),
                Text(
                  widget.biometricEnabled && _bioAvailable
                      ? '密码和生物识别信息只在本机使用'
                      : '密码只保存在这台手机上',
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
