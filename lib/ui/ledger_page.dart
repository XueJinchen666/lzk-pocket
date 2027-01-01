import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../core/theme.dart';
import 'widgets/soft_card.dart';

/// 多账本：适合家庭、生意、旅行等分开记录。
class LedgerPage extends StatelessWidget {
  LedgerPage({super.key});

  Future<String?> _askName(
    BuildContext context, {
    required String title,
    String initial = '',
  }) {
    final controller = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 20,
          decoration: const InputDecoration(hintText: '例如：家庭账本'),
          onSubmitted: (value) => Navigator.of(dialogContext).pop(value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44), padding: const EdgeInsets.symmetric(horizontal: 18)),
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text),
            child: const Text('保存'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final books = store.books;
    return Scaffold(
      appBar: AppBar(
        title: const Text('账本管理'),
        actions: [
          IconButton(
            tooltip: '新建账本',
            icon: const Icon(Icons.add_rounded),
            onPressed: () async {
              final name = await _askName(context, title: '新建账本');
              if (name == null || name.trim().isEmpty) return;
              await store.addBook(name);
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Text(
            '每个账本都有独立的流水、预算外支出和存钱目标，数据只保存在本机。',
            style: TextStyle(fontSize: 12.5, color: AppColors.hint),
          ),
          const SizedBox(height: 14),
          for (final book in books) ...[
            SoftCard(
              onTap: () => store.switchBook(book.id),
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: book.id == store.settings.currentBookId
                          ? AppColors.primary
                          : AppColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.account_balance_wallet_outlined,
                      color: book.id == store.settings.currentBookId
                          ? AppColors.bg
                          : AppColors.inkSoft,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          book.name,
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          book.id == store.settings.currentBookId
                              ? '正在使用'
                              : '点一下切换到这本账本',
                          style: TextStyle(
                            fontSize: 12,
                            color: book.id == store.settings.currentBookId
                                ? AppColors.green
                                : AppColors.hint,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    icon: Icon(
                      Icons.more_horiz_rounded,
                      color: AppColors.hint,
                    ),
                    onSelected: (value) async {
                      if (value == 'rename') {
                        final name = await _askName(
                          context,
                          title: '重命名账本',
                          initial: book.name,
                        );
                        if (name != null && name.trim().isNotEmpty) {
                          await store.renameBook(book.id, name);
                        }
                      } else if (value == 'delete') {
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('删除这个账本？'),
                            content: Text(
                              '“${book.name}”里的流水、目标和周期记账都会删除，不能恢复。',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.of(ctx).pop(false),
                                child: const Text('取消'),
                              ),
                              FilledButton(
                                style: FilledButton.styleFrom(minimumSize: const Size(0, 44), padding: const EdgeInsets.symmetric(horizontal: 18)),
                                onPressed: () => Navigator.of(ctx).pop(true),
                                child: const Text('删除'),
                              ),
                            ],
                          ),
                        );
                        if (ok == true) {
                          final done = await store.deleteBook(book.id);
                          if (!done && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('默认账本不能删除')),
                            );
                          }
                        }
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: 'rename',
                        child: Text('重命名'),
                      ),
                      if (book.id != 'default')
                        const PopupMenuItem(
                          value: 'delete',
                          child: Text('删除'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () async {
              final name = await _askName(context, title: '新建账本');
              if (name == null || name.trim().isEmpty) return;
              await store.addBook(name);
            },
            icon: const Icon(Icons.add_rounded),
            label: const Text('新建账本'),
          ),
        ],
      ),
    );
  }
}
