import 'dart:io';

import 'package:habitdone/data/database_cipher.dart';
import 'package:habitdone/data/database_encryption.dart';
import 'package:habitdone/data/database_key.dart';
import 'package:habitdone/data/database_recovery_bundle.dart';

class PasswordEchoUnavailable implements Exception {
  const PasswordEchoUnavailable();
}

/// Offline recovery. Writes a new DailyTick JSON backup and never replaces the bundle.
Future<void> main(List<String> args) async {
  exitCode = await runRecoveryTool(args);
}

Future<int> runRecoveryTool(
  List<String> args, {
  Future<String?> Function()? readPassword,
}) async {
  if (args.length != 2) {
    stderr.writeln(
      '用法: dart run tool/recover_database.dart <恢复包.zip> <新的备份.json>',
    );
    stderr.writeln('恢复密码在启动后从终端输入，不能作为命令行参数。');
    return 64;
  }
  final output = File(args[1]);
  if (await output.exists()) {
    stderr.writeln('输出文件已存在，未覆盖恢复包或已有文件');
    return 73;
  }
  final String? password;
  try {
    password = await (readPassword ?? promptHiddenRecoveryPassword)();
  } on PasswordEchoUnavailable {
    stderr.writeln('当前终端不能关闭密码回显，已停止且未读取密码');
    return 65;
  }
  if (password == null) {
    stderr.writeln('已取消，未写出文件');
    return 1;
  }
  if (password.isEmpty) {
    stderr.writeln('未输入恢复密码，未写出文件');
    return 1;
  }
  try {
    final json = await recoverDatabaseBundle(
      await File(args[0]).readAsBytes(),
      password,
    );
    await output.writeAsString(json, flush: true);
    return 0;
  } on DatabasePasswordRejected {
    stderr.writeln('恢复密码不正确，原文件未修改');
    return 1;
  } on DatabaseUnreadable {
    stderr.writeln('数据库无法验证。恢复密码不能修复损坏的文件，原恢复包未修改');
    return 2;
  } on FormatException catch (error) {
    stderr.writeln(error.message.isEmpty ? '恢复包无法读取，未写出文件' : error.message);
    return 2;
  } on DatabaseFileMissing {
    stderr.writeln('恢复包缺少数据库文件');
    return 2;
  }
}

Future<String?> promptHiddenRecoveryPassword() async {
  if (!stdin.hasTerminal) throw const PasswordEchoUnavailable();
  final echo = stdin.echoMode;
  final echoNewline = stdin.echoNewlineMode;
  stderr.write('恢复密码: ');
  try {
    stdin.echoMode = false;
    stdin.echoNewlineMode = false;
    return stdin.readLineSync();
  } on StdinException {
    throw const PasswordEchoUnavailable();
  } finally {
    try {
      stdin.echoNewlineMode = echoNewline;
    } on StdinException {
      stderr.writeln('未能恢复终端回显。');
    }
    try {
      stdin.echoMode = echo;
    } on StdinException {
      stderr.writeln('未能恢复终端回显。');
    }
    stderr.writeln();
  }
}
