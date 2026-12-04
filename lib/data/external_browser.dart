import 'package:flutter/services.dart';

const sourceCodeUrl = 'https://github.com/ke4989/DailyTick';
const _browserChannel = MethodChannel('top.ke4989.dailytick/external-browser');

Future<bool> openSourceCode() async {
  try {
    return await _browserChannel.invokeMethod<bool>('open', sourceCodeUrl) ??
        false;
  } on PlatformException {
    return false;
  } on MissingPluginException {
    return false;
  }
}
