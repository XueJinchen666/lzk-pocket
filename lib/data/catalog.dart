import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'models.dart';

/// 收支分类：只保留日常记账够用的选项。
class SpendCategory {
  const SpendCategory(this.label, this.icon, this.color, this.soft);

  final String label;
  final IconData icon;
  final Color color;
  final Color soft;
}

const List<SpendCategory> incomeCategories = [
  SpendCategory('工资', Icons.work_rounded, AppColors.green, AppColors.greenSoft),
  SpendCategory(
    '奖金',
    Icons.emoji_events_rounded,
    AppColors.amber,
    AppColors.amberSoft,
  ),
  SpendCategory(
    '兼职',
    Icons.access_time_rounded,
    AppColors.blue,
    AppColors.blueSoft,
  ),
  SpendCategory(
    '红包礼金',
    Icons.card_giftcard_rounded,
    AppColors.red,
    AppColors.redSoft,
  ),
  SpendCategory(
    '其他',
    Icons.more_horiz_rounded,
    AppColors.grey,
    AppColors.greySoft,
  ),
];

const List<SpendCategory> expenseCategories = [
  SpendCategory(
    '餐饮',
    Icons.restaurant_rounded,
    AppColors.orange,
    AppColors.orangeSoft,
  ),
  SpendCategory(
    '交通',
    Icons.directions_bus_rounded,
    AppColors.teal,
    AppColors.tealSoft,
  ),
  SpendCategory(
    '购物',
    Icons.shopping_bag_rounded,
    AppColors.pink,
    AppColors.pinkSoft,
  ),
  SpendCategory(
    '居住',
    Icons.home_rounded,
    AppColors.indigo,
    AppColors.indigoSoft,
  ),
  SpendCategory(
    '通讯',
    Icons.smartphone_rounded,
    AppColors.blue,
    AppColors.blueSoft,
  ),
  SpendCategory(
    '娱乐',
    Icons.movie_rounded,
    AppColors.purple,
    AppColors.purpleSoft,
  ),
  SpendCategory(
    '医疗健康',
    Icons.local_hospital_rounded,
    AppColors.red,
    AppColors.redSoft,
  ),
  SpendCategory(
    '学习',
    Icons.menu_book_rounded,
    AppColors.amber,
    AppColors.amberSoft,
  ),
  SpendCategory(
    '人情往来',
    Icons.redeem_rounded,
    AppColors.green,
    AppColors.greenSoft,
  ),
  SpendCategory(
    '其他',
    Icons.more_horiz_rounded,
    AppColors.grey,
    AppColors.greySoft,
  ),
];

List<SpendCategory> categoriesFor(RecordType type) =>
    type == RecordType.income ? incomeCategories : expenseCategories;

SpendCategory categoryFor(String label, bool isIncome) {
  final list = isIncome ? incomeCategories : expenseCategories;
  return list.firstWhere((c) => c.label == label, orElse: () => list.last);
}

/// 给饼图用的低饱和调色板。
const List<Color> chartPalette = [
  Color(0xFF222222),
  Color(0xFF707070),
  Color(0xFFA6A6A6),
  Color(0xFF4F6B63),
  Color(0xFF8C7A6B),
  Color(0xFF7B8A9A),
  Color(0xFF777F6B),
  Color(0xFF9A8085),
  Color(0xFF6D6D6D),
  Color(0xFFC2C2C2),
];
