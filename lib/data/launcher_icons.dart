import 'package:flutter/services.dart';

enum AppLauncherIcon {
  calendar('日历图标'),
  tick('圆环勾选图标');

  const AppLauncherIcon(this.accessibleName);
  final String accessibleName;
  String get previewAsset => 'assets/icons/launcher_$name.png';
}

abstract interface class LauncherIconStore {
  Future<AppLauncherIcon> read();
  Future<AppLauncherIcon> select(AppLauncherIcon icon);
}

class PlatformLauncherIcons implements LauncherIconStore {
  const PlatformLauncherIcons();
  static const _channel = MethodChannel('top.ke4989.dailytick/launcher-icon');

  AppLauncherIcon _parse(String? id) => AppLauncherIcon.values.firstWhere(
    (icon) => icon.name == id,
    orElse: () => throw StateError('Unknown launcher icon state'),
  );

  @override
  Future<AppLauncherIcon> read() async =>
      _parse(await _channel.invokeMethod<String>('read'));

  @override
  Future<AppLauncherIcon> select(AppLauncherIcon icon) async =>
      _parse(await _channel.invokeMethod<String>('select', icon.name));
}
