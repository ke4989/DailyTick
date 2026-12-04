import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:habitdone/data/local_backup.dart';

/// OWASP 2023 lower bound for PBKDF2-HMAC-SHA256. Tests may pass a smaller
/// count; exports use this value.
const backupKdfIterations = 600000;

class BackupNeedsPassword implements Exception {
  const BackupNeedsPassword();
}

Future<String> sealBackup(
  String plainJson,
  String password, {
  int iterations = backupKdfIterations,
  String format = localBackupFormat,
}) {
  return Isolate.run(() => _seal(plainJson, password, iterations, format));
}

Future<String> _seal(String plainJson, String password, int iterations, String format) async {
  final source = Random.secure();
  final salt = Uint8List.fromList(List<int>.generate(16, (_) => source.nextInt(256)));
  final nonce = Uint8List.fromList(List<int>.generate(12, (_) => source.nextInt(256)));
  final saltText = base64Encode(salt);
  final nonceText = base64Encode(nonce);
  final key = await Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: iterations,
    bits: 256,
  ).deriveKeyFromPassword(password: password, nonce: salt);
  final box = await AesGcm.with256bits().encrypt(
    utf8.encode(plainJson),
    secretKey: key,
    nonce: nonce,
    aad: utf8.encode(_aad(format, iterations, saltText, nonceText)),
  );
  return jsonEncode({
    'format': format,
    'version': 2,
    'encrypted': true,
    'kdf': 'PBKDF2-HMAC-SHA256',
    'iterations': iterations,
    'salt': saltText,
    'nonce': nonceText,
    'ciphertext': base64Encode(box.cipherText),
    'mac': base64Encode(box.mac.bytes),
  });
}

Future<LocalBackup> openBackup(String source, {String? password}) async {
  final Object? parsed;
  try {
    parsed = jsonDecode(source);
  } on FormatException {
    throw const BackupFormatException('备份不是有效的 JSON');
  }
  if (parsed is! Map || parsed['encrypted'] != true) {
    return LocalBackup.decode(source);
  }
  if (password == null) {
    throw const BackupNeedsPassword();
  }
  final opened = await Isolate.run(() => _open(source, password));
  if (opened.error != null) {
    throw BackupFormatException(opened.error!);
  }
  final clear = opened.clear!;
  final Object? inner;
  try {
    inner = jsonDecode(clear);
  } on FormatException {
    throw const BackupFormatException('备份不是有效的 JSON');
  }
  if (inner is! Map || inner['format'] != opened.format) {
    throw const BackupFormatException('备份外层与内容的格式不一致');
  }
  return LocalBackup.decode(clear);
}

Future<({String? clear, String? error, String? format})> _open(String source, String password) async {
  final parsed = jsonDecode(source);
  if (parsed is! Map) {
    return (clear: null, error: '备份格式不正确', format: null);
  }
  final json = parsed.cast<String, Object?>();
  final rawFormat = json['format'];
  if (!isAcceptedBackupFormat(rawFormat) || json['version'] != 2) {
    return (clear: null, error: '这不是本应用的加密备份', format: null);
  }
  final format = rawFormat as String;
  if (json['kdf'] != 'PBKDF2-HMAC-SHA256') {
    return (clear: null, error: '不支持的加密方式', format: null);
  }
  final iterations = json['iterations'];
  final saltText = json['salt'];
  final nonceText = json['nonce'];
  final cipherText = json['ciphertext'];
  final macText = json['mac'];
  if (iterations is! int ||
      iterations < 10000 ||
      iterations > 2000000 ||
      saltText is! String ||
      nonceText is! String ||
      cipherText is! String ||
      macText is! String) {
    return (clear: null, error: '加密参数无效', format: null);
  }
  try {
    final key = await Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: iterations,
      bits: 256,
    ).deriveKeyFromPassword(password: password, nonce: base64Decode(saltText));
    final clear = await AesGcm.with256bits().decrypt(
      SecretBox(base64Decode(cipherText), nonce: base64Decode(nonceText), mac: Mac(base64Decode(macText))),
      secretKey: key,
      aad: utf8.encode(_aad(format, iterations, saltText, nonceText)),
    );
    return (clear: utf8.decode(clear), error: null, format: format);
  } on SecretBoxAuthenticationError {
    return (clear: null, error: '密码不正确或文件已损坏', format: null);
  } on FormatException {
    return (clear: null, error: '密码不正确或文件已损坏', format: null);
  }
}

String _aad(String format, int iterations, String salt, String nonce) {
  return '$format|2|PBKDF2-HMAC-SHA256|$iterations|$salt|$nonce';
}
