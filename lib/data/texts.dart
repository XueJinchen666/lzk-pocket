import 'dart:math';

import '../core/format.dart';

/// 每次打开 App 随机出现一句，短、好懂，不讲大道理。
const List<String> launchTips = [
  '想要的东西 先放购物车一天 第二天还想要再买',
  '需要让你过得好一点 想要只爽三分钟',
  '存钱不是不花 是留给更重要的那件事',
  '每一笔小钱 都是以后的选择',
  '买之前问自己 没有它 我会不会照样过得挺好',
  '贵的不一定好 适合自己才不亏',
  '零食能吃 但别让嘴替钱包做决定',
  '记账不是查岗 是给钱包装个导航',
  '省下来的钱 也在替你干活',
  '别人有什么不重要 你的目标才重要',
  '买一个真正想要的 比买十个差不多的更爽',
  '钱花出去之前 想想它要换回什么',
  '预算不是限制 是提前跟自己商量好',
  '目标越具体 越不容易半路放弃',
  '看到限时 先深呼吸 限时的是折扣 不是你的需要',
  '今天忍住 是明天说我可以的底气',
  '小账记清楚 大钱才不乱',
  '你不是不能买 你是在决定什么时候买',
  '把想要写下来 过几天再看 很多就不想了',
  '和朋友出去玩 花得开心不算浪费 花得后悔才要记',
  '存钱罐不会说话 但它记得你每次忍住',
  '钱是工具 不是分数 会用它比攒得多更重要',
];

/// 大额支出时跳出来的提醒。有调侃、有“抨击性”，但不骂人、不羞辱。
/// {amount} 会在运行时替换成具体金额。
const List<String> largeExpenseLines = [
  '李政坤 {amount}？你喝多了？先放下手机 深呼吸三次',
  '等等 李政坤 {amount} 这一下 够你零食自由好几天了 真需要吗？',
  '李政坤 你确定不是手滑？{amount} 可不是小数目 别让钱包替你后悔',
  '这波消费 {amount} 李政坤 你是打算请全场喝奶茶吗？',
  '李政坤 {amount} 花出去之前 先跟未来的自己打个招呼',
  '经济局警告 李政坤 {amount} 这一枪有点贵 要不要先省一省？',
  '你喝多了？李政坤 {amount} 够买好几箱零食了 冷静一下',
  '李政坤 {amount} 买的是需要 还是三分钟热度？想清楚再点',
  '兄弟 {amount} 这波操作有点上头 李政坤 先放购物车一天',
  '李政坤 钱包在喊疼 {amount} 已经超过你今天的随便花额度了',
  '不是不让花 李政坤 {amount} 这么大的数 至少给自己一个理由',
  '李政坤 {amount}？你这不是消费 你这是给存钱目标拆家',
  '暂停一下 李政坤 {amount} 花完 你的小金库要瘦一圈了',
  '李政坤 你喝多了？这金额 {amount} 建议睡一觉再决定',
];

String randomLaunchTip([Random? random]) {
  final rng = random ?? Random();
  return launchTips[rng.nextInt(launchTips.length)];
}

/// 随机挑一句大额提醒，并把金额填进去。
String largeExpenseLine(double amount, [Random? random]) {
  final rng = random ?? Random();
  final template = largeExpenseLines[rng.nextInt(largeExpenseLines.length)];
  return template.replaceAll('{amount}', yuan(amount));
}

const List<String> welcomePoints = [
  '每一笔都记一下 月底就知道钱去哪了',
  '想买贵一点的东西 先立个存钱目标',
  '每周零食预算 花超了会轻轻提醒你',
  '连续记账 完成目标 会解锁勋章',
];

/// 存钱成功时的短梗，配合“棒棒棒棒”音效和表情包。
const List<String> depositMemeLines = [
  '这波存钱 稳',
  '棒棒棒棒 钱包鼓一点',
  '存钱人 存钱魂',
  '这一手 存得漂亮',
  '经济局不打枪 先存钱',
  '满仓倒计时 继续',
  '李政坤 这波你赢了',
  '又给自己攒了一点底气',
];

String randomDepositMemeLine([Random? random]) {
  final rng = random ?? Random();
  return depositMemeLines[rng.nextInt(depositMemeLines.length)];
}

/// 冷静清单页的短句。
const List<String> coolingPrompts = [
  '想要和需要 中间隔三天',
  '先放这儿 三天后再看还香不香',
  '不急着买 是在给未来的自己留选择',
  '这波先不进经济局 观望一回合',
];

String randomCoolingPrompt([Random? random]) {
  final rng = random ?? Random();
  return coolingPrompts[rng.nextInt(coolingPrompts.length)];
}
