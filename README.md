# 小金库

一款简洁、好用的本地记账与存钱应用。界面清爽、按钮够大，适合各个年龄段的用户记录日常收支、安排预算和慢慢攒钱。

应用平时完全离线，账本只保存在这台手机上。没有账号、没有广告、没有理财或借贷内容，也不收集任何个人信息。

## 功能

- **收支记账**：收入、支出切换，金额、分类、备注，自动记录时间。
- **流水记录**：按天查看全部历史记录，可按收入/支出、指定日期筛选，并可按时间从早到晚或从晚到早排序；点击查看详情或删除。
- **存钱目标**：可以建立多个目标，显示已存金额、进度和还差多少；存满有完成提示，预留金额与可用金额分开计算。
- **每周预算**：可选一种支出分类（如餐饮、交通、购物等）单独设置每周预算，接近上限时给出温和提示。
- **本月统计**：本月收入、支出、结余、存钱率，以及按分类花费的环形图。
- **个人资料**：在“我的”里设置名字和头像（从相册选择，只保存在本机），首页会同步显示。
- **自动更新**：每次打开时在后台检查 GitHub Release（不会打断使用，可在设置里关闭）；发现新版本时可以一键下载并安装。下载前会给直连和多条加速线路同时测速，自动选择最快的一条，并用最多 16 路并行下载，完成后校验 SHA-256。

## 界面

- 纯白背景、黑色主文字与按钮，整体简洁克制；
- 设置按钮采用液态玻璃样式，固定在首页、流水、存钱、统计、我的右上角，滚动或切换页面都不会消失；
- 底部为五栏导航（首页、流水、存钱、统计、我的）+「记一笔」按钮，可左右拖动切换；
- 记账、目标、统计、设置页面采用统一的简洁卡片与圆角按钮样式。

## 环境

- Flutter 3.50.x（Dart 3.14.x）
- Android SDK 36（minSdk 24，即 Android 7.0 及以上）
- JDK 17

## 运行

```bash
flutter pub get
flutter run
```

如果依赖下载较慢，可以使用国内镜像：

```bash
set PUB_HOSTED_URL=https://pub.flutter-io.cn
set FLUTTER_STORAGE_BASE_URL=https://storage.flutter-io.cn
flutter pub get
```

## 打包 APK

Debug 包：

```bash
flutter build apk --debug
```

Release 包：

```bash
flutter build apk --release
```

输出位置：`build/app/outputs/flutter-apk/app-release.apk`。

正式发布时，在 `android/key.properties` 中配置自己的签名（可参考 `android/key.properties.example`），不要把 keystore 和密码提交到仓库。

## 发布自动更新

1. 在 GitHub 上创建一个 Public 仓库，把版本号同步更新到 `pubspec.yaml` 和 `lib/app_info.dart`。
2. 打包签名后的 Release APK，上传到 GitHub Releases，标签用 `v版本号`（例如 `v2.2.1`）。
3. 把 `lib/app_info.dart` 里的 `defaultUpdateUrl` 改成你的仓库地址，或者让用户在“设置 → 更新仓库”中自行填写。
4. Release 正文保持简短：写一句“修复已知问题”即可；隐藏标记 `<!-- xiaojinku-build: 14 -->` 用于同版本号/同版本名的修复更新。
5. 应用内检查更新只会对比版本号与构建号，已经是最新版本时不会提示更新；更新弹窗里的说明统一显示“修复已知问题”。

## 项目结构

```
lib/
  app_info.dart          应用信息与更新仓库地址
  app_scope.dart         全局数据作用域
  core/                  主题、金额日期格式化、纯计算逻辑
  data/                  数据模型、分类、文案、Hive 存储
  services/              更新检查/下载/安装、系统链接
  ui/                    页面与通用组件
android/                 Android 工程与签名配置
test/                    单元测试
```

## 数据与隐私

- 数据保存在本机 Hive 中：收支记录、存钱目标、设置、个人资料（名字和头像）。
- 应用没有账号、广告、统计或崩溃上报 SDK。
- 卸载应用或在“设置 → 清空所有数据”即可删除全部本机数据。
- 默认每次打开 App 会在后台访问 GitHub 的更新记录（只读取版本信息，不下载）；可在“设置 → 自动检查更新”关闭。
- 只有点击“下载并安装”后才会下载 APK；头像不会上传，只以 base64 形式保存在本机。

## 自定义

- 分类与图标：`lib/data/catalog.dart`
- 欢迎页文案：`lib/data/texts.dart`
- 主题配色：`lib/core/theme.dart`
- 存钱目标图标规则：`lib/data/catalog.dart`

## 许可

MIT License，详见 `LICENSE`。
