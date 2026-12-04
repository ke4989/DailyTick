import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Cool page background sampled from the original home capture.
const Color pageBackground = Color(0xFFF5F5F7);

const Color cardColor = Color(0xFFFAFAFA);

/// Near-black text sampled beside the Done label.
const Color labelInk = Color(0xFF323232);

String appDisplayName(Locale locale) {
  return locale.languageCode.toLowerCase().startsWith('zh') ? '每日滴答' : 'DailyTick';
}

/// Form and settings selection. Fixed blue-gray, separate from habit colors.
const Color formChipFill = Color(0xFFF4F7F8);
const Color formChipSelected = Color(0xFF455A64);
const Color formChipBorder = Color(0xFFC5D0D6);
const Color formChipSelectedBorder = Color(0xFF455A64);
const Color formChipOnSelected = Color(0xFFFFFFFF);
const Color formAccentInk = Color(0xFF455A64);
const Color formAccent = Color(0xFF607D8B);

// Regular is the lightest bundled Outfit face; keep the tiny date glyph unbolded.
const yearFirstDayTextStyle = TextStyle(
  fontFamily: 'Outfit',
  fontWeight: FontWeight.w400,
  height: 1,
);

Color historyRecordDashColor(Color habit, Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final hsl = HSLColor.fromColor(habit);
  return hsl
      .withLightness(
        hsl.lightness.clamp(dark ? 0.75 : 0.24, dark ? 0.78 : 0.28),
      )
      .withSaturation(hsl.saturation.clamp(0, 0.65))
      .toColor()
      .withValues(alpha: 0.9);
}

Color yearFirstDayInk(Color background, Brightness brightness) {
  final surface = brightness == Brightness.dark
      ? AppColors.dark.card
      : AppColors.light.card;
  final luminance = Color.alphaBlend(background, surface).computeLuminance();
  final dark = AppColors.light.ink;
  final light = AppColors.dark.ink;
  double contrast(Color ink) {
    final other = ink.computeLuminance();
    return other > luminance
        ? (other + 0.05) / (luminance + 0.05)
        : (luminance + 0.05) / (other + 0.05);
  }

  return contrast(dark) >= contrast(light) ? dark : light;
}

/// Provisional press and section timing. Not taken from the 2.433s Lottie.
const Duration stateChangeDuration = Duration(milliseconds: 220);

/// Shared native AppWidget geometry, exported by generate_appwidget_resources.py.
abstract final class DesktopWidgetLayout {
  static const padding = 8.0;
  static const compactPadding = 4.0;
  static const radius = 20.0;
  static const buttonExtent = 40.0;
  static const iconExtent = 26.0;
  static const nameSize = 14.0;
  static const countSize = 12.0;

  // Approved widget reference artwork; scale the whole composition uniformly.
  static const referenceUnit = 96.0;
  static const compactWidth = 76.0;
  static const horizontalWidth = 196.0;
  static const tallWidth = 80.0;
  static const squareWidth = 188.0;
  static const wideWidth = 372.0;
  static const contentPadding = 12.0;
  static const wideTop = 10.0;
  static const tallTop = 8.0;
  static const contentGap = 8.0;
  static const tallGap = 6.0;
  static const descriptionGap = 4.0;
  static const squareGroupShift = 4.0;
  static const compactRing = 52.0;
  static const horizontalRing = 46.0;
  static const tallRing = 46.0;
  static const squareRing = 52.0;
  static const wideRing = 48.0;
  static const tileExtent = 32.0;
  static const tileRadius = 10.0;
  static const titleSize = 16.0;
  static const tallTitleSize = 14.0;
  static const captionSize = 12.0;
  static const statusSize = 11.0;
  static const periodValueSize = 22.0;
  static const inlineValueSize = 15.0;
  static const inlineGap = 16.0;
  static const ringCountSize = 16.0;
  static const smallRingCountSize = 14.0;
  static const compactEmojiSize = 22.0;
  static const tileEmojiSize = 16.0;
  static const tallEmojiSize = 17.0;
  static const statisticsHeight = 48.0;
  static const statisticsValueTop = 16.0;
  static const minimumTouchExtent = 48.0;
  static const heatmapGap = 3.0;
}

abstract final class HomeReorderMotion {
  static const liftScale = 0.015;
}

abstract final class AppIconLayout {
  static const cardRadius = 20.0;
  static const choiceRadius = 16.0;
  static const choiceExtent = 112.0;
  static const padding = 16.0;
  static const gap = 12.0;
  static const sectionGap = 10.0;
  static const selectionStroke = 1.2;
}

class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.page,
    required this.card,
    required this.ink,
    required this.muted,
    required this.chipFill,
    required this.chipSelected,
    required this.chipBorder,
    required this.chipSelectedBorder,
    required this.chipInk,
    required this.chipOnSelected,
  });

  final Color page;
  final Color card;
  final Color ink;
  final Color muted;
  final Color chipFill;
  final Color chipSelected;
  final Color chipBorder;
  final Color chipSelectedBorder;
  final Color chipInk;
  final Color chipOnSelected;

  static const light = AppColors(
    page: pageBackground,
    card: cardColor,
    ink: labelInk,
    muted: Color(0xFF8E8E93),
    chipFill: formChipFill,
    chipSelected: formChipSelected,
    chipBorder: formChipBorder,
    chipSelectedBorder: formChipSelectedBorder,
    chipInk: formAccentInk,
    chipOnSelected: formChipOnSelected,
  );

  static const dark = AppColors(
    page: Color(0xFF121416),
    card: Color(0xFF1C1F22),
    ink: Color(0xFFE6E8EA),
    muted: Color(0xFF9AA3A8),
    chipFill: Color(0xFF243036),
    chipSelected: Color(0xFF8EACB8),
    chipBorder: Color(0xFF3A4A52),
    chipSelectedBorder: Color(0xFF8EACB8),
    chipInk: Color(0xFFD5E2E8),
    chipOnSelected: Color(0xFF121416),
  );

  static AppColors of(BuildContext context) {
    return Theme.of(context).extension<AppColors>() ?? light;
  }

  @override
  AppColors copyWith({
    Color? page,
    Color? card,
    Color? ink,
    Color? muted,
    Color? chipFill,
    Color? chipSelected,
    Color? chipBorder,
    Color? chipSelectedBorder,
    Color? chipInk,
    Color? chipOnSelected,
  }) {
    return AppColors(
      page: page ?? this.page,
      card: card ?? this.card,
      ink: ink ?? this.ink,
      muted: muted ?? this.muted,
      chipFill: chipFill ?? this.chipFill,
      chipSelected: chipSelected ?? this.chipSelected,
      chipBorder: chipBorder ?? this.chipBorder,
      chipSelectedBorder: chipSelectedBorder ?? this.chipSelectedBorder,
      chipInk: chipInk ?? this.chipInk,
      chipOnSelected: chipOnSelected ?? this.chipOnSelected,
    );
  }

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) {
      return this;
    }
    return AppColors(
      page: Color.lerp(page, other.page, t)!,
      card: Color.lerp(card, other.card, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      chipFill: Color.lerp(chipFill, other.chipFill, t)!,
      chipSelected: Color.lerp(chipSelected, other.chipSelected, t)!,
      chipBorder: Color.lerp(chipBorder, other.chipBorder, t)!,
      chipSelectedBorder: Color.lerp(chipSelectedBorder, other.chipSelectedBorder, t)!,
      chipInk: Color.lerp(chipInk, other.chipInk, t)!,
      chipOnSelected: Color.lerp(chipOnSelected, other.chipOnSelected, t)!,
    );
  }
}

ThemeData buildAppTheme(Brightness brightness) {
  final colors = brightness == Brightness.dark ? AppColors.dark : AppColors.light;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: formAccent,
    onPrimary: Colors.white,
    secondary: formAccent,
    onSecondary: Colors.white,
    secondaryContainer: colors.chipSelected,
    onSecondaryContainer: colors.chipOnSelected,
    error: const Color(0xFFB85C5C),
    onError: Colors.white,
    surface: colors.card,
    onSurface: colors.ink,
  );
  final base = ThemeData(
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: colors.page,
    canvasColor: colors.page,
    fontFamily: 'Outfit',
    extensions: [colors],
    appBarTheme: AppBarTheme(
      backgroundColor: colors.page,
      foregroundColor: colors.ink,
      elevation: 0,
      systemOverlayStyle: brightness == Brightness.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
    ),
    dialogTheme: DialogThemeData(backgroundColor: colors.card),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: colors.card),
    inputDecorationTheme: InputDecorationTheme(hintStyle: TextStyle(color: colors.muted)),
    chipTheme: ChipThemeData(
      backgroundColor: colors.chipFill,
      selectedColor: colors.chipSelected,
      disabledColor: colors.chipFill,
      checkmarkColor: colors.chipOnSelected,
      showCheckmark: true,
      side: BorderSide(color: colors.chipBorder),
      labelStyle: TextStyle(color: colors.ink, fontSize: 13, fontWeight: FontWeight.w500),
      secondaryLabelStyle: TextStyle(color: colors.chipOnSelected, fontSize: 13, fontWeight: FontWeight.w600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected) ? colors.chipSelected : colors.chipFill;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected) ? colors.chipOnSelected : colors.ink;
        }),
        side: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return BorderSide(color: selected ? colors.chipSelectedBorder : colors.chipBorder);
        }),
      ),
    ),
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(fontFamily: 'Outfit', bodyColor: colors.ink, displayColor: colors.ink),
  );
}

Color habitColor(int rgb) => Color(0xFF000000 | rgb);

Color habitTint(Color color, double strength) {
  return Color.lerp(color, const Color(0xFFF7F4F2), 1 - strength)!;
}
