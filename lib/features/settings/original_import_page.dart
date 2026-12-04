import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:habitdone/data/backup_merge.dart';
import 'package:habitdone/data/local_backup.dart';
import 'package:habitdone/data/original_backup.dart';
import 'package:habitdone/data/original_backup_mapping.dart';
import 'package:habitdone/data/original_backup_timezone.dart';
import 'package:habitdone/features/home/home_controller.dart';
import 'package:habitdone/features/settings/import_preview_page.dart';
import 'package:habitdone/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

class OriginalImportSelection {
  const OriginalImportSelection(this.analysis, this.selection);
  final ImportAnalysis analysis;
  final ImportSelection selection;
}

typedef _Analysis = ({OriginalImport original, ImportAnalysis analysis});

class OriginalImportPage extends ConsumerStatefulWidget {
  const OriginalImportPage({
    super.key,
    required this.bytes,
    required this.deviceTimeZone,
  });
  final Uint8List bytes;
  final OriginalImportTimeZone deviceTimeZone;

  @override
  ConsumerState<OriginalImportPage> createState() => _OriginalImportPageState();
}

class _OriginalImportPageState extends ConsumerState<OriginalImportPage> {
  late OriginalImportTimeZone _zone;
  late Future<_Analysis> _analysis;
  final _zoneNames = OriginalImportTimeZone.namedIdentifiers;

  @override
  void initState() {
    super.initState();
    _zone = widget.deviceTimeZone;
    _analysis = _analyze(_zone);
  }

  Future<_Analysis> _analyze(OriginalImportTimeZone zone) async {
    final repository = ref.read(habitRepositoryProvider);
    final original = await decodeOriginalBackup(widget.bytes, timeZone: zone);
    final analysis = await repository.analyzeBackup(original.backup);
    return (original: original, analysis: analysis);
  }

  Widget _timeZoneControl() => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: DropdownButtonFormField<String>(
      key: ValueKey(_zone.label),
      initialValue: _zone.isDeviceDefault ? '@device' : _zone.identifier,
      isExpanded: true,
      decoration: const InputDecoration(labelText: '原应用时区'),
      items: [
        DropdownMenuItem(
          value: '@device',
          child: Text(widget.deviceTimeZone.label),
        ),
        for (final name in _zoneNames)
          DropdownMenuItem(value: name, child: Text(name)),
      ],
      onChanged: (value) {
        if (value == null) return;
        setState(() {
          _zone = value == '@device'
              ? widget.deviceTimeZone
              : OriginalImportTimeZone.iana(value);
          // Re-decode the original timestamps, rebuild the preview, and discard
          // prior choices. No plan from the old timezone can be confirmed.
          _analysis = _analyze(_zone);
        });
      },
    ),
  );

  @override
  Widget build(BuildContext context) => FutureBuilder<_Analysis>(
    future: _analysis,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.done &&
          snapshot.hasData) {
        final result = snapshot.data!;
        final original = result.original;
        return ImportPreviewPage(
          key: ObjectKey(result),
          analysis: result.analysis,
          beforeAnalysis: _timeZoneControl(),
          warnings: [
            '${original.kind}：${original.backup.habitCount} 个习惯，${original.backup.checkCount} 条记录，累计 ${original.cumulativeCount} 次（含 ${original.zeroRows} 条零计数）。',
            '本次时区：${_zone.label}。起止日期按各时间点的历史规则换算，打卡日历日期保持原值。',
            ...original.warnings,
          ],
          onConfirm: (selection) => Navigator.pop(
            context,
            OriginalImportSelection(result.analysis, selection),
          ),
        );
      }
      final error = snapshot.error;
      return Scaffold(
        backgroundColor: AppColors.of(context).page,
        appBar: AppBar(
          backgroundColor: AppColors.of(context).page,
          elevation: 0,
          title: const Text('导入预览'),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _timeZoneControl(),
            if (snapshot.connectionState != ConnectionState.done)
              const Center(child: CircularProgressIndicator())
            else
              Text(
                error is BackupFormatException ? error.message : '无法分析原应用备份',
              ),
          ],
        ),
      );
    },
  );
}
