import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart' as archive;
import 'package:cryptography/cryptography.dart';
import 'package:habitdone/data/local_backup.dart';

const originalArchiveLimit = 64 * 1024 * 1024;
const originalEntryLimit = 128 * 1024 * 1024;

/// Reads the confirmed AE-1/AE-2 AES-256 + Deflate container. No disk extraction.
/// The verifier and MAC are checked before decryption or decompression.
Future<Map<String, Uint8List>> openOriginalArchive(
  Uint8List bytes,
  String password,
) async {
  if (bytes.length < 30 || bytes.length > originalArchiveLimit) {
    throw const BackupFormatException('原应用备份大小无效或超过 64 MB');
  }
  try {
    final directory = archive.ZipDirectory();
    final headers = directory
        .headers(archive.InputMemoryStream(bytes), verify: true, files: false)
        .toList();
    final names = headers.map((h) => h.filename).toSet();
    if (directory.numberOfThisDisk != 0 ||
        directory.diskWithTheStartOfTheCentralDirectory != 0 ||
        headers.length != names.length ||
        !(names.length == 1 && names.contains('db.sqlite') ||
            names.length == 2 &&
                names.contains('habits.json') &&
                names.contains('habitCheck.json'))) {
      throw const BackupFormatException('不支持这份原应用备份的内部结构（含 WAL 的快照需先完成一致性检查）');
    }
    final data = ByteData.sublistView(bytes);
    final result = <String, Uint8List>{};
    final ranges = <(int, int)>[];
    for (final h in headers) {
      final aes = _aesExtra(h.extraField);
      final at = h.localHeaderOffset;
      if (h.compressionMethod != 99 ||
          h.generalPurposeBitFlag & 1 == 0 ||
          h.uncompressedSize > originalEntryLimit ||
          h.compressedSize < 28 ||
          (h.externalFileAttributes >> 16) & 0xf000 == 0xa000 ||
          at < 0 ||
          at + 30 > directory.centralDirectoryOffset ||
          data.getUint32(at, Endian.little) != 0x04034b50) {
        throw const BackupFormatException('原应用备份条目无效');
      }
      final n = data.getUint16(at + 26, Endian.little);
      final e = data.getUint16(at + 28, Endian.little);
      final start = at + 30 + n + e;
      final end = start + h.compressedSize;
      if (end > directory.centralDirectoryOffset ||
          end > bytes.length ||
          ranges.any((r) => at < r.$2 && end > r.$1) ||
          data.getUint16(at + 8, Endian.little) != h.compressionMethod ||
          data.getUint16(at + 6, Endian.little) != h.generalPurposeBitFlag ||
          utf8.decode(bytes.sublist(at + 30, at + 30 + n)) != h.filename ||
          _aesExtra(Uint8List.sublistView(bytes, at + 30 + n, start)) != aes) {
        throw const BackupFormatException('原应用备份目录与数据不一致');
      }
      ranges.add((at, end));
      final salt = Uint8List.sublistView(bytes, start, start + 16);
      // archive 3.x encoded passwords as the low byte of UTF-16 code units.
      final key =
          await Pbkdf2(
            macAlgorithm: Hmac.sha1(),
            iterations: 1000,
            bits: 528,
          ).deriveKey(
            secretKey: SecretKey(Uint8List.fromList(password.codeUnits)),
            nonce: salt,
          );
      final derived = await key.extractBytes();
      if (!_equal(derived.sublist(64), bytes.sublist(start + 16, start + 18))) {
        throw const BackupFormatException('迁移参数不匹配或备份已损坏');
      }
      final ciphertext = Uint8List.sublistView(bytes, start + 18, end - 10);
      final mac = await Hmac.sha1().calculateMac(
        ciphertext,
        secretKey: SecretKey(derived.sublist(32, 64)),
      );
      if (!_equal(mac.bytes.sublist(0, 10), bytes.sublist(end - 10, end))) {
        throw const BackupFormatException('原应用备份认证失败，文件可能已损坏');
      }
      final compressed = Uint8List.fromList(ciphertext);
      archive.AesCtr(
        Uint8List.fromList(derived.sublist(0, 32)),
        Uint8List(16)..[0] = 1,
        littleEndianCounter: true,
      ).process(compressed);
      final sink = _BoundedBytes(h.uncompressedSize);
      final decoder = ZLibDecoder(raw: true)
          .startChunkedConversion(ByteConversionSink.from(sink));
      decoder.add(compressed);
      decoder.close();
      final plain = sink.builder.takeBytes();
      if (plain.length != h.uncompressedSize ||
          aes == 1 && archive.getCrc32(plain) != h.crc32) {
        throw const BackupFormatException('原应用备份长度或校验和不匹配');
      }
      result[h.filename] = plain;
    }
    return result;
  } on RangeError {
    throw const BackupFormatException('原应用备份被截断');
  } on FormatException {
    throw const BackupFormatException('原应用备份压缩结构无效');
  }
}

int _aesExtra(Uint8List? extra) {
  if (extra != null) {
    final data = ByteData.sublistView(extra);
    var at = 0;
    while (at + 4 <= extra.length) {
      final tag = data.getUint16(at, Endian.little);
      final size = data.getUint16(at + 2, Endian.little);
      if (at + 4 + size > extra.length) break;
      if (tag == 0x9901 &&
          size == 7 &&
          extra[at + 6] == 65 &&
          extra[at + 7] == 69 &&
          extra[at + 8] == 3 &&
          data.getUint16(at + 9, Endian.little) == 8) {
        final version = data.getUint16(at + 4, Endian.little);
        if (version == 1 || version == 2) return version;
      }
      at += 4 + size;
    }
  }
  throw const BackupFormatException('仅支持已确认的原应用 AES-256 / Deflate 备份');
}

bool _equal(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  var difference = 0;
  for (var i = 0; i < a.length; i++) {
    difference |= a[i] ^ b[i];
  }
  return difference == 0;
}

class _BoundedBytes implements Sink<List<int>> {
  _BoundedBytes(this.limit);
  final int limit;
  final builder = BytesBuilder(copy: false);
  @override
  void add(List<int> data) {
    if (builder.length + data.length > limit) {
      throw const BackupFormatException('原应用备份解压后超出声明长度');
    }
    builder.add(data);
  }

  @override
  void close() {}
}
