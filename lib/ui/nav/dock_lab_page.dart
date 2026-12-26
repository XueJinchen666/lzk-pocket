import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/theme.dart';
import '../widgets/liquid_glass.dart';
import 'app_dock.dart';
import 'dock_core.dart';

/// 底栏实验室：十款导航一个个摆出来，点图标、横着拖都能试。
/// 选中「就用这个」后写回 Hive 设置，下次打开还是它。
class DockLabPage extends StatelessWidget {
  const DockLabPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final current = dockStyleOf(store.settings.dockStyle);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
          tooltip: '返回',
        ),
        title: const Text(
          '底栏实验室',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
        centerTitle: true,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 44),
        itemCount: DockStyle.values.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(6, 4, 6, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '十款底栏 总有一款顺手',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '每一款都能点图标，也能按住横着拖。试到喜欢的，点「就用这个」。',
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.55,
                      color: AppColors.inkSoft.withValues(alpha: 0.86),
                    ),
                  ),
                ],
              ),
            );
          }
          final style = DockStyle.values[index - 1];
          return _DockCard(style: style, current: current);
        },
      ),
    );
  }
}

class _DockCard extends StatefulWidget {
  const _DockCard({required this.style, required this.current});

  final DockStyle style;
  final DockStyle current;

  @override
  State<_DockCard> createState() => _DockCardState();
}

class _DockCardState extends State<_DockCard> {
  int _tab = 0;

  bool get _isDark => switch (widget.style) {
    DockStyle.lens || DockStyle.orbit || DockStyle.spotlight => true,
    _ => false,
  };

  @override
  Widget build(BuildContext context) {
    final style = widget.style;
    final used = widget.current == style;
    final ink = _isDark ? Colors.white : AppColors.ink;
    final sub = _isDark
        ? Colors.white.withValues(alpha: 0.64)
        : AppColors.inkSoft.withValues(alpha: 0.8);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: LiquidGlass(
        borderRadius: BorderRadius.circular(28),
        tint: _isDark ? const Color(0xFF121B2A) : Colors.white,
        opacity: _isDark ? 0.9 : 0.62,
        gloss: 1.0,
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: style.accent.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    style.number.toString().padLeft(2, '0'),
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: _isDark ? Colors.white : AppColors.ink,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        style.title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: ink,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        style.hint,
                        style: TextStyle(
                          fontSize: 11.5,
                          height: 1.35,
                          color: sub,
                        ),
                      ),
                    ],
                  ),
                ),
                if (used)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: style.accent.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: style.accent.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      '正在用',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: _isDark ? Colors.white : AppColors.ink,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.fromLTRB(5, 18, 5, 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(30),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: _isDark
                      ? const [Color(0xFF23324B), Color(0xFF0A1122)]
                      : [
                          style.accent.withValues(alpha: 0.19),
                          Colors.white.withValues(alpha: 0.52),
                          style.accent.withValues(alpha: 0.10),
                        ],
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: _isDark ? 0.13 : 0.56),
                ),
              ),
              child: MediaQuery.removePadding(
                context: context,
                removeBottom: true,
                child: buildAppDock(
                  style: style,
                  index: _tab,
                  onSelect: (i) => setState(() => _tab = i),
                  onAdd: () {
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(
                          behavior: SnackBarBehavior.floating,
                          duration: const Duration(seconds: 2),
                          content: Text(
                            '在真正用的时候，点「记一笔」会打开记账面板',
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        ),
                      );
                  },
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '点图标，或者按住底栏横着拖',
                    style: TextStyle(fontSize: 11.5, color: sub),
                  ),
                ),
                if (used)
                  const Text(
                    '就用这个',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.inkSoft,
                    ),
                  )
                else
                  FilledButton(
                    onPressed: () => _apply(context),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      textStyle: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    child: const Text('就用这个'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _apply(BuildContext context) async {
    final store = AppScope.of(context);
    await store.updateSettings(
      store.settings.copyWith(dockStyle: widget.style.name),
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
          content: Text(
            '底栏已经换成「${widget.style.title}」',
            style: const TextStyle(fontSize: 12.5),
          ),
        ),
      );
  }
}
