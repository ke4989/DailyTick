import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class WebDavRequest {
  const WebDavRequest({
    required this.method,
    required this.uri,
    required this.headers,
    this.body,
  });

  final String method;
  final Uri uri;
  final Map<String, String> headers;
  final List<int>? body;
}

class WebDavResponse {
  const WebDavResponse({required this.status, required this.body});

  final int status;
  final List<int> body;
}

class WebDavEntry {
  const WebDavEntry({required this.name, this.modified, this.size, this.collection = false});

  final String name;
  final DateTime? modified;
  final int? size;
  final bool collection;
}

typedef WebDavSend = Future<WebDavResponse> Function(WebDavRequest request);

class WebDavException implements Exception {
  const WebDavException(this.message, {this.stage = '', this.status, this.kind = ''});

  final String message;
  final String stage;
  final int? status;
  final String kind;

  @override
  String toString() => message;
}

class WebDavClient {
  WebDavClient({
    required this.baseUrl,
    required this.username,
    required this.password,
    required this.send,
  }) : _directoryUri = null;

  WebDavClient._directory({
    required this.baseUrl,
    required this.username,
    required this.password,
    required this.send,
    required Uri this._directoryUri,
  });

  final Uri? _directoryUri;

  final String baseUrl;
  final String username;
  final String password;
  final WebDavSend send;

  /// Resolves the configured base plus DailyTick once; child clients retain it.
  Uri get folder {
    if (_directoryUri != null) return _directoryUri;
    final text = baseUrl.trim();
    if (text.isEmpty) {
      throw const WebDavException('请填写服务器地址', stage: 'url', kind: 'url');
    }
    final Uri uri;
    try {
      uri = Uri.parse(text);
    } on FormatException {
      throw const WebDavException('服务器地址无效', stage: 'url', kind: 'url');
    }
    if (uri.host.isEmpty || (uri.scheme != 'https' && uri.scheme != 'http')) {
      throw const WebDavException('服务器地址需要以 http 或 https 开头', stage: 'url', kind: 'url');
    }
    if (uri.hasQuery || uri.hasFragment || uri.userInfo.isNotEmpty) {
      throw const WebDavException(
        '服务器地址应为目录，不包含查询参数或账号信息',
        stage: 'url',
        kind: 'url',
      );
    }
    final segments = uri
        .normalizePath()
        .pathSegments
        .where((part) => part.isNotEmpty)
        .toList();
    if (segments.any(
      (part) =>
          part == '..' ||
          part == '.' ||
          part.contains('/') ||
          part.contains('\\') ||
          part.contains('%'),
    )) {
      throw const WebDavException('备份目录无效', stage: 'url', kind: 'path');
    }
    if (segments.isEmpty || segments.last != 'DailyTick') {
      segments.add('DailyTick');
    }
    return uri.replace(pathSegments: [...segments, '']);
  }

  Map<String, String> _headers({String? depth, String? contentType}) {
    return {
      'authorization': 'Basic ${base64Encode(utf8.encode('$username:$password'))}',
      'depth': ?depth,
      'content-type': ?contentType,
    };
  }

  Future<WebDavResponse> _propfind(String depth) {
    return send(
      WebDavRequest(
        method: 'PROPFIND',
        uri: folder,
        headers: _headers(depth: depth, contentType: 'application/xml'),
        body: utf8.encode(_propfindBody),
      ),
    );
  }

  Future<void> ensureFolder() async {
    final found = await _propfind('0');
    if (found.status == 404) {
      final created = await send(
        WebDavRequest(method: 'MKCOL', uri: folder, headers: _headers()),
      );
      if (created.status == 201 || created.status == 405) {
        return;
      }
      throw _failure('mkcol', created.status);
    }
    _expectCollection(found, 'check');
  }

  Future<void> check() => ensureFolder();

  /// A single path segment under this folder. `..` is rejected before it is resolved.
  WebDavClient directory(String segment) {
    if (!RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(segment)) {
      throw const WebDavException('备份目录无效', stage: 'url', kind: 'path');
    }
    final next = folder.resolve('$segment/');
    if (!next.path.startsWith(folder.path)) {
      throw const WebDavException('备份目录无效', stage: 'url', kind: 'path');
    }
    return WebDavClient._directory(
      baseUrl: baseUrl,
      directoryUri: next,
      username: username,
      password: password,
      send: send,
    );
  }

  Future<List<WebDavEntry>> listEntries({bool createIfMissing = true}) async {
    if (!createIfMissing) {
      final found = await _propfind('0');
      if (found.status == 404) {
        return const [];
      }
      _expectCollection(found, 'list');
    } else {
      await ensureFolder();
    }
    final response = await _propfind('1');
    _expectCollection(response, 'list');
    final entries = webDavEntries(utf8.decode(response.body, allowMalformed: true), folder).toList();
    entries.sort((a, b) {
      final left = a.modified;
      final right = b.modified;
      if (left != null && right != null) {
        final byTime = right.compareTo(left);
        if (byTime != 0) {
          return byTime;
        }
      } else if (left != null) {
        return -1;
      } else if (right != null) {
        return 1;
      }
      return a.name.compareTo(b.name);
    });
    return entries;
  }

  Future<List<WebDavEntry>> listJson({bool createIfMissing = true}) async {
    final entries = await listEntries(createIfMissing: createIfMissing);
    return entries.where((entry) => !entry.collection && entry.name.toLowerCase().endsWith('.json')).toList();
  }

  Future<bool> exists(String fileName) async {
    _checkFileName(fileName);
    final entries = await listJson();
    return entries.any((entry) => entry.name == fileName);
  }

  Future<void> put(String fileName, List<int> bytes) async {
    _checkFileName(fileName);
    await ensureFolder();
    final response = await send(
      WebDavRequest(
        method: 'PUT',
        uri: _fileUri(fileName),
        headers: _headers(contentType: 'application/json'),
        body: bytes,
      ),
    );
    if (response.status < 200 || response.status >= 300) {
      throw _failure('put', response.status);
    }
  }

  Future<List<int>> get(String fileName) async {
    _checkFileName(fileName);
    final response = await send(
      WebDavRequest(method: 'GET', uri: _fileUri(fileName), headers: _headers()),
    );
    if (response.status != 200) {
      throw _failure('get', response.status);
    }
    return response.body;
  }

  Future<void> move(String from, String to) async {
    _checkFileName(from);
    _checkFileName(to);
    final response = await send(
      WebDavRequest(
        method: 'MOVE',
        uri: _fileUri(from),
        headers: {
          ..._headers(),
          'destination': _fileUri(to).toString(),
          'overwrite': 'F',
        },
      ),
    );
    if (response.status == 201 || response.status == 204) {
      return;
    }
    throw _failure('move', response.status);
  }

  Uri _fileUri(String fileName) {
    _checkFileName(fileName);
    final target = folder
        .resolveUri(Uri(pathSegments: [fileName]))
        .normalizePath();
    if (!target.path.startsWith(folder.path)) {
      throw const WebDavException('备份路径超出目录', stage: 'path', kind: 'path');
    }
    return target;
  }

  Future<void> delete(String fileName) async {
    _checkFileName(fileName);
    final response = await send(
      WebDavRequest(method: 'DELETE', uri: _fileUri(fileName), headers: _headers()),
    );
    if ((response.status >= 200 && response.status < 300) || response.status == 404) {
      return;
    }
    throw _failure('delete', response.status);
  }
}

void _expectCollection(WebDavResponse response, String stage) {
  if (response.status == 207 || response.status == 200) {
    final text = utf8.decode(response.body, allowMalformed: true).trim();
    if (text.isNotEmpty && !text.contains('<')) {
      throw WebDavException('服务器响应格式异常', stage: stage, status: response.status, kind: 'format');
    }
    return;
  }
  throw _failure(stage, response.status);
}

WebDavException _failure(String stage, int status) {
  final message = switch (status) {
    401 => '用户名或密码错误',
    403 => '服务器拒绝访问',
    404 => stage == 'get' ? '没有找到这个备份' : 'WebDAV 目录不存在',
    405 => '服务器不支持这个操作',
    409 => '上一级目录不存在',
    412 when stage == 'move' => '已有同名备份，未覆盖',
    _ when stage == 'put' => '上传失败（$status）',
    _ when stage == 'move' => '无法改名备份文件（$status）',
    _ when stage == 'get' => '下载失败（$status）',
    _ when stage == 'delete' => '删除失败（$status）',
    _ => '无法读取目录（$status）',
  };
  return WebDavException(message, stage: stage, status: status, kind: 'http');
}

List<WebDavEntry> webDavEntries(String xml, Uri folder) {
  final blocks = RegExp(
    r'<(?:[\w-]+:)?response\b[^>]*>([\s\S]*?)</(?:[\w-]+:)?response>',
    caseSensitive: false,
  ).allMatches(xml);
  final hrefs = <({String href, int? status, String body})>[];
  if (blocks.isEmpty) {
    for (final match in _hrefPattern.allMatches(xml)) {
      hrefs.add((href: match.group(1)!, status: null, body: ''));
    }
  } else {
    for (final block in blocks) {
      final body = block.group(1)!;
      final href = _hrefPattern.firstMatch(body)?.group(1);
      if (href == null) {
        continue;
      }
      final statusMatch = RegExp(r'HTTP/\d(?:\.\d)?\s+(\d{3})').firstMatch(body);
      hrefs.add((
        href: href,
        status: statusMatch == null ? null : int.parse(statusMatch.group(1)!),
        body: body,
      ));
    }
  }
  final folderPath = folder.path.endsWith('/') ? folder.path : '${folder.path}/';
  final entries = <WebDavEntry>[];
  for (final row in hrefs) {
    if (row.status != null && row.status! >= 400) {
      continue;
    }
    final Uri uri;
    try {
      uri = folder.resolve(row.href).normalizePath();
    } on FormatException {
      continue;
    }
    final path = uri.path;
    if (!const ['http', 'https'].contains(uri.scheme) ||
        uri.userInfo.isNotEmpty || uri.hasQuery || uri.hasFragment ||
        uri.origin != folder.origin ||
        !path.startsWith(folderPath) || path == folderPath) {
      continue;
    }
    final segments = uri.pathSegments.where((part) => part.isNotEmpty).toList();
    final parent = folder.pathSegments
        .where((part) => part.isNotEmpty)
        .toList();
    if (segments.length != parent.length + 1) continue;
    final name = segments.last;
    if (name.contains('/') ||
        name.contains('\\') ||
        name.contains('..') ||
        name.contains('%')) {
      continue;
    }
    DateTime? modified;
    final modifiedText = _tag(row.body, 'getlastmodified');
    if (modifiedText != null) {
      try {
        modified = HttpDate.parse(modifiedText).toLocal();
      } on FormatException {
        modified = null;
      }
    }
    final sizeText = _tag(row.body, 'getcontentlength');
    final size = sizeText == null ? null : int.tryParse(sizeText);
    final lowered = row.body.toLowerCase();
    final collection = path.endsWith('/') || lowered.contains('collection/>') || lowered.contains('collection />');
    entries.add(
      WebDavEntry(
        name: name,
        modified: modified,
        size: size,
        collection: collection,
      ),
    );
  }
  return entries;
}

List<String> webDavNames(String xml, Uri folder) {
  return webDavEntries(xml, folder).map((entry) => entry.name).toList();
}

String? _tag(String body, String name) {
  final match = RegExp('<(?:[\\w-]+:)?$name>([^<]*)</(?:[\\w-]+:)?$name>', caseSensitive: false).firstMatch(body);
  final text = match?.group(1)?.trim();
  if (text == null || text.isEmpty) {
    return null;
  }
  return text;
}

final _hrefPattern = RegExp(r'<(?:[\w-]+:)?href>([^<]+)</(?:[\w-]+:)?href>', caseSensitive: false);

const _propfindBody = '''<?xml version="1.0" encoding="utf-8"?>
<d:propfind xmlns:d="DAV:"><d:prop><d:displayname/><d:getlastmodified/><d:getcontentlength/></d:prop></d:propfind>''';

Future<WebDavResponse> sendWebDav(WebDavRequest request) async {
  var current = request;
  for (var hop = 0; hop < 3; hop++) {
    final outgoing = http.Request(current.method, current.uri)
      ..followRedirects = false
      ..headers.addAll(current.headers);
    if (current.body != null) {
      outgoing.bodyBytes = current.body!;
    }
    final http.StreamedResponse response;
    try {
      response = await outgoing.send();
    } on Object catch (error) {
      throw _transportFailure(error);
    }
    final code = response.statusCode;
    if (code >= 300 && code < 400) {
      final location = response.headers['location'];
      await response.stream.drain<void>();
      if (location == null || location.isEmpty) {
        throw const WebDavException('服务器要求跳转，但没有给出地址', stage: 'redirect', kind: 'redirect');
      }
      final next = current.uri.resolve(location);
      if (!isSameWebDavResource(current.uri, next)) {
        throw const WebDavException('服务器要求跳转到其他地址', stage: 'redirect', kind: 'redirect');
      }
      current = WebDavRequest(
        method: code == 303 ? 'GET' : current.method,
        uri: next,
        headers: current.headers,
        body: code == 303 ? null : current.body,
      );
      continue;
    }
    return WebDavResponse(status: code, body: await response.stream.toBytes());
  }
  throw const WebDavException('服务器跳转次数过多', stage: 'redirect', kind: 'redirect');
}

WebDavException _transportFailure(Object error) {
  final text = error.toString();
  if (text.contains('Cleartext') || text.contains('CLEARTEXT')) {
    return const WebDavException('系统不允许明文连接，请改用 https', stage: 'connect', kind: 'cleartext');
  }
  if (error is HandshakeException ||
      error is TlsException ||
      text.contains('HandshakeException') ||
      text.contains('CERTIFICATE')) {
    return const WebDavException('无法验证服务器证书', stage: 'connect', kind: 'tls');
  }
  if (error is SocketException || text.contains('SocketException') || text.contains('ClientException')) {
    return const WebDavException('无法连接服务器', stage: 'connect', kind: 'network');
  }
  return const WebDavException('无法连接服务器', stage: 'connect', kind: 'network');
}

void _checkFileName(String fileName) {
  if (fileName.isEmpty ||
      fileName.contains('/') ||
      fileName.contains('\\') ||
      fileName.contains('..') ||
      fileName == '.' ||
      RegExp(r'[%?#:\x00-\x1f]').hasMatch(fileName)) {
    throw const WebDavException('文件名无效', stage: 'path', kind: 'path');
  }
}

bool isSameWebDavResource(Uri current, Uri next) =>
    const ['http', 'https'].contains(next.scheme) && next.userInfo.isEmpty &&
    next.origin == current.origin &&
    next.normalizePath().path.replaceFirst(RegExp(r'/$'), '') ==
      current.normalizePath().path.replaceFirst(RegExp(r'/$'), '') &&
    !next.hasQuery && !next.hasFragment;

void logWebDav(WebDavException error) {
  debugPrint('webdav stage=${error.stage} kind=${error.kind} status=${error.status ?? '-'}');
}
