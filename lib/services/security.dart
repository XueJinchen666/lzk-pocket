import 'dart:convert';

import 'package:crypto/crypto.dart';

/// 登录密码只保存加盐哈希，不保存明文。
String hashPassword(String password) =>
    sha256.convert(utf8.encode('xiaojinku-ledger-v1:$password')).toString();

bool verifyPassword(String password, String storedHash) =>
    storedHash.isNotEmpty && hashPassword(password) == storedHash;

/// 简单校验：4-12 位，不能是纯空格。
String? validateNewPassword(String password) {
  if (password.trim().length < 4) return '密码至少 4 位';
  if (password.length > 12) return '密码最多 12 位';
  if (password.trim() != password) return '密码不能包含首尾空格';
  return null;
}
