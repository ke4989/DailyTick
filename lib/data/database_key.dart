import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

const databaseKdfIterations = 600000;
const recoveryPasswordMinLength = 6;

String? recoveryPasswordRejection(
  String password, {
  required bool creating,
  String? confirmation,
}) {
  if (creating && password.length < recoveryPasswordMinLength) {
    return '密码至少 6 个字符';
  }
  if (!creating && password.isEmpty) return '请输入恢复密码';
  if (creating && confirmation != null && password != confirmation) {
    return '两次密码不一致';
  }
  return null;
}

bool recoveryPasswordIsShort(String password) =>
    password.length >= recoveryPasswordMinLength && password.length < 8;

class DatabasePasswordRejected implements Exception {
  const DatabasePasswordRejected();
}

Uint8List randomDatabaseKey() {
  final random = Random.secure();
  return Uint8List.fromList(List<int>.generate(32, (_) => random.nextInt(256)));
}

String databaseKeyHex(Uint8List key) =>
    key.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();

Future<Map<String, Object>> wrapDatabaseKey(
  Uint8List key,
  String password, {
  int iterations = databaseKdfIterations,
  Uint8List? salt,
  Uint8List? nonce,
}) async {
  final random = Random.secure();
  final usedSalt =
      salt ??
      Uint8List.fromList(List<int>.generate(16, (_) => random.nextInt(256)));
  final usedNonce =
      nonce ??
      Uint8List.fromList(List<int>.generate(12, (_) => random.nextInt(256)));
  final secret = await _passwordKey(password, usedSalt, iterations);
  final box = await AesGcm.with256bits().encrypt(
    key,
    secretKey: secret,
    nonce: usedNonce,
    aad: utf8.encode(_aad(iterations, usedSalt, usedNonce)),
  );
  return {
    'version': 1,
    'kdf': 'PBKDF2-HMAC-SHA256',
    'iterations': iterations,
    'salt': base64Encode(usedSalt),
    'nonce': base64Encode(usedNonce),
    'ciphertext': base64Encode(box.cipherText),
    'mac': base64Encode(box.mac.bytes),
  };
}

Future<Uint8List> unwrapDatabaseKey(
  Map<String, Object?> wrapped,
  String password,
) async {
  if (wrapped['version'] != 1 || wrapped['kdf'] != 'PBKDF2-HMAC-SHA256') {
    throw const FormatException('无法识别恢复记录');
  }
  final iterations = wrapped['iterations'];
  if (iterations is! int || iterations < 1 || iterations > 2000000) {
    throw const FormatException('无法识别恢复记录');
  }
  Uint8List field(String name, int length) {
    final value = wrapped[name];
    if (value is! String || value.length > 256) {
      throw const FormatException('恢复记录已损坏');
    }
    final bytes = base64Decode(value);
    if (bytes.length != length) throw const FormatException('恢复记录已损坏');
    return bytes;
  }

  final salt = field('salt', 16);
  final nonce = field('nonce', 12);
  final ciphertext = field('ciphertext', 32);
  final mac = field('mac', 16);
  final secret = await _passwordKey(password, salt, iterations);
  try {
    final clear = await AesGcm.with256bits().decrypt(
      SecretBox(ciphertext, nonce: nonce, mac: Mac(mac)),
      secretKey: secret,
      aad: utf8.encode(_aad(iterations, salt, nonce)),
    );
    if (clear.length != 32) throw const DatabasePasswordRejected();
    return Uint8List.fromList(clear);
  } on SecretBoxAuthenticationError {
    throw const DatabasePasswordRejected();
  }
}

Future<SecretKey> _passwordKey(
  String password,
  List<int> salt,
  int iterations,
) async {
  final bytes = await Isolate.run(
    () => _derivePasswordKey(password, Uint8List.fromList(salt), iterations),
  );
  return SecretKey(bytes);
}

Future<Uint8List> _derivePasswordKey(
  String password,
  Uint8List salt,
  int iterations,
) async {
  final secret = await Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: iterations,
    bits: 256,
  ).deriveKeyFromPassword(password: password, nonce: salt);
  return Uint8List.fromList(await secret.extractBytes());
}

String _aad(int iterations, List<int> salt, List<int> nonce) =>
    'dailytick-database-key-v1:$iterations:${base64Encode(salt)}:${base64Encode(nonce)}';
