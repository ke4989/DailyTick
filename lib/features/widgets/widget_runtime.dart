import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:habitdone/data/app_widget_service.dart';
import 'package:habitdone/data/database_encryption.dart';
import 'package:habitdone/data/database_cipher.dart';
import 'package:habitdone/domain/check_in.dart';
import 'package:habitdone/features/home/home_controller.dart';

const appWidgetChannel = MethodChannel('top.ke4989.dailytick/widgets');

/// One root isolate/container is used with or without an attached Activity.
class WidgetRuntime {
  WidgetRuntime(this.container, this.mountApp);
  final ProviderContainer container;
  final VoidCallback mountApp;
  bool _shown = false;
  String? _displayDay;
  bool get _foreground =>
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
  Timer? _quiet;
  StreamSubscription<dynamic>? _updates;

  Future<void> start() async {
    appWidgetChannel.setMethodCallHandler(_request);
    _watchDatabase();
    if (await appWidgetChannel.invokeMethod<bool>('ready') == true) _showApp();
  }

  void _showApp() {
    if (!_shown) {
      _shown = true;
      _displayDay = localDayKey(DateTime.now());
      mountApp();
    }
  }

  Future<void> _refreshHome() async {
    await container.read(homeHabitsProvider.future);
    await container.read(homeHabitsProvider.notifier).refresh();
    _displayDay = localDayKey(DateTime.now());
  }

  void _refreshVisibleHome() {
    unawaited(
      _refreshHome().catchError((Object error, StackTrace stack) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stack,
            library: 'desktop home refresh',
          ),
        );
      }),
    );
  }

  void _watchDatabase() {
    _updates?.cancel();
    _updates = container.read(databaseProvider).tableUpdates().listen((_) {
      _quiet?.cancel();
      _quiet = Timer(const Duration(milliseconds: 350), () {
        appWidgetChannel.invokeMethod<void>('dataChanged').catchError((
          Object error,
        ) {
          debugPrint('DailyTick: desktop refresh notification failed');
        });
      });
    });
  }

  Future<Object?> _request(MethodCall call) async {
    try {
      return await _dispatch(call);
    } on DatabaseRecoveryRequired {
      throw PlatformException(code: 'database_locked', message: '打开应用恢复数据');
    } on DatabaseFileMissing {
      throw PlatformException(code: 'database_locked', message: '打开应用恢复数据');
    } on DatabaseUnreadable {
      throw PlatformException(code: 'database_locked', message: '打开应用恢复数据');
    } on DatabaseCipherMissing {
      throw PlatformException(
        code: 'database_locked',
        message: '数据库引擎不可用，请打开应用',
      );
    }
  }

  Future<Object?> _dispatch(MethodCall call) async {
    final service = AppWidgetService(
      container.read(habitRepositoryProvider),
      currentDay: () async {
        final day = await appWidgetChannel.invokeMethod<String>('localDay');
        if (day == null) throw StateError('Local calendar day unavailable');
        return DateTime.parse(day);
      },
    );
    switch (call.method) {
      case 'showApp':
        final alreadyShown = _shown;
        _showApp();
        if (alreadyShown) await _refreshHome();
        return null;
      case 'query':
        final args = Map<String, Object?>.from(call.arguments as Map);
        final day = args['today'] as String;
        if (_shown && _foreground && _displayDay != day) _refreshVisibleHome();
        return service.snapshot(DateTime.parse(day));
      case 'apply':
        final args = Map<String, Object?>.from(call.arguments as Map);
        final result = await service.record(
          uuid: args['uuid'] as String,
          operationId: args['operationId'] as String,
          requestedDay: args['day'] as String,
          today: DateTime.parse(args['today'] as String),
        );
        if (_shown && _foreground) {
          // The committed write is acknowledged independently of a UI read.
          _refreshVisibleHome();
        }
        return result;
      case 'shutdown':
        _quiet?.cancel();
        await _updates?.cancel();
        await container.read(databaseProvider).close();
        container.dispose();
        return null;
      default:
        throw MissingPluginException(call.method);
    }
  }
}
