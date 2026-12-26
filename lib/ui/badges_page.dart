import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../data/catalog.dart';
import 'widgets/charts.dart';
import 'widgets/collapsing_header.dart';
import 'widgets/common.dart';
import 'widgets/soft_card.dart';
import 'widgets/liquid_glass.dart';

/// 勋章页。全部是正向鼓励，没有排名，也没有“你还差别人多少”。
class BadgesPage extends StatelessWidget {
  const BadgesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final unlocked = store.unlockedBadgeCount;
    final ratio = badgeDefs.isEmpty ? 0.0 : unlocked / badgeDefs.length;

    return CollapsingHeader(
      title: '勋章',
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 150),
          children: [
            const PageHeader(
              title: '勋章',
              subtitle: '自己知道就行',
              padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
              child: SoftCard(
                color: AppColors.navy,
                borderColor: Colors.transparent,
                padding: const EdgeInsets.fromLTRB(18, 17, 18, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '$unlocked',
                          style: const TextStyle(
                            fontSize: 42,
                            height: 1,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -1,
                            color: AppColors.surface,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(left: 4, bottom: 4),
                          child: Text(
                            '/ ${badgeDefs.length}',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: Color(0x99FFFDF8),
                            ),
                          ),
                        ),
                        const Spacer(),
                        const Pill(
                          text: '慢慢来',
                          color: AppColors.navy,
                          background: AppColors.coral,
                          icon: Icons.auto_awesome_rounded,
                        ),
                      ],
                    ),
                    const SizedBox(height: 13),
                    SoftProgressBar(
                      value: ratio,
                      color: AppColors.coral,
                      background: const Color(0x1AFFFFFF),
                      height: 8,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      unlocked == 0
                          ? '记下第一笔 它就会亮起来'
                          : unlocked == badgeDefs.length
                          ? '全拿到了 习惯比勋章值钱'
                          : '已经拿到 $unlocked 枚 剩下的慢慢来',
                      style: const TextStyle(
                        fontSize: 11,
                        height: 1.5,
                        color: Color(0xB3FFFDF8),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SectionHeader(
              title: '全部勋章',
              actionLabel: '$unlocked / ${badgeDefs.length}',
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: badgeDefs.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  mainAxisExtent: 188,
                ),
                itemBuilder: (context, index) {
                  final badge = badgeDefs[index];
                  return _BadgeCard(
                    badge: badge,
                    unlocked: store.isBadgeUnlocked(badge.id),
                    unlockedAt: store.badgeUnlockedAt(badge.id),
                    progress: store.badgeProgress(badge.id),
                    progressLabel: store.badgeProgressLabel(badge.id),
                    onTap: () => _showDetail(
                      context,
                      badge,
                      unlocked: store.isBadgeUnlocked(badge.id),
                      unlockedAt: store.badgeUnlockedAt(badge.id),
                      progress: store.badgeProgress(badge.id),
                      progressLabel: store.badgeProgressLabel(badge.id),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDetail(
    BuildContext context,
    BadgeDef badge, {
    required bool unlocked,
    required DateTime? unlockedAt,
    required double progress,
    required String progressLabel,
  }) {
    showGlassSheet<void>(
      context: context,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (context) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SheetHandle(),
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: unlocked ? badge.soft : AppColors.surfaceAlt,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: unlocked ? badge.color : AppColors.line,
                    width: 2,
                  ),
                ),
                child: Icon(
                  unlocked ? badge.icon : Icons.lock_outline_rounded,
                  size: 34,
                  color: unlocked ? badge.color : AppColors.hint,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                badge.title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                badge.description,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.5,
                  height: 1.5,
                  color: AppColors.inkSoft,
                ),
              ),
              const SizedBox(height: 18),
              SoftCard(
                color: AppColors.surfaceAlt,
                borderColor: Colors.transparent,
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Text(
                          unlocked ? '已解锁' : '进度',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.hint,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          unlocked
                              ? (unlockedAt == null
                                    ? '已经拿到'
                                    : '${shortMonthDay(unlockedAt)} 拿到')
                              : progressLabel,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: unlocked
                                ? AppColors.mintInk
                                : AppColors.inkSoft,
                          ),
                        ),
                      ],
                    ),
                    if (!unlocked) ...[
                      const SizedBox(height: 10),
                      SoftProgressBar(
                        value: progress,
                        color: badge.color,
                        height: 8,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('知道了'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BadgeCard extends StatelessWidget {
  const _BadgeCard({
    required this.badge,
    required this.unlocked,
    required this.unlockedAt,
    required this.progress,
    required this.progressLabel,
    required this.onTap,
  });

  final BadgeDef badge;
  final bool unlocked;
  final DateTime? unlockedAt;
  final double progress;
  final String progressLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      onTap: onTap,
      color: unlocked ? badge.soft : AppColors.surface,
      borderColor: unlocked
          ? badge.color.withValues(alpha: 0.28)
          : AppColors.line,
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: unlocked ? badge.color : AppColors.surfaceAlt,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  unlocked ? badge.icon : Icons.lock_outline_rounded,
                  size: 21,
                  color: unlocked ? AppColors.surface : AppColors.hint,
                ),
              ),
              const Spacer(),
              if (unlocked)
                const Icon(
                  Icons.check_circle_rounded,
                  size: 18,
                  color: AppColors.mintInk,
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            badge.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: unlocked ? AppColors.ink : AppColors.inkSoft,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            badge.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10.5,
              height: 1.35,
              color: AppColors.hint,
            ),
          ),
          const Spacer(),
          if (unlocked)
            Text(
              unlockedAt == null ? '已解锁' : '${shortMonthDay(unlockedAt!)} 解锁',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: badge.color,
              ),
            )
          else ...[
            SoftProgressBar(value: progress, color: badge.color, height: 6),
            const SizedBox(height: 5),
            Text(
              progressLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 9.5, color: AppColors.hint),
            ),
          ],
        ],
      ),
    );
  }
}
