import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/texts.dart';
import '../../services/sound.dart';
import 'agent_sticker.dart';
import 'common.dart';

/// 普通存钱成功的小庆祝：棒棒棒棒 + 表情包，1.6 秒后自动消失。
///
/// 完成整个目标时仍用原来的 ACE 大庆祝，不走这里。
Future<void> showDepositCelebration(
  BuildContext context, {
  required double amount,
  required String goalName,
}) async {
  await AppSounds.bang();
  if (!context.mounted) return;
  await showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: '存钱成功',
    barrierColor: Colors.black.withValues(alpha: 0.48),
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      return _DepositBurst(amount: amount, goalName: goalName);
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.88, end: 1).animate(
            CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
          ),
          child: child,
        ),
      );
    },
  );
}

class _DepositBurst extends StatefulWidget {
  const _DepositBurst({required this.amount, required this.goalName});

  final double amount;
  final String goalName;

  @override
  State<_DepositBurst> createState() => _DepositBurstState();
}

class _DepositBurstState extends State<_DepositBurst> {
  late final String _line;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _line = randomDepositMemeLine();
    _timer = Timer(const Duration(milliseconds: 1600), () {
      if (mounted) Navigator.of(context).maybePop();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: 310,
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppColors.coral.withValues(alpha: 0.35)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.18),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Pill(
                    text: '小金库 · 存款到账',
                    color: AppColors.coralInk,
                    background: AppColors.coralSoft,
                    icon: Icons.savings_rounded,
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.close_rounded, size: 18),
                    visualDensity: VisualDensity.compact,
                    tooltip: '关闭',
                  ),
                ],
              ),
              const SizedBox(height: 2),
              AgentSticker('bang', size: 148),
              const SizedBox(height: 2),
              Text(
                '+ ${yuan(widget.amount)}',
                style: const TextStyle(
                  fontSize: 30,
                  height: 1.15,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                  color: AppColors.coralInk,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                '棒棒棒棒！',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                '存进「${widget.goalName}」',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.hint,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _line,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11.5,
                  height: 1.45,
                  fontWeight: FontWeight.w600,
                  color: AppColors.inkSoft,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
