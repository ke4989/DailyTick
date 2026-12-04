import 'package:flutter/services.dart';
import 'package:habitdone/data/original_backup_timezone.dart';

const _channel = MethodChannel('top.ke4989.dailytick/timezone');

Future<OriginalImportTimeZone> readDeviceImportTimeZone() async {
  final identifier = await _channel.invokeMethod<String>('identifier');
  if (identifier == null || identifier.isEmpty) {
    throw StateError('Device timezone identifier missing');
  }
  return OriginalImportTimeZone.device(identifier);
}
