import 'package:flutter/material.dart';

import '../../app_info.dart';
import '../../core/theme.dart';
import '../../data/texts.dart';
import 'common.dart';

/// 第一次打开时的欢迎页。只出现一次，之后可以在设置里重新看提示。
Future<void> showWelcomeSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    builder: (sheetContext) => const _WelcomeSheet(),
  );
}

class _WelcomeSheet extends StatelessWidget {
  const _WelcomeSheet();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const SheetHandle(),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Image.asset(
                  'assets/images/agent_card.png',
                  height: 168,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                '李政坤，这是你的小金库',
                style: TextStyle(
                  fontSize: 23,
                  height: 1.25,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                '不用注册 没有广告\n账本只留在这台手机 只有更新时才联网',
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.65,
                  color: AppColors.inkSoft,
                ),
              ),
              const SizedBox(height: 18),
              for (final point in welcomePoints) ...[
                _WelcomePoint(text: point),
                const SizedBox(height: 10),
              ],
              const SizedBox(height: 8),
              Text(
                '制作人 ${AppInfo.producer} · 首席体验官 ${AppInfo.experienceOfficer}',
                style: const TextStyle(
                  fontSize: 10,
                  color: AppColors.hint,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('开始记账'),
                ),
              ),
              const SizedBox(height: 8),
              const Center(
                child: Text(
                  '慢慢来 先记下第一笔',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppColors.hint,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WelcomePoint extends StatelessWidget {
  const _WelcomePoint({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 20,
          height: 20,
          margin: const EdgeInsets.only(top: 1),
          decoration: const BoxDecoration(
            color: AppColors.mintSoft,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.check_rounded,
            size: 14,
            color: AppColors.mintInk,
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              height: 1.55,
              color: AppColors.ink,
            ),
          ),
        ),
      ],
    );
  }
}
