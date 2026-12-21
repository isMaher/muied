import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../ui/tokens.dart';

/// Maps the Muied tokens onto Material so that stock widgets are on-brand:
/// no elevation, no tinted surface overlays, hairlines and soft fills.
ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final c = dark ? MuiedColors.dark : MuiedColors.light;

  final scheme = ColorScheme(
    brightness: brightness,
    primary: c.primary,
    onPrimary: c.onPrimary,
    primaryContainer: c.accentSoft,
    onPrimaryContainer: dark ? c.ink : c.primaryDeep,
    secondary: c.primary,
    onSecondary: c.onPrimary,
    secondaryContainer: c.accentSoft,
    onSecondaryContainer: dark ? c.ink : c.primaryDeep,
    tertiary: c.accent,
    onTertiary: c.ink,
    tertiaryContainer: c.accentSoft,
    onTertiaryContainer: dark ? c.ink : c.primaryDeep,
    error: c.danger,
    onError: c.onDanger,
    errorContainer: c.dangerSoft,
    onErrorContainer: c.danger,
    surface: c.surface,
    onSurface: c.ink,
    onSurfaceVariant: c.inkMuted,
    surfaceDim: c.background,
    surfaceBright: c.surface,
    surfaceContainerLowest: c.surface,
    surfaceContainerLow: c.surface,
    surfaceContainer: c.surfaceMuted,
    surfaceContainerHigh: c.surfaceMuted,
    surfaceContainerHighest: c.surfaceMuted,
    outline: c.line,
    outlineVariant: c.line,
    surfaceTint: Colors.transparent,
    shadow: Colors.transparent,
    scrim: const Color(0x8A000000),
    inverseSurface: c.ink,
    onInverseSurface: c.background,
    inversePrimary: c.accent,
  );

  TextStyle t(TextStyle s, [Color? color]) => s.copyWith(color: color ?? c.ink);
  final strongLabel = MuiedType.label.strong;
  final textTheme = TextTheme(
    displayLarge: t(MuiedType.display),
    displayMedium: t(MuiedType.display),
    displaySmall: t(MuiedType.display),
    headlineLarge: t(MuiedType.display),
    headlineMedium: t(MuiedType.title),
    headlineSmall: t(MuiedType.title),
    titleLarge: t(MuiedType.title),
    titleMedium: t(MuiedType.body.strong),
    titleSmall: t(strongLabel),
    bodyLarge: t(MuiedType.body),
    bodyMedium: t(MuiedType.label.copyWith(fontWeight: FontWeight.w400)),
    bodySmall: t(MuiedType.caption, c.inkMuted),
    labelLarge: t(strongLabel),
    labelMedium: t(MuiedType.caption),
    labelSmall: t(MuiedType.caption, c.inkMuted),
  );

  const controlShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(Radii.control)),
  );
  const sectionShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(Radii.section)),
  );
  const buttonMin = Size(64, 44);
  const buttonPad = EdgeInsetsDirectional.symmetric(horizontal: Space.l);
  final noOverlayElevation = const WidgetStatePropertyAll<double>(0);

  OutlineInputBorder inputBorder(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.control),
        borderSide: BorderSide(color: color, width: width),
      );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: MuiedType.family,
    textTheme: textTheme,
    extensions: [c],
    scaffoldBackgroundColor: c.background,
    canvasColor: c.surface,
    dividerColor: c.line,
    splashFactory: InkRipple.splashFactory,
    splashColor: c.primary.withValues(alpha: 0.08),
    highlightColor: c.primary.withValues(alpha: 0.05),
    visualDensity: VisualDensity.standard,
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: c.primary,
      selectionColor: c.accent.withValues(alpha: 0.35),
      selectionHandleColor: c.primary,
    ),
    appBarTheme: AppBarTheme(
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      backgroundColor: c.band,
      foregroundColor: c.onBand,
      surfaceTintColor: Colors.transparent,
      iconTheme: IconThemeData(color: c.onBand, size: 22),
      actionsIconTheme: IconThemeData(color: c.onBand, size: 22),
      titleTextStyle: MuiedType.headline.copyWith(color: c.onBand),
      systemOverlayStyle: SystemUiOverlayStyle.light,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        elevation: 0,
        minimumSize: buttonMin,
        padding: buttonPad,
        shape: controlShape,
        textStyle: strongLabel,
        backgroundColor: c.primary,
        foregroundColor: c.onPrimary,
        disabledBackgroundColor: c.surfaceMuted,
        disabledForegroundColor: c.inkMuted,
      ).copyWith(elevation: noOverlayElevation),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        elevation: 0,
        minimumSize: buttonMin,
        padding: buttonPad,
        shape: controlShape,
        textStyle: strongLabel,
        backgroundColor: c.primary,
        foregroundColor: c.onPrimary,
        disabledBackgroundColor: c.surfaceMuted,
        disabledForegroundColor: c.inkMuted,
        shadowColor: Colors.transparent,
      ).copyWith(elevation: noOverlayElevation),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        elevation: 0,
        minimumSize: buttonMin,
        padding: buttonPad,
        shape: controlShape,
        textStyle: strongLabel,
        foregroundColor: c.ink,
        side: BorderSide(color: c.line),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(44, 40),
        padding: const EdgeInsetsDirectional.symmetric(horizontal: Space.m),
        shape: controlShape,
        textStyle: strongLabel,
        foregroundColor: c.primary,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: c.inkMuted),
    ),
    iconTheme: IconThemeData(color: c.inkMuted, size: 22),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      elevation: 0,
      focusElevation: 0,
      hoverElevation: 0,
      highlightElevation: 0,
      disabledElevation: 0,
      backgroundColor: c.primary,
      foregroundColor: c.onPrimary,
      shape: controlShape,
      extendedTextStyle: strongLabel,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: c.surface,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.section),
        side: BorderSide(color: c.line),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.surfaceMuted,
      isDense: true,
      contentPadding: const EdgeInsetsDirectional.symmetric(
        horizontal: 14,
        vertical: 12,
      ),
      hintStyle: MuiedType.body.copyWith(color: c.inkMuted),
      labelStyle: MuiedType.body.copyWith(color: c.inkMuted),
      floatingLabelStyle: MuiedType.label.copyWith(color: c.primary),
      helperStyle: MuiedType.caption.copyWith(color: c.inkMuted),
      errorStyle: MuiedType.caption.copyWith(color: c.danger),
      errorMaxLines: 2,
      helperMaxLines: 2,
      prefixIconColor: c.inkMuted,
      suffixIconColor: c.inkMuted,
      border: inputBorder(Colors.transparent),
      enabledBorder: inputBorder(Colors.transparent),
      disabledBorder: inputBorder(Colors.transparent),
      focusedBorder: inputBorder(c.primary, 1.5),
      errorBorder: inputBorder(c.danger),
      focusedErrorBorder: inputBorder(c.danger, 1.5),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: c.inkMuted,
      textColor: c.ink,
      tileColor: Colors.transparent,
      contentPadding: const EdgeInsetsDirectional.symmetric(
        horizontal: Space.screen,
      ),
      horizontalTitleGap: Space.m,
      minVerticalPadding: Space.m,
      titleTextStyle: MuiedType.body.copyWith(
        color: c.ink,
        fontWeight: FontWeight.w500,
      ),
      subtitleTextStyle: MuiedType.label.copyWith(
        color: c.inkMuted,
        fontWeight: FontWeight.w400,
      ),
      leadingAndTrailingTextStyle: MuiedType.label.copyWith(color: c.inkMuted),
    ),
    dividerTheme: DividerThemeData(color: c.line, thickness: 1, space: 1),
    bottomSheetTheme: BottomSheetThemeData(
      elevation: 0,
      modalElevation: 0,
      backgroundColor: c.surface,
      modalBackgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: c.line,
      dragHandleSize: const Size(36, 4),
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(Radii.section),
        ),
      ),
    ),
    dialogTheme: DialogThemeData(
      elevation: 0,
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      shape: sectionShape,
      titleTextStyle: MuiedType.headline.copyWith(color: c.ink),
      contentTextStyle: MuiedType.body.copyWith(color: c.inkMuted),
    ),
    snackBarTheme: SnackBarThemeData(
      elevation: 0,
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.ink,
      contentTextStyle: MuiedType.label.copyWith(color: c.background),
      actionTextColor: c.accent,
      shape: controlShape,
      insetPadding: const EdgeInsets.all(Space.l),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? c.onPrimary : c.inkMuted,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? c.primary : c.surfaceMuted,
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Colors.transparent : c.line,
      ),
      trackOutlineWidth: const WidgetStatePropertyAll(1),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      side: BorderSide(color: c.inkMuted, width: 1.5),
      fillColor: WidgetStateProperty.resolveWith(
        (s) =>
            s.contains(WidgetState.selected) ? c.primary : Colors.transparent,
      ),
      checkColor: WidgetStatePropertyAll(c.onPrimary),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? c.primary : c.inkMuted,
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        elevation: noOverlayElevation,
        minimumSize: const WidgetStatePropertyAll(Size(48, 40)),
        textStyle: WidgetStatePropertyAll(MuiedType.label),
        shape: const WidgetStatePropertyAll(controlShape),
        side: WidgetStatePropertyAll(BorderSide(color: c.line)),
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.accentSoft : c.surface,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? (dark ? c.ink : c.primaryDeep)
              : c.inkMuted,
        ),
      ),
    ),
    chipTheme: ChipThemeData(
      elevation: 0,
      pressElevation: 0,
      backgroundColor: c.surfaceMuted,
      selectedColor: c.accentSoft,
      disabledColor: c.surfaceMuted,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      selectedShadowColor: Colors.transparent,
      side: BorderSide.none,
      shape: controlShape,
      showCheckmark: false,
      labelStyle: MuiedType.label.copyWith(color: c.ink),
      secondaryLabelStyle: MuiedType.label.copyWith(color: c.ink),
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 6,
        vertical: 6,
      ),
      iconTheme: IconThemeData(color: c.inkMuted, size: 18),
    ),
    navigationBarTheme: NavigationBarThemeData(
      elevation: 0,
      height: 64,
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: c.accentSoft,
      labelTextStyle: WidgetStatePropertyAll(
        MuiedType.caption.copyWith(color: c.ink),
      ),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: c.primary,
      unselectedLabelColor: c.inkMuted,
      indicatorColor: c.primary,
      dividerColor: c.line,
      labelStyle: strongLabel,
      unselectedLabelStyle: MuiedType.label,
    ),
    popupMenuTheme: PopupMenuThemeData(
      elevation: 0,
      color: c.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.control),
        side: BorderSide(color: c.line),
      ),
      textStyle: MuiedType.body.copyWith(color: c.ink),
    ),
    menuTheme: MenuThemeData(
      style: MenuStyle(
        elevation: noOverlayElevation,
        backgroundColor: WidgetStatePropertyAll(c.surface),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.control),
            side: BorderSide(color: c.line),
          ),
        ),
      ),
    ),
    datePickerTheme: DatePickerThemeData(
      elevation: 0,
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      shape: sectionShape,
      headerBackgroundColor: c.surface,
      headerForegroundColor: c.ink,
    ),
    timePickerTheme: TimePickerThemeData(
      elevation: 0,
      backgroundColor: c.surface,
      shape: sectionShape,
      hourMinuteShape: controlShape,
      dayPeriodShape: controlShape,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: c.primary,
      linearTrackColor: c.surfaceMuted,
      circularTrackColor: Colors.transparent,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: c.ink,
        borderRadius: BorderRadius.circular(8),
      ),
      textStyle: MuiedType.caption.copyWith(color: c.background),
    ),
  );
}
