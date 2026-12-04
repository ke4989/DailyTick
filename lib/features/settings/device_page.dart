import 'package:habitdone/data/external_browser.dart';
import 'package:habitdone/features/common/app_notice.dart';
import 'package:habitdone/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

class DevicePage extends StatelessWidget {
  const DevicePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.of(context).page,
      appBar: AppBar(backgroundColor: AppColors.of(context).page, elevation: 0, title: const Text('关于')),
      body: FutureBuilder<PackageInfo>(
        future: PackageInfo.fromPlatform(),
        builder: (context, snapshot) {
          final info = snapshot.data;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: aboutEntries(
              appName: appDisplayName(Localizations.localeOf(context)),
              version: info?.version ?? '',
              onLinkFailure: (message) {
                if (context.mounted) {
                  showAppNotice(context, message, kind: AppNoticeKind.warning);
                }
              },
              onLicenses: () => showLicensePage(
                context: context,
                applicationName: appDisplayName(Localizations.localeOf(context)),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// The visible About entries, independent of theme and async package loading.
List<ListTile> aboutEntries({
  required String appName,
  required String version,
  required ValueChanged<String> onLinkFailure,
  required VoidCallback onLicenses,
}) => [
  ListTile(
    title: Text(appName),
    subtitle: const Text('方便快速的打卡与记录'),
  ),
  ListTile(
    title: const Text('版本'),
    subtitle: Text(version),
  ),
  ListTile(
    title: const Text('开源代码'),
    trailing: const Icon(Icons.open_in_new, size: 20),
    onTap: () async {
      if (!await openSourceCode()) {
        onLinkFailure('无法打开浏览器，请检查是否已安装并启用浏览器');
      }
    },
  ),
  ListTile(title: const Text('开源许可'), onTap: onLicenses),
];
