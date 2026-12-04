import 'package:habitdone/features/widgets/widget_runtime.dart';
import 'package:habitdone/features/common/app_notice.dart';
import 'package:habitdone/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Launcher reconfiguration is preferred; this opens the same native configuration Activity.
class WidgetManagementPage extends StatefulWidget {
  const WidgetManagementPage({super.key});
  @override
  State<WidgetManagementPage> createState() => _WidgetManagementPageState();
}

class _WidgetManagementPageState extends State<WidgetManagementPage> with WidgetsBindingObserver {
  List<Map<String, Object?>> _widgets = const [];
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final rows = await appWidgetChannel.invokeMethod<List<Object?>>('installed');
      if (!mounted) return;
      setState(() {
        _widgets = [for (final row in rows ?? const []) Map<String, Object?>.from(row as Map)];
        _error = null;
        _loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = '无法读取桌面小部件';
          _loading = false;
        });
      }
    }
  }

  Future<void> _configure(Object? id) async {
    try {
      await appWidgetChannel.invokeMethod<void>('configure', id);
    } catch (_) {
      if (mounted) showAppNotice(context, '无法打开小部件设置', kind: AppNoticeKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Scaffold(
      backgroundColor: colors.page,
      appBar: AppBar(backgroundColor: colors.page, elevation: 0, title: const Text('桌面小部件')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: TextButton(onPressed: _load, child: Text('$_error · 重试')),
            )
          : _widgets.isEmpty
          ? Center(
              child: Text('桌面上还没有小部件', style: TextStyle(color: colors.muted)),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final row in _widgets)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Material(
                      color: colors.card,
                      borderRadius: BorderRadius.circular(16),
                      child: ListTile(
                        title: Text('${row['emoji'] ?? ''} ${row['name'] ?? '未绑定'}'),
                        subtitle: Text('${row['kind']} · 编号 ${row['id']}'),
                        trailing: const Icon(Icons.tune),
                        onTap: () => _configure(row['id']),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
