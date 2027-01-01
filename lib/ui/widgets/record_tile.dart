import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/catalog.dart';
import '../../data/models.dart';
import 'common.dart';

/// 一条流水的展示。首页、流水页共用。
class RecordTile extends StatelessWidget {
  RecordTile({
    super.key,
    required this.record,
    this.subtitle,
    this.onTap,
    this.onLongPress,
    this.padding = const EdgeInsets.symmetric(horizontal: 4, vertical: 9),
  });

  final MoneyRecord record;
  final String? subtitle;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final category = categoryFor(record.category, record.isIncome);
    final note = record.note.trim();
    final detail =
        subtitle ??
        (note.isEmpty
            ? timeLabel(record.createdAt)
            : '$note · ${timeLabel(record.createdAt)}');
    final money = PrivacyMode.active
        ? '••••'
        : '${record.isIncome ? '+' : '-'}¥ ${amount(record.amount)}';

    return Semantics(
      label:
          '${record.type.label}，${record.category}，'
          '${PrivacyMode.active ? '金额已隐藏' : '${amount(record.amount)}元'}，$detail',
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: padding,
          child: Row(
            children: [
              CategoryAvatar(category: category, size: 42),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      detail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.hint,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8),
              Text(
                money,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: record.isIncome ? AppColors.green : AppColors.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
