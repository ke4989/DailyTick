import 'dart:convert';

/// Rebuild display preferences. Defaults follow the 2026-11-14 settings screenshots.
class AppUi {
  const AppUi({
    this.accent = 0x323232,
    this.showHomeOverview = false,
    this.confirmBackfill = false,
    this.confirmUndo = true,
    this.yearAnimation = true,
    this.yearEmptyTheme = true,
    this.yearCompleteBackground = true,
    this.yearShadow = true,
    this.weekEmptyRound = false,
    this.weekDoneRound = true,
    this.weekDoneLarge = false,
    this.weekTodayLarge = false,
    this.weekLabel = 'week',
    this.weekDoneIcon = true,
    this.weekCompleteBackground = false,
    this.weekShadow = true,
    this.appearance = 'light',
    this.homeBoard = 'year',
  });

  final int accent;
  final bool showHomeOverview;
  final bool confirmBackfill;
  final bool confirmUndo;
  final bool yearAnimation;
  final bool yearEmptyTheme;
  final bool yearCompleteBackground;
  final bool yearShadow;
  final bool weekEmptyRound;
  final bool weekDoneRound;
  final bool weekDoneLarge;
  final bool weekTodayLarge;

  /// `none`, `week`, or `date`.
  final String weekLabel;
  final bool weekDoneIcon;
  final bool weekCompleteBackground;
  final bool weekShadow;

  /// `light`, `dark`, or `system`. Missing values stay light.
  final String appearance;

  /// `year` or `week`.
  final String homeBoard;

  static const fallback = AppUi();

  AppUi copyWith({
    int? accent,
    bool? showHomeOverview,
    bool? confirmBackfill,
    bool? confirmUndo,
    bool? yearAnimation,
    bool? yearEmptyTheme,
    bool? yearCompleteBackground,
    bool? yearShadow,
    bool? weekEmptyRound,
    bool? weekDoneRound,
    bool? weekDoneLarge,
    bool? weekTodayLarge,
    String? weekLabel,
    bool? weekDoneIcon,
    bool? weekCompleteBackground,
    bool? weekShadow,
    String? appearance,
    String? homeBoard,
  }) {
    return AppUi(
      accent: accent ?? this.accent,
      showHomeOverview: showHomeOverview ?? this.showHomeOverview,
      confirmBackfill: confirmBackfill ?? this.confirmBackfill,
      confirmUndo: confirmUndo ?? this.confirmUndo,
      yearAnimation: yearAnimation ?? this.yearAnimation,
      yearEmptyTheme: yearEmptyTheme ?? this.yearEmptyTheme,
      yearCompleteBackground: yearCompleteBackground ?? this.yearCompleteBackground,
      yearShadow: yearShadow ?? this.yearShadow,
      weekEmptyRound: weekEmptyRound ?? this.weekEmptyRound,
      weekDoneRound: weekDoneRound ?? this.weekDoneRound,
      weekDoneLarge: weekDoneLarge ?? this.weekDoneLarge,
      weekTodayLarge: weekTodayLarge ?? this.weekTodayLarge,
      weekLabel: weekLabel ?? this.weekLabel,
      weekDoneIcon: weekDoneIcon ?? this.weekDoneIcon,
      weekCompleteBackground: weekCompleteBackground ?? this.weekCompleteBackground,
      weekShadow: weekShadow ?? this.weekShadow,
      appearance: appearance ?? this.appearance,
      homeBoard: homeBoard ?? this.homeBoard,
    );
  }

  String encode() => jsonEncode({
    'accent': accent,
    'showHomeOverview': showHomeOverview,
    'confirmBackfill': confirmBackfill,
    'confirmUndo': confirmUndo,
    'yearAnimation': yearAnimation,
    'yearEmptyTheme': yearEmptyTheme,
    'yearCompleteBackground': yearCompleteBackground,
    'yearShadow': yearShadow,
    'weekEmptyRound': weekEmptyRound,
    'weekDoneRound': weekDoneRound,
    'weekDoneLarge': weekDoneLarge,
    'weekTodayLarge': weekTodayLarge,
    'weekLabel': weekLabel,
    'weekDoneIcon': weekDoneIcon,
    'weekCompleteBackground': weekCompleteBackground,
    'weekShadow': weekShadow,
    'appearance': appearance,
    'homeBoard': homeBoard,
  });

  factory AppUi.decode(String raw) {
    if (raw.trim().isEmpty) {
      return fallback;
    }
    final Object? parsed;
    try {
      parsed = jsonDecode(raw);
    } on FormatException {
      return fallback;
    }
    if (parsed is! Map) {
      return fallback;
    }
    final json = Map<String, Object?>.from(parsed);
    bool flag(String key, bool whenMissing) {
      final value = json[key];
      return value is bool ? value : whenMissing;
    }
    final label = json['weekLabel'];
    final appearance = json['appearance'];
    return AppUi(
      accent: json['accent'] is int ? json['accent'] as int : fallback.accent,
      showHomeOverview: flag('showHomeOverview', false),
      confirmBackfill: flag('confirmBackfill', false),
      confirmUndo: flag('confirmUndo', true),
      yearAnimation: flag('yearAnimation', true),
      yearEmptyTheme: flag('yearEmptyTheme', true),
      yearCompleteBackground: flag('yearCompleteBackground', true),
      yearShadow: flag('yearShadow', true),
      weekEmptyRound: flag('weekEmptyRound', false),
      weekDoneRound: flag('weekDoneRound', true),
      weekDoneLarge: flag('weekDoneLarge', false),
      weekTodayLarge: flag('weekTodayLarge', false),
      weekLabel: label == 'none' || label == 'date' || label == 'week' ? label as String : 'week',
      weekDoneIcon: flag('weekDoneIcon', true),
      weekCompleteBackground: flag('weekCompleteBackground', false),
      weekShadow: flag('weekShadow', true),
      appearance: appearance == 'dark' || appearance == 'system' ? appearance as String : 'light',
      homeBoard: json['homeBoard'] == 'week' ? 'week' : 'year',
    );
  }
}
