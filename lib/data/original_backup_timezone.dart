import 'package:habitdone/data/local_backup.dart';
import 'package:timezone/data/latest_all.dart' as data;
import 'package:timezone/timezone.dart' as tz;

/// Capture the device's zone identifier when opening import. Both the default
/// and named overrides use full IANA history, never today's fixed UTC offset.
class OriginalImportTimeZone {
  factory OriginalImportTimeZone.device(String identifier) =>
      OriginalImportTimeZone._(identifier, true, _location(identifier));

  factory OriginalImportTimeZone.iana(String identifier) =>
      OriginalImportTimeZone._(identifier, false, _location(identifier));

  OriginalImportTimeZone._(this.identifier, this.isDeviceDefault, this._zone);

  final String identifier;
  final bool isDeviceDefault;
  final tz.Location _zone;
  String get label => isDeviceDefault ? '$identifier（设备时区）' : identifier;

  DateTime calendarDate(DateTime instant) => tz.TZDateTime.from(instant, _zone);

  static List<String> get namedIdentifiers {
    _initialize();
    return tz.timeZoneDatabase.locations.keys.toList()..sort();
  }
}

tz.Location _location(String identifier) {
  _initialize();
  final location = tz.timeZoneDatabase.locations[identifier];
  if (location != null) return location;
  // Android also permits explicit, fixed java.util.TimeZone IDs. These really
  // have no historical transitions; they are not a geographic zone's offset.
  final fixed = RegExp(r'^GMT([+-])(\d{2}):(\d{2})$').firstMatch(identifier);
  if (fixed != null) {
    final hours = int.parse(fixed[2]!);
    final minutes = int.parse(fixed[3]!);
    if (hours <= 23 && minutes <= 59) {
      final offset = Duration(
        minutes: (fixed[1] == '-' ? -1 : 1) * (hours * 60 + minutes),
      );
      return tz.Location(identifier, [], [], [
        tz.TimeZone(offset, isDst: false, abbreviation: identifier),
      ]);
    }
  }
  throw const BackupFormatException('不支持这个时区标识');
}

bool _initialized = false;
void _initialize() {
  if (_initialized) return;
  data.initializeTimeZones();
  _initialized = true;
}
