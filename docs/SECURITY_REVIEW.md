# 敏感内容与隐私检查

> 检查日期：2026-12-26（v1.8.0 更新）
> 检查范围：`lib/`、`android/`、`assets/`、`docs/`、`README.md`、依赖清单。
> 结论：**没有广告、追踪、理财/借贷内容或第三方密钥；账本数据只存本机。自动更新共用的网络与安装 APK 能力，只在你点「检查更新」时使用；v1.8.0 新增了开源界面依赖 `liquid_glass_widgets` 1.33.0（MIT），没有新增权限；所有玻璃效果都在本机用着色器绘制，不联网。**
> 需要家长/发布者注意的只有两点：真实姓名「李政坤 / 薛景辰」出现在代码和截图里；发布 Keystore 必须留在本机、不能提交。

---

## 1. 联网与权限

| 检查项 | 结果 |
|---|---|
| `AndroidManifest.xml` 是否有 `android.permission.INTERNET` | **有**，仅用于「检查更新」 |
| 是否有 `REQUEST_INSTALL_PACKAGES` | **有**，用于打开系统安装器安装新 APK |
| `lib/` 是否调用 `http`、`dio`、`WebView`、`Socket` | **没有** |
| `lib/` 是否使用 `dart:io HttpClient` | **有**，只在 `lib/services/update_service_io.dart` 里访问 `api.github.com` 和 Release 里的 APK 地址 |
| 是否有广告 SDK / 统计 SDK / 崩溃上报 SDK | **没有** |
| 是否有账号、登录、支付、内购 | **没有** |
| 是否有云端备份 | **没有**，`allowBackup="false"`、`fullBackupContent="false"` |
| 是否请求存储、定位、通讯录、相机、麦克风权限 | **没有** |
| 是否允许明文流量 | **没有**，`usesCleartextTraffic="false"`；更新只走 HTTPS |

### 自动更新做了什么

1. v1.5.0 内置了 `https://github.com/XueJinchen666/lzk-pocket` 作为默认仓库，不需要再填；用户也可以在设置里换成别的仓库；
2. 点「检查更新」时，App 请求 `https://api.github.com/repos/{owner}/{repo}/releases/latest`；
3. 如果最新 Release 的 tag 比当前版本新，就下载 Release 里的 `.apk`；
4. 下载到 App 私有 cache 目录，通过 `FileProvider` 交给系统安装器；
5. Android 8+ 第一次需要用户允许「安装未知应用」。

它不会上传账本、不会登录账号、不会后台上报，也不会自动轮询。家长只需要在 GitHub 上传新 APK，App 端点一下即可。

## 2. 本地数据

Hive 在 App 私有目录里创建四个 box：

- `records`：收支记录；
- `goals`：存钱目标；
- `cooling`：冷静清单；
- `settings`：预算、提醒线、开关、勋章时间、更新仓库、收手记录。

这些数据：

- 不离开手机；
- 不进入系统云备份；
- 不经过任何服务器；
- 卸载 App 或「清空全部数据」即删除。

没有收集设备号、IMEI、位置、通讯录、照片或任何账号信息。唯一与个人相关的信息，是代码和界面里写死的使用者/制作人姓名。

## 3. 密钥与凭据

| 检查项 | 结果 |
|---|---|
| 仓库里是否包含 `android/key.properties` | 本地有，但已被 `.gitignore` 忽略；**最终提交目录会排除** |
| 仓库里是否包含 `*.jks` / `*.keystore` | **没有**，签名文件在项目目录之外 |
| 是否有 API Key、Token、数据库密码、云服务凭据 | **没有** |
| 是否有真实手机号、邮箱、身份证号 | **没有** |

`android/key.properties.example` 只有占位符，不含真实密码。

> 发布前务必确认 `git status` 里没有 `key.properties`、`*.jks`、`*.keystore`、`local.properties`。

## 4. 内容适龄性

- 没有广告、抽奖、充值、付费墙；
- 没有股票、基金、借贷、信用卡、理财课程；
- 没有外部聊天、社交、陌生人私信；
- 没有脏话、色情、暴力、赌博内容；
- 大额提醒是「熟人式吐槽」，例如「你喝多了？李政坤 ¥80.00 够买好几箱零食了 冷静一下」，属于调侃语气，不鼓励饮酒，也不含侮辱性词汇；
- 所有吐槽句都可以在 `lib/data/texts.dart` 里删除或改写；
- 「冷静清单」「收手」是行为引导，不评价消费选择；每周评级只用于自嘲式反馈，不排名、不惩罚。

### 关于「你喝多了」

这是一句中文口语里的夸张吐槽，用来表达「这个金额有点上头」，不是饮酒引导。如果家长觉得不合适，直接删掉 `largeExpenseLines` 里含这句话的两条即可，不影响功能。

## 5. 版权与素材

- `assets/images/` 里的 App 图标、特工卡、徽章底图，以及 `assets/images/stickers/` 里的 8 张表情包，均由本项目脚本原创绘制；
- `android/app/src/main/res/raw/` 里的 9 个 wav 由脚本合成；
- 视觉上参考《无畏契约》的红蓝配色和「ACE」梗，但**没有打包 Riot Games 的官方图片、Logo、角色图或音频**；
- README 里只在说明文字中提到《无畏契约》，App 界面本身不出现该商标；
- 项目与 Riot Games 无关联，也不是官方产品。

这样处理的理由：Riot 的 fan content 政策允许的同人创作范围，与「把素材放进公开 GitHub 仓库再分发」并不是一回事。为了仓库能安全公开，本项目选择原创素材；想换官方素材的人需要自行阅读并遵守 Riot 的政策。

## 6. 个人信息提醒

代码、界面和截图里出现了使用者真实姓名「李政坤」和制作人「薛景辰」，包名 `com.lizhengkun.pocket` 也包含姓名拼音：

- `lib/data/texts.dart`（大额吐槽）；
- `lib/ui/home_page.dart`（问候）；
- `lib/ui/widgets/welcome_sheet.dart`（首次欢迎、制作人）；
- `lib/ui/widgets/celebration.dart`（ACE 副标题）；
- `lib/ui/widgets/deposit_celebration.dart`（存钱表情文案）；
- `lib/ui/widgets/add_record_sheet.dart`（大额弹窗标题）；
- `lib/ui/cooling_page.dart`（冷静清单）；
- `lib/ui/settings_page.dart`（关于页、制作人）；
- `lib/app_info.dart`（制作人 / 首席体验官）；
- `README.md` 和 `docs/screenshots/`。

如果仓库只给家人看，保留没问题；如果要公开到 GitHub，建议先把名字换成昵称，再重新截图。README 的「想改成自己的」一节写了具体位置。

## 7. 依赖审计

`pubspec.yaml` 的直接依赖：

```yaml
flutter:
flutter_localizations:
hive: ^2.2.3
hive_flutter: ^1.1.0
liquid_glass_widgets: 1.33.0   # MIT，本地渲染的液态玻璃组件
```

`liquid_glass_widgets` 只提供界面组件（玻璃容器、可拖拽底栏、弹层、开关、着色器），不含统计、广告、账号或网络请求；它的源码和 LICENSE 随 pub 缓存分发。

开发依赖只有 `flutter_test` 和 `flutter_lints`。没有引入：

- 网络库（自动更新用 Flutter 自带 `dart:io HttpClient`）；
- 广告/统计 SDK；
- 图表库；
- 音频插件；
- 状态管理库；
- 任何需要账号或云服务的包。

`hive` 是一个纯本地键值数据库，不包含网络代码。

## 8. 发布前检查清单

- [ ] `git status` 中没有 `android/key.properties`
- [ ] 没有 `*.jks` / `*.keystore`
- [ ] 没有 `android/local.properties`
- [ ] 没有 `build/`、`.dart_tool/`、`*.log`
- [ ] 如果要公开，确认是否保留真实姓名
- [ ] 用 `flutter analyze` / `flutter test` 确认 0 issue、26 个测试通过
- [ ] 用 `flutter build apk --release` 重新打包（v1.8.0+9）
- [ ] 在手机上安装一次，确认记账、冷静清单、检查更新和安装器都正常
- [ ] 在 GitHub Release 上传 APK 前，确认 APK 是用自己的 keystore 签的
- [ ] Release 里的 APK 必须是同一个 keystore 签名，否则无法覆盖安装

---

**最终结论：项目没有广告、追踪、理财/借贷或第三方凭据；只为自动更新申请 INTERNET 与安装 APK 权限，账本数据仍只存本机。v1.8.0 仅新增本地界面渲染依赖 `liquid_glass_widgets`，没有新增权限或联网逻辑；新界面全部本地绘制，不加载网络资源；同时保留了无启动随机提示的安静体验。内容适龄，适合学生单人使用。公开前唯一需要家长决定的是：是否保留孩子和制作人的真实姓名。**
