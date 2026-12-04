import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';
import 'package:habitdone/features/widgets/widget_runtime.dart';
import 'package:habitdone/domain/app_ui.dart';
import 'package:habitdone/features/settings/encryption_controller.dart';
import 'package:habitdone/data/database_runtime.dart';
import 'package:habitdone/features/home/home_controller.dart';
import 'package:habitdone/features/settings/encryption_page.dart';
import 'package:habitdone/features/home/home_page.dart';
import 'package:habitdone/features/home/storage_navigation.dart';
import 'package:habitdone/features/home/storage_privacy_host.dart';
import 'package:habitdone/features/settings/auto_backup_controller.dart';
import 'package:habitdone/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    final container = ProviderContainer();
    await WidgetRuntime(container, () {
      runApp(
        UncontrolledProviderScope(
          container: container,
          child: const DailyTickApp(),
        ),
      );
    }).start();
  } else {
    runApp(const ProviderScope(child: DailyTickApp()));
  }
}

class DailyTickApp extends ConsumerWidget {
  const DailyTickApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gate = ref.watch(encryptionGateProvider);
    final mode = ref.watch(databaseModeProvider).value;
    final ready =
        gate.hasValue &&
        mode != DatabaseMode.recovery &&
        mode != DatabaseMode.failed;
    final ui = ready
        ? (ref.watch(appUiProvider).value ?? AppUi.fallback)
        : AppUi.fallback;
    final accent = habitColor(ui.accent);
    ThemeData paint(Brightness brightness) {
      final theme = buildAppTheme(brightness);
      return theme.copyWith(
        colorScheme: theme.colorScheme.copyWith(primary: accent),
      );
    }

    return MaterialApp(
      navigatorObservers: [ref.watch(storageNavigationProvider)],
      builder: (context, child) => StoragePrivacyHost(child: child!),
      onGenerateTitle: (context) =>
          appDisplayName(Localizations.localeOf(context)),
      debugShowCheckedModeBanner: false,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('zh'), Locale('en')],
      theme: paint(Brightness.light),
      darkTheme: paint(Brightness.dark),
      themeMode: switch (ui.appearance) {
        'dark' => ThemeMode.dark,
        'system' => ThemeMode.system,
        _ => ThemeMode.light,
      },
      home: gate.isLoading
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : !ready
          ? const DatabaseRecoveryPage()
          : const AutoBackupHost(child: HomePage()),
    );
  }
}
