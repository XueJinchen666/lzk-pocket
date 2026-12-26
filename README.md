# 小金库 · 李政坤的记账存钱本

一个给初中生、学生管零花钱的 Flutter 安卓 App。  
**账本只存本地，只有「检查更新」时会联网；无广告、不登录、不收集任何个人信息。**

<p align="center">
  <img src="assets/images/app_icon.png" width="120" alt="小金库图标">
</p>

<p align="center">
  <img src="docs/screenshots/home_glass.png" width="200" alt="首页">
  <img src="docs/screenshots/records_glass.png" width="200" alt="流水">
  <img src="docs/screenshots/calendar_glass.png" width="200" alt="记账日历">
  <img src="docs/screenshots/weekly_glass.png" width="200" alt="每周战绩">
</p>

---

## 这是什么

「小金库」是一个**只给一个人用**的零花钱记账 App。它不教炒股、不卖理财、不推借贷，也不做复杂报表，只做四件事：

1. 记下每一笔收入和支出，知道钱去哪儿了；
2. 给想买的东西立一个存钱目标，慢慢攒；
3. 每周零食预算快超了，温和提醒一下；
4. 用勋章和每周战绩，慢慢养成记账习惯；
5. 每周给这周的表现打个战绩，看看有没有进步；
6. 拿不准要不要买的东西，先放进「冷静清单」放三天。

App 里用了使用者 **李政坤** 的名字和制作人 **薛景辰** 的信息，也加入了一点《无畏契约》风格的彩蛋（ACE、红蓝配色、特工卡面、原创表情包和音效）。所有图案和音效都是为本项目**原创绘制/合成**的，不包含 Riot Games 的官方图片或音频。

> 如果你是 clone 这个项目的人：名字、预算、吐槽文案都可以改，见[「想改成自己的」](#想改成自己的)。

---

## 为什么适合学生

- **平时不联网**：只有点「检查更新」时访问 GitHub，账本本身不会上传。
- **没有账号、没有广告、没有内购**：打开就能用。
- **没有理财、股票、借贷内容**：不出现「资产」「负债」「现金流」这类词。
- **不收集个人信息**：没有统计 SDK、没有崩溃上报、没有第三方登录。
- **关掉备份**：`allowBackup=false`，数据不会跟着云备份跑。
- **大按钮、低饱和配色**：单手能点，字也通俗。
- **大额支出会拦一下**：超过提醒线时，弹出一句略带吐槽的话，再给三个选择：收手、放进冷静清单、还是想买。
- **不靠意志力硬扛**：冷静清单先放三天，到期再决定，避免一时上头。

### 关于「吐槽」的尺度

大额提醒是本项目特意加入的「熟人式吐槽」，例如：

> 「你喝多了？李政坤，¥80.00 够买好几箱零食了，冷静一下。」

它的目的是让使用者停一下，不是骂人，也不含脏话。所有句子都在 `lib/data/texts.dart` 里，家长可以自行增删、改语气。

---

## 功能

### 1. 收支录入

- 收入 / 支出切换；
- 收入分类：零花钱、压岁钱红包、家务奖励、其他；
- 支出分类：文具、零食饮品、交通、书本资料、游戏、礼物、其他；
- 填金额、选分类、写备注（可不写），**时间自动记录**；
- 大额支出会先停一下，给三个选择：**这波收手**、**先放冷静清单**、**还是想买**；
- 记账成功有轻轻一声「叮」。

### 2. 存钱目标

- 可以建多个目标：目标名称 + 目标金额；
- 显示进度条、已存金额、还差多少；
- 支持 10 / 20 / 50 / 全部 快捷存入；
- 存满后弹出 **ACE 恭喜动画**（黑底、红角、彩带、原创音效）；
- 每存进一笔，会弹一张「棒棒棒棒」原创表情卡，配一声短音效；
- 完成的目标会移到「已经完成」，对应的预留金额回到「能自由花」。

### 3. 每周零食预算

- 默认每周 ¥30，可在设置里改；
- 只统计「零食饮品」分类，周一到周日；
- 快超支时只做温和提示，不弹惊吓式警告。

### 4. 统计

- 只做**本月**收支汇总 + 一张环形饼图；
- 直接看到钱花在哪些分类上；
- 不做复杂报表、不画趋势线。

### 5. 勋章

6 枚勋章：

| 勋章 | 条件 |
|---|---|
| 第一笔 | 写下第一笔收支 |
| 七日不断 | 连续记账 7 天 |
| 第一个目标 | 完成第一个存钱目标 |
| 存钱小能手 | 本月存钱率达到 20% |
| 目标收藏家 | 立下 3 个存钱目标 |
| 说到做到 | 完成 3 个存钱目标 |

### 6. 安静打开，不打扰

- v1.7.0 起取消了每次打开 App 的顶部随机提示弹层，首页也不再放「今日一句」；
- 打开就是账本，不催、不啰嗦；
- 「大额提醒」和「每周战绩」里的反馈保留，仍然只在需要的时候出现。

### 7. 流水

- 全部历史记录；
- 按天分组，支持「全部 / 收入 / 支出」筛选；
- 点开看详情，可删除；
- 长按也可以删除。

### 8. 设置

- 每周零食预算、大额提醒线；
- 音效开关；
- 数据说明、清空全部数据；
- **更新**：仓库地址已经内置，点一下就能检查、下载、安装新版本；也可以在设置里换成自己的仓库；
- **关于**：制作人、首席体验官、技术栈、版本、MIT；
- 平时离线、无广告、不登录；只有更新时联网。

### 9. 每周战绩卡

- 首页一张 navy 战绩卡，给本周一个 **S / A / B / C** 评级；
- 看本周收入、支出、存下、出勤天数和「收手」次数；
- 点开有详细战绩：7 天出勤点、零食预算进度、存钱率；
- 评级只看三件事：有没有坚持记、有没有存下、零食有没有超预算。

### 10. 冷静清单

- 想买但拿不准的东西，先放进冷静清单，**放三天**；
- 到期前可以「再等 3 天」或「算了不买」；
- 「算了不买」会记一次收手，给每周战绩加分；
- 三天后如果真的还想要，也可以从清单里直接记一笔支出。

### 11. 记账日历

- 统计页有一张月历，记过账的日子会亮起来；
- 点某一天，能看到当天的每一笔；
- 只用来回看，不做复杂分析。

### 12. 液态玻璃界面

- 暖色柔光背景，卡片、周报卡和弹窗都是半透明果冻玻璃：超椭圆圆角、白边、高光；
- 底部是官方 `GlassTabBar`（首页 / 流水 / 存钱 / 统计 / 勋章），选中镜片可以按住左右拖，拖过标签时有折射与弹簧回弹；
- 「记一笔」是右侧独立的 `GlassButton`，按下去也会 Q 弹拉伸，不挡页面内容；
- 卡片、底部弹窗和底栏使用官方 `liquid_glass_widgets` 1.33.0 的 `GlassContainer`、`GlassModalSheet`、`GlassTabBar`、`GlassPage` 体系；
- 没有自己写十款备用底栏；v1.8.0 起只保留官方这一套。
- v1.4.0 继续打磨：超椭圆圆角、玻璃高光与按压回弹；Dock 指示条滑动、图标弹性放大；
- 全局 iOS 风格页面滑入、回弹滚动；流水筛选和收支切换使用会滑动的玻璃分段控件；
- 设置里的开关保留原来的珊瑚色 Material 样式（v1.9.0 起不再使用 iOS 绿开关）。
- **v1.5.0 流畅优化**：移除了会造成安卓掉帧的大面积实时背景模糊，改用半透明渐变、镜面高光和柔和阴影来保留果冻玻璃的观感；页面转场、滚动和弹窗都更轻快。
- **v1.6.0 ~ v1.7.0（已归档）**：曾做过十款可切换底栏、手写的白色磨砂透镜、柔光背景和滚动收起的玻璃标题。v1.8.0 把这套手写底栏换成了官方组件，旧实验室入口已移除。
- **v1.9.0 性能与手感**：官方玻璃档位降到 standard，背景柔光改为 5 帧/秒，底栏镜片回弹加速；删掉未用的手写玻璃外壳与多余参数；设置/冷静清单改用不透明的柔光底 + easeOutBack 弹入路由，消除设置页转场残影；右上角设置按钮两态都用可按压液态玻璃；音效开关改回原来的珊瑚色；
- **v1.8.0 官方液态玻璃**：接入 `liquid_glass_widgets` 1.33.0 —— 可拖拽的 `GlassTabBar`、自适应高度的 `GlassModalSheet` 面板、`GlassContainer` 卡片、`GlassSwitch` 开关、`GlassPage` 共享渲染层；`记一笔` 换成带拉伸回弹的 `GlassButton`。

> 这是一套独立的苹果风格实现，不是苹果公司的代码；它与 iOS 的观感接近，但系统内部算法不会完全一样。

### 13. 制作人与更新

- 设置里写明：制作人 **薛景辰**、首席体验官 **李政坤**、Flutter / Hive、MIT；
- **v1.5.0 已内置官方仓库地址**，不用再手动填写，点「检查更新」就会读取 GitHub 仓库的最新 Release；
- 有新版本会在 App 内下载 APK，然后打开系统安装器；
- 家长只需要在 GitHub 上传新版本，不用重新填链接；
- 第一次更新时允许「安装未知应用」即可；
- **v1.4.0 及更早版本没有内置更新地址**：请先手动安装一次 v1.5.0，以后就能直接一键更新；也可以先在旧版设置里填一次仓库地址。

---

## 界面截图

| 第一次打开 | 首页 |
|---|---|
| ![欢迎页](docs/screenshots/welcome_glass.png) | ![首页](docs/screenshots/home_glass.png) |

| 流水 | 存钱目标 |
|---|---|
| ![流水](docs/screenshots/records_glass.png) | ![存钱目标](docs/screenshots/goals_glass.png) |

| 记账日历 | 勋章 |
|---|---|
| ![记账日历](docs/screenshots/calendar_glass.png) | ![勋章](docs/screenshots/badges_glass.png) |

| 冷静清单 | 更新与制作人 |
|---|---|
| ![冷静清单](docs/screenshots/cooling_glass.png) | ![设置](docs/screenshots/settings_glass.png) |

| 大额提醒 | ACE 庆祝 |
|---|---|
| ![大额提醒](docs/screenshots/large_expense_glass.png) | ![ACE](docs/screenshots/ace.png) |

| 记一笔 | 每周战绩 |
|---|---|
| ![记一笔](docs/screenshots/add_record_glass.png) | ![每周战绩](docs/screenshots/weekly_glass.png) |

> 截图除欢迎页外，是用 `--dart-define=DEMO_SEED=true` 的演示数据拍的；欢迎页是全新安装、空账本的状态。正式安装后也是空账本，从第一笔开始记。

---

## 技术栈

| 项目 | 选择 |
|---|---|
| 框架 | Flutter 3.50.3 / Dart 3.14.3 |
| 本地存储 | Hive 2.2.3 + hive_flutter 1.1.0 |
| 图表 | 手写 `CustomPainter` 环形图（没有引入 fl_chart） |
| 音效 | Android 原生 `SoundPool`，通过 MethodChannel 播放 `res/raw` 里的 wav |
| 状态管理 | `ChangeNotifier` + `InheritedNotifier`，没有引入额外状态库 |
| 目标平台 | Android（`flutter create` 时同时生成了 Web，仅用于开发预览） |
| 当前版本 | 1.9.0+10（官方 GlassTabBar + GlassModalSheet + GlassContainer） |

**第三方依赖 3 个**：`hive`、`hive_flutter`（本地存储），以及 `liquid_glass_widgets` 1.33.0（MIT，本地渲染的官方液态玻璃组件库，不含任何联网逻辑或统计 SDK）。国际化用 Flutter 自带的 `flutter_localizations`，自动更新用 `dart:io HttpClient`。

---

## 运行方法

### 环境要求

- Flutter SDK（本项目在 **3.50.3 stable** 上测试通过；建议用同版本或更新的 stable）
- Dart 3.14.3+
- Android SDK（compileSdk 36 / build-tools 36.0.0）
- JDK 17
- 一台 **Android 7.0（API 24）及以上** 的手机，或 Android 模拟器

检查环境：

```bash
flutter doctor -v
```

> **Windows 中文路径提醒**：Flutter 的 release AOT 编译器对中文路径支持不好。如果项目放在 `D:\安卓软件开发\...` 这类含中文的目录，直接 `flutter build apk` 可能报 `Unable to read file ... app.dill`。这时可以先用 `subst` 把目录映射成英文盘符再构建：
>
> ```bat
> subst X: "D:\安卓软件开发\lzk-pocket"
> X:
> cd \
> flutter build apk --release
> subst X: /d
> ```
>
> 只运行调试通常不受影响，但最稳妥的做法还是把项目放在纯英文路径（例如 `D:\dev\lzk-pocket`）。本仓库自带的 APK 是在英文路径下构建的。

### 拉取与运行

```bash
git clone https://github.com/<你的用户名>/<仓库名>.git
cd <仓库名>

flutter pub get
flutter devices      # 确认手机/模拟器已连接
flutter run
```

首次运行会自动创建 Hive 数据库，不需要任何配置。

### 只想看界面（不接手机）

项目保留了 Web 入口，方便在电脑上预览：

```bash
flutter run -d chrome
```

Web 版仅用于开发预览，正式使用请装 Android APK。Web 版的数据存在浏览器 IndexedDB 里，和手机不互通。

---

## 打包 APK

### 1. 直接打一个能装的包

```bash
flutter build apk --release
```

输出文件：

```text
build/app/outputs/flutter-apk/app-release.apk
```

把 APK 发到手机安装即可。第一次安装需要在系统里允许「安装未知来源应用」。

### 2. 按 CPU 架构拆包（体积更小）

```bash
flutter build apk --split-per-abi
```

会得到：

```text
build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk
build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
build/app/outputs/flutter-apk/app-x86_64-release.apk
```

大多数近年手机用 `app-arm64-v8a-release.apk`。

### 3. 安装到手机

```bash
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

> **签名说明**：仓库里没有 `android/key.properties` 时，release 构建会自动退回 debug 签名，方便别人 clone 后直接编译。  
> 如果你想长期发布、覆盖安装，请自己生成一个 keystore，并配置 `android/key.properties`（模板见 `android/key.properties.example`）。**keystore 和密码不要提交到 Git。**

生成 keystore 的示例：

```bash
keytool -genkey -v \
  -keystore ~/lzk-release.jks \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias lzk
```

然后在 `android/key.properties` 写：

```properties
storePassword=你的store密码
keyPassword=你的key密码
keyAlias=lzk
storeFile=/绝对路径/lzk-release.jks
```

---

## 上传到 GitHub

先在 GitHub 网页上新建一个**空仓库**（不要勾选 Add a README / .gitignore / license），然后在本项目根目录执行：

```bash
git init
git add .
git commit -m "feat: 小金库 v1.9.0，性能与手感液态玻璃组件"
git branch -M main
git remote add origin https://github.com/<你的用户名>/<仓库名>.git
git push -u origin main
```

### 用 GitHub Release 发布 APK

1. 打开仓库页面 → 右侧 **Releases** → **Draft a new release**；
2. Tag 填 `v1.9.0`，标题填「小金库 v1.9.0」；
3. 上传 `build/app/outputs/flutter-apk/app-release.apk`；
4. 写一点更新说明，点 **Publish release**；
5. 别人在 Release 页面点 APK 就能下载安装。

### App 内的「检查更新」怎么用

1. v1.5.0 已经内置 `https://github.com/XueJinchen666/lzk-pocket`，设置里显示「已内置」，不用填写；
2. 点「检查更新」，App 会请求 GitHub 仓库的最新 Release；
3. 有新版本就在 App 内下载 APK，然后打开系统安装器；
4. 第一次安装会要求允许「安装未知应用」，允许一次即可；
5. 覆盖安装会保留数据，前提是使用同一个 keystore 签名。

想换成自己的仓库：设置 → 更新仓库 → 改成自己的 `owner/repo` 或 GitHub 链接；留空保存就恢复内置仓库。

> 自动更新只读取公开仓库的 Release，不登录、不上传账本，也不做后台轮询。

> 同一个 keystore 才能覆盖安装旧版本。请把 keystore 和密码单独备份好；丢了就只能换包名重新发布。

### 别人 clone 之后

```bash
git clone https://github.com/<你的用户名>/<仓库名>.git
cd <仓库名>
flutter pub get
flutter build apk --release
```

没有 `key.properties` 也能编译（debug 签名）。想自己签名就按上面的模板配置。

---

## 项目结构

```text
.
├── android/                  # 安卓工程、启动图标、SoundPool 原生桥
│   ├── app/src/main/
│   │   ├── AndroidManifest.xml   # INTERNET 仅用于检查更新
│   │   ├── kotlin/.../MainActivity.kt
│   │   └── res/raw/          # 9 个原创音效（ace/alert/coin/pop/bang/yay/economy/full/hold）
│   ├── key.properties.example
│   └── gradle/wrapper/
├── assets/images/            # 图标、特工卡、徽章底图
│   └── stickers/             # 8 张原创表情包
├── docs/screenshots/         # README 截图
├── lib/
│   ├── core/                 # 主题、金额/日期格式、连续记账、每周评级
│   ├── data/                 # Hive 模型、分类、文案、AppStore
│   ├── services/             # 原生音效桥、更新检查/下载/安装桥
│   ├── ui/                   # 5 个 tab + 设置 + 冷静清单 + 各种弹窗
│   │   └── widgets/liquid_glass.dart # 液态玻璃组件（Blur / 高光 / 玻璃弹窗）
│   ├── app_info.dart         # 版本、制作人信息
│   ├── app_scope.dart
│   └── main.dart
├── test/                     # 25 个纯逻辑与更新地址解析测试
├── pubspec.yaml
├── README.md
├── LICENSE
└── .gitignore
```

### 数据存在哪

Hive 会在这台手机的 App 私有目录里创建四个 box：

- `records`：每一笔收支；
- `goals`：存钱目标；
- `cooling`：冷静清单；
- `settings`：预算、提醒线、开关、勋章解锁时间、更新仓库、收手记录。

**账本不上传、不备份、不同步**；只有你主动点「检查更新」时，App 才会访问 GitHub。卸载 App 或「清空全部数据」后，这些记录就没了。

更完整的权限、密钥、内容适龄性和个人信息检查见 [docs/SECURITY_REVIEW.md](docs/SECURITY_REVIEW.md)。

---

## 想改成自己的

这个 App 默认是给李政坤一个人用的。如果你想改成自己的名字或语气，改这几处：

1. **名字**：全局搜索 `李政坤`，主要在
   - `lib/data/texts.dart`（大额吐槽句）
   - `lib/ui/home_page.dart`（问候语）
   - `lib/ui/widgets/welcome_sheet.dart`（首次欢迎）
   - `lib/ui/widgets/celebration.dart`（ACE 副标题）
   - `lib/ui/widgets/add_record_sheet.dart`（大额弹窗标题）
   - `lib/app_info.dart`（制作人 / 首席体验官）
   - `lib/ui/cooling_page.dart`（冷静清单）
2. **预算 / 提醒线 / 更新仓库**：App 内「设置」里直接改，不用改代码。
3. **分类**：`lib/data/catalog.dart`。
4. **吐槽句 / 财商提示 / 存钱表情文案**：`lib/data/texts.dart`。
5. **图标 / 特工卡 / 表情包 / 音效**：替换 `assets/images/`、`assets/images/stickers/` 和 `android/app/src/main/res/raw/` 里的同名文件即可。
6. **包名**：`android/app/build.gradle.kts` 的 `applicationId`，以及 `MainActivity.kt` 的 package。改包名等于换一个 App，旧数据不会自动迁移。

> **隐私提醒**：如果要把仓库公开，README、截图和代码里会出现「李政坤」这个真实姓名。公开前建议先改成昵称；如果只是私人仓库或只给家人用，保留真实姓名也可以。

---

## 素材与版权

- App 图标、特工卡、徽章底图、8 张表情包、9 个音效均为本项目脚本/代码原创生成；
- 视觉上致敬《无畏契约》的红蓝配色和「ACE」梗，但**没有使用 Riot Games 的官方图片、Logo、角色图或音频**；
- 本项目与 Riot Games 无关联，也不是官方产品；
- 代码和原创素材以 MIT 协议开源，详见 [LICENSE](LICENSE)。

如果你想换成官方素材，请先阅读 Riot 的 fan content / legal 政策，并自行承担版权责任；本项目选择不打包官方素材，是为了让仓库可以安全公开。

---

## 更新记录

- **v1.9.0**：性能与手感优化 —— 官方玻璃统一 standard 档、背景柔光降到 5fps、GlassTabBar 镜片拉伸/回弹缩短；删掉未用手写外壳与参数；设置/冷静清单路由改成不透明柔光底 + Q 弹滚入（残影修复）；右上角设置按钮常驻并改为液态玻璃；音效开关改回原来的珊瑚色样式。
- **v1.8.0**：全面接入 `liquid_glass_widgets` 1.33.0 官方液态玻璃组件 —— 可拖拽折射的 GlassTabBar、带 Q 弹拉伸的 GlassButton、GlassContainer 卡片、GlassSheet/GlassModalSheet 底部面板、GlassPage 渲染层；移除旧手写十款底栏、设置里的底栏实验室和手写透镜代码；保留 v1.7.0 的静态柔光背景、滚动收起玻璃标题和隐藏底部手势线。
- **v1.7.0**：白色磨砂透镜（更通透，拖拽带回弹和折光），流体柔光背景，滚动自动收起的玻璃标题，隐藏底部手势条保留状态栏；去掉每次启动的随机提示和首页「今日一句」。
- **v1.6.0**：底栏实验室 —— 十款风格动态底栏（伸缩标签 / 浮岛让位 / 弹线落点 / 磨砂透镜 / 翻面选中 / 环轨居中 / 抽屉书签 / 聚光追踪 / 双岛开合 / 墨滴相连），点击、按住横滑都能切换；选择保存在本机，默认「磨砂透镜」。
- **v1.5.0**：性能修复 —— 移除大面积实时 `BackdropFilter`，保留玻璃渐变/高光/阴影；更新仓库改为开箱即用，设置页显示「已内置」并可自定义，下载前检查文件完整性。
- **v1.4.0**：玻璃细节打磨 —— 超椭圆圆角、高光与按压回弹，Dock 指示条平滑滑动，iOS 页面切换与回弹滚动，玻璃分段控件，iOS 风格开关。
- **v1.3.0**：液态玻璃 UI —— 柔光背景、果冻卡片、悬浮玻璃 Dock、右侧记一笔、玻璃底部弹窗。
- **v1.2.0**：一键自动更新（检查 GitHub Release、下载 APK、打开安装器）、文案去 AI 味和多余标点、删除两段底部说教、设置页更新仓库。
- **v1.1.0**：每周战绩卡、冷静清单、记账日历、收手计数、原创表情包、9 个音效、制作人信息、检查更新入口。
- **v1.0.0**：第一个可安装版本，收支、存钱目标、每周零食预算、统计、勋章、随机提示、流水。

---

## 常见问题

**Q：`flutter pub get` 很慢 / 超时？**  
A：国内网络可以设置 Flutter 镜像：

```bash
export PUB_HOSTED_URL=https://pub.flutter-io.cn
export FLUTTER_STORAGE_BASE_URL=https://storage.flutter-io.cn
```

Windows PowerShell：

```powershell
$env:PUB_HOSTED_URL="https://pub.flutter-io.cn"
$env:FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"
```

**Q：Gradle 下载超时？**  
A：第一次构建要下载 Gradle 发行包和 Android 依赖，网络不好时容易卡住。可以配置代理，或手动把对应版本的 Gradle 放进 `~/.gradle/wrapper/dists/` 缓存目录。项目本身没有绑定任何镜像。

**Q：为什么统计页只有本月？**  
A：这是刻意做的减法。学生只需要看懂「这个月钱花哪了」，不需要复杂报表。

**Q：为什么没有云同步 / 多设备？**  
A：这个 App 的账本只存本机、不收集信息。换手机请用系统换机工具或手动截图，不经过任何服务器；只有检查更新时才联网。

**Q：数据丢了能恢复吗？**  
A：不能。Hive 数据在 App 私有目录，卸载即删除；项目没有备份功能，这是隐私换来的代价。

**Q：大额提醒太凶 / 太轻？**  
A：改 `lib/data/texts.dart` 里的 `largeExpenseLines`，或者直接在设置里调大提醒线。

**Q：设置里的「检查更新」会自动下载安装吗？**  
A：会。v1.5.0 起已经内置仓库地址，直接点「检查更新」即可；App 会读取最新 Release、下载 APK 并打开系统安装器。第一次需要允许「安装未知应用」，覆盖安装会保留数据。v1.4.0 及更早版本需要先手动装一次 v1.5.0。

---

## 免责声明

本项目是个人记账工具，不构成任何理财、投资、借贷建议。  
App 里的「存钱率」「预算」只是帮助养成习惯的小工具，不评价任何人的消费选择。

---

## 制作

- 制作人：**薛景辰**
- 首席体验官：**李政坤**
- 技术栈：Flutter 3.50.3 / Dart 3.14.3 / Hive
- 版本：v1.9.0+10
- 许可：MIT

---

## License

[MIT](LICENSE) © 2026 小金库 contributors
