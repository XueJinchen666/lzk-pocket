import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/theme.dart';
import '../../data/catalog.dart';
import '../../services/sound.dart';

/// 解锁勋章后的弹窗。一次可能解锁好几个，所以做成一个小列表。
Future<void> showBadgeUnlockedDialog(
  BuildContext context,
  List<BadgeDef> badges,
) async {
  if (badges.isEmpty) return;
  AppSounds.pop();
  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        titlePadding: const EdgeInsets.fromLTRB(22, 22, 22, 8),
        contentPadding: const EdgeInsets.fromLTRB(22, 0, 22, 8),
        actionsPadding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: AppColors.amberSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.emoji_events_rounded,
                size: 20,
                color: AppColors.amberInk,
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(child: Text('解锁新勋章')),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  '这些天的记账没白记',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.inkSoft,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                for (final badge in badges) ...[
                  _BadgeUnlockRow(badge: badge),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('收下'),
          ),
        ],
      );
    },
  );
}

class _BadgeUnlockRow extends StatelessWidget {
  const _BadgeUnlockRow({required this.badge});

  final BadgeDef badge;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: badge.soft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
              border: Border.all(color: badge.color.withValues(alpha: 0.45)),
            ),
            child: Icon(badge.icon, color: badge.color, size: 22),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  badge.title,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  badge.description,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.inkSoft,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.check_circle_rounded, color: badge.color, size: 20),
        ],
      ),
    );
  }
}

/// 取出 store 里待展示的勋章并弹窗。页面在写完数据后调用即可。
Future<void> showPendingBadges(BuildContext context) async {
  final store = AppScope.of(context);
  final badges = store.takeNewBadges();
  if (badges.isEmpty) return;
  if (!context.mounted) return;
  await showBadgeUnlockedDialog(context, badges);
}
