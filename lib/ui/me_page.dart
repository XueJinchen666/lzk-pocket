import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../core/theme.dart';
import 'profile_page.dart';
import 'widgets/common.dart';
import 'widgets/soft_card.dart';
import 'widgets/user_avatar.dart';

/// 「我的」页：只放一张个人资料卡片，点开可以修改名字和头像。
class MePage extends StatelessWidget {
  const MePage({super.key});

  Future<void> _openProfile(BuildContext context) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const ProfileEditPage()));
  }

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.of(context).settings;
    final name = settings.displayName.trim();
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 120),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PageHeader(title: '我的'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SoftCard(
                onTap: () => _openProfile(context),
                radius: 24,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 24,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 92),
                  child: Row(
                    children: [
                      UserAvatar(avatarBase64: settings.avatarBase64, size: 84),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              name.isEmpty ? '未设置名字' : name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink,
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              '点击编辑名字和头像',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.hint,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.hint,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
