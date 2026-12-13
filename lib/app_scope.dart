import 'package:flutter/widgets.dart';

import 'data/store.dart';

/// 把 AppStore 放进 Widget 树。
/// 用 InheritedNotifier，store.notifyListeners() 时依赖它的页面会自动重建。
class AppScope extends InheritedNotifier<AppStore> {
  const AppScope({
    super.key,
    required AppStore store,
    required super.child,
  }) : super(notifier: store);

  static AppStore of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope?.notifier != null, 'AppScope 没有找到，检查 main.dart 是否包了 AppScope');
    return scope!.notifier!;
  }
}
