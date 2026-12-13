import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'models.dart';

/// 收支分类。分类名称直接写进记录里，改名称时要考虑旧数据兼容。
class SpendCategory {
  const SpendCategory({
    required this.name,
    required this.icon,
    required this.color,
    required this.soft,
  });

  final String name;
  final IconData icon;
  final Color color;
  final Color soft;
}

const List<SpendCategory> incomeCategories = [
  SpendCategory(
    name: '零花钱',
    icon: Icons.savings_outlined,
    color: AppColors.coral,
    soft: AppColors.coralSoft,
  ),
  SpendCategory(
    name: '压岁钱红包',
    icon: Icons.redeem_rounded,
    color: AppColors.amber,
    soft: AppColors.amberSoft,
  ),
  SpendCategory(
    name: '家务奖励',
    icon: Icons.cleaning_services_rounded,
    color: AppColors.mint,
    soft: AppColors.mintSoft,
  ),
  SpendCategory(
    name: '其他',
    icon: Icons.add_circle_outline_rounded,
    color: AppColors.blue,
    soft: AppColors.blueSoft,
  ),
];

const List<SpendCategory> expenseCategories = [
  SpendCategory(
    name: '文具',
    icon: Icons.edit_rounded,
    color: AppColors.blue,
    soft: AppColors.blueSoft,
  ),
  SpendCategory(
    name: '零食饮品',
    icon: Icons.icecream_rounded,
    color: AppColors.amber,
    soft: AppColors.amberSoft,
  ),
  SpendCategory(
    name: '交通',
    icon: Icons.directions_bus_rounded,
    color: AppColors.mint,
    soft: AppColors.mintSoft,
  ),
  SpendCategory(
    name: '书本资料',
    icon: Icons.menu_book_rounded,
    color: AppColors.lavender,
    soft: AppColors.lavenderSoft,
  ),
  SpendCategory(
    name: '游戏',
    icon: Icons.sports_esports_rounded,
    color: AppColors.pink,
    soft: AppColors.pinkSoft,
  ),
  SpendCategory(
    name: '礼物',
    icon: Icons.card_giftcard_rounded,
    color: AppColors.coral,
    soft: AppColors.coralSoft,
  ),
  SpendCategory(
    name: '其他',
    icon: Icons.more_horiz_rounded,
    color: AppColors.grey,
    soft: AppColors.greySoft,
  ),
];

List<SpendCategory> categoriesFor(RecordType type) =>
    type == RecordType.income ? incomeCategories : expenseCategories;

/// 找不到分类时退回“其他”，保证旧记录也有图标可显示。
SpendCategory categoryFor(String name, RecordType type) {
  final list = categoriesFor(type);
  for (final category in list) {
    if (category.name == name) return category;
  }
  return list.last;
}

/// 存钱目标的图标：按名字里的关键词猜一个，猜不到就用存钱罐。
IconData goalIcon(String name) {
  const rules = <String, IconData>{
    '鞋': Icons.directions_run_rounded,
    '球': Icons.sports_soccer_rounded,
    '书': Icons.menu_book_rounded,
    '键盘': Icons.keyboard_rounded,
    '耳机': Icons.headphones_rounded,
    '手机': Icons.smartphone_rounded,
    '电脑': Icons.laptop_mac_rounded,
    '游戏': Icons.sports_esports_rounded,
    '礼物': Icons.card_giftcard_rounded,
    '围巾': Icons.ac_unit_rounded,
    '相机': Icons.photo_camera_rounded,
    '吉他': Icons.music_note_rounded,
  };
  for (final entry in rules.entries) {
    if (name.contains(entry.key)) return entry.value;
  }
  return Icons.savings_outlined;
}

/// 勋章定义。id 与 AppStore 里的判断逻辑一一对应。
class BadgeDef {
  const BadgeDef({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.soft,
  });

  final String id;
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final Color soft;
}

const List<BadgeDef> badgeDefs = [
  BadgeDef(
    id: 'first_record',
    title: '第一笔',
    description: '写下第一笔收支',
    icon: Icons.edit_note_rounded,
    color: AppColors.coral,
    soft: AppColors.coralSoft,
  ),
  BadgeDef(
    id: 'streak_7',
    title: '七日不断',
    description: '连续记账 7 天',
    icon: Icons.local_fire_department_rounded,
    color: AppColors.amber,
    soft: AppColors.amberSoft,
  ),
  BadgeDef(
    id: 'first_goal',
    title: '第一个目标',
    description: '完成一个存钱目标',
    icon: Icons.flag_rounded,
    color: AppColors.mint,
    soft: AppColors.mintSoft,
  ),
  BadgeDef(
    id: 'saver_20',
    title: '存钱小能手',
    description: '本月存钱率达到 20%',
    icon: Icons.savings_rounded,
    color: AppColors.blue,
    soft: AppColors.blueSoft,
  ),
  BadgeDef(
    id: 'three_goals',
    title: '目标收藏家',
    description: '立下 3 个存钱目标',
    icon: Icons.collections_bookmark_rounded,
    color: AppColors.lavender,
    soft: AppColors.lavenderSoft,
  ),
  BadgeDef(
    id: 'three_completed',
    title: '说到做到',
    description: '完成 3 个存钱目标',
    icon: Icons.emoji_events_rounded,
    color: AppColors.pink,
    soft: AppColors.pinkSoft,
  ),
];
