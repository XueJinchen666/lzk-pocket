/// Web 预览等没有生物识别能力的平台。
class BiometricService {
  static Future<bool> available() async => false;

  static Future<bool> authenticate({
    String reason = '验证身份以解锁小金库',
  }) async => false;
}
