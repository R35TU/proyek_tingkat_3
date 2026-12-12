import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tata_saka_app/core/theme/app_colors.dart';

/// Token warna semantik dan permukaan khusus yang beradaptasi otomatis
/// antara Light Mode dan Dark Mode via [ThemeExtension].
@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  final Color surfaceVariant;
  final Color textSecondary;

  final Color accent;
  final Color accentContainer;
  final Color onAccent;

  final Color success;
  final Color successContainer;
  final Color onSuccess;

  final Color warning;
  final Color warningContainer;
  final Color onWarning;

  final Color info;
  final Color infoContainer;
  final Color onInfo;

  final Color danger;
  final Color dangerContainer;
  final Color onDanger;

  final Color tableHeader;
  final Color tableStripe;
  final Color documentPaper;
  final Color documentInk;
  final Color scrim;

  final Color brandRed;
  final Color brandBlue;
  final Color glassSurface;
  final Color glassBorder;
  final Color elevatedShadow;

  const AppSemanticColors({
    required this.surfaceVariant,
    required this.textSecondary,
    required this.accent,
    required this.accentContainer,
    required this.onAccent,
    required this.success,
    required this.successContainer,
    required this.onSuccess,
    required this.warning,
    required this.warningContainer,
    required this.onWarning,
    required this.info,
    required this.infoContainer,
    required this.onInfo,
    required this.danger,
    required this.dangerContainer,
    required this.onDanger,
    required this.tableHeader,
    required this.tableStripe,
    required this.documentPaper,
    required this.documentInk,
    required this.scrim,
    this.brandRed = AppColors.lightBrandRed,
    this.brandBlue = AppColors.lightBrandBlue,
    this.glassSurface = AppColors.lightGlassSurface,
    this.glassBorder = AppColors.lightGlassBorder,
    this.elevatedShadow = AppColors.lightShadow,
  });

  static const AppSemanticColors light = AppSemanticColors(
    surfaceVariant: AppColors.lightSurfaceVariant,
    textSecondary: AppColors.lightTextSecondary,
    accent: AppColors.lightPrimaryAccent,
    accentContainer: AppColors.lightPrimaryAccentContainer,
    onAccent: AppColors.lightOnAccent,
    success: AppColors.lightSuccess,
    successContainer: AppColors.lightSuccessContainer,
    onSuccess: AppColors.lightOnSuccess,
    warning: AppColors.lightWarning,
    warningContainer: AppColors.lightWarningContainer,
    onWarning: AppColors.lightOnWarning,
    info: AppColors.lightInfo,
    infoContainer: AppColors.lightInfoContainer,
    onInfo: AppColors.lightOnInfo,
    danger: AppColors.lightDanger,
    dangerContainer: AppColors.lightDangerContainer,
    onDanger: AppColors.lightOnDanger,
    tableHeader: AppColors.lightTableHeader,
    tableStripe: AppColors.lightTableStripe,
    documentPaper: AppColors.lightDocumentPaper,
    documentInk: AppColors.lightDocumentInk,
    scrim: AppColors.lightScrim,
    brandRed: AppColors.lightBrandRed,
    brandBlue: AppColors.lightBrandBlue,
    glassSurface: AppColors.lightGlassSurface,
    glassBorder: AppColors.lightGlassBorder,
    elevatedShadow: AppColors.lightShadow,
  );

  static const AppSemanticColors dark = AppSemanticColors(
    surfaceVariant: AppColors.darkSurfaceVariant,
    textSecondary: AppColors.darkTextSecondary,
    accent: AppColors.darkPrimary,
    accentContainer: AppColors.darkPrimaryContainer,
    onAccent: AppColors.darkOnPrimary,
    success: AppColors.darkSuccess,
    successContainer: AppColors.darkSuccessContainer,
    onSuccess: AppColors.darkOnSuccess,
    warning: AppColors.darkWarning,
    warningContainer: AppColors.darkWarningContainer,
    onWarning: AppColors.darkOnWarning,
    info: AppColors.darkInfo,
    infoContainer: AppColors.darkInfoContainer,
    onInfo: AppColors.darkOnInfo,
    danger: AppColors.darkDanger,
    dangerContainer: AppColors.darkDangerContainer,
    onDanger: AppColors.darkOnDanger,
    tableHeader: AppColors.darkTableHeader,
    tableStripe: AppColors.darkTableStripe,
    documentPaper: AppColors.darkDocumentPaper,
    documentInk: AppColors.darkDocumentInk,
    scrim: AppColors.darkScrim,
    brandRed: AppColors.darkBrandRed,
    brandBlue: AppColors.darkBrandBlue,
    glassSurface: AppColors.darkGlassSurface,
    glassBorder: AppColors.darkGlassBorder,
    elevatedShadow: AppColors.darkShadow,
  );

  @override
  AppSemanticColors copyWith({
    Color? surfaceVariant,
    Color? textSecondary,
    Color? accent,
    Color? accentContainer,
    Color? onAccent,
    Color? success,
    Color? successContainer,
    Color? onSuccess,
    Color? warning,
    Color? warningContainer,
    Color? onWarning,
    Color? info,
    Color? infoContainer,
    Color? onInfo,
    Color? danger,
    Color? dangerContainer,
    Color? onDanger,
    Color? tableHeader,
    Color? tableStripe,
    Color? documentPaper,
    Color? documentInk,
    Color? scrim,
    Color? brandRed,
    Color? brandBlue,
    Color? glassSurface,
    Color? glassBorder,
    Color? elevatedShadow,
  }) {
    return AppSemanticColors(
      surfaceVariant: surfaceVariant ?? this.surfaceVariant,
      textSecondary: textSecondary ?? this.textSecondary,
      accent: accent ?? this.accent,
      accentContainer: accentContainer ?? this.accentContainer,
      onAccent: onAccent ?? this.onAccent,
      success: success ?? this.success,
      successContainer: successContainer ?? this.successContainer,
      onSuccess: onSuccess ?? this.onSuccess,
      warning: warning ?? this.warning,
      warningContainer: warningContainer ?? this.warningContainer,
      onWarning: onWarning ?? this.onWarning,
      info: info ?? this.info,
      infoContainer: infoContainer ?? this.infoContainer,
      onInfo: onInfo ?? this.onInfo,
      danger: danger ?? this.danger,
      dangerContainer: dangerContainer ?? this.dangerContainer,
      onDanger: onDanger ?? this.onDanger,
      tableHeader: tableHeader ?? this.tableHeader,
      tableStripe: tableStripe ?? this.tableStripe,
      documentPaper: documentPaper ?? this.documentPaper,
      documentInk: documentInk ?? this.documentInk,
      scrim: scrim ?? this.scrim,
      brandRed: brandRed ?? this.brandRed,
      brandBlue: brandBlue ?? this.brandBlue,
      glassSurface: glassSurface ?? this.glassSurface,
      glassBorder: glassBorder ?? this.glassBorder,
      elevatedShadow: elevatedShadow ?? this.elevatedShadow,
    );
  }

  @override
  AppSemanticColors lerp(
    covariant ThemeExtension<AppSemanticColors>? other,
    double t,
  ) {
    if (other is! AppSemanticColors) return this;
    return AppSemanticColors(
      surfaceVariant: Color.lerp(surfaceVariant, other.surfaceVariant, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentContainer: Color.lerp(accentContainer, other.accentContainer, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      success: Color.lerp(success, other.success, t)!,
      successContainer: Color.lerp(successContainer, other.successContainer, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningContainer: Color.lerp(warningContainer, other.warningContainer, t)!,
      onWarning: Color.lerp(onWarning, other.onWarning, t)!,
      info: Color.lerp(info, other.info, t)!,
      infoContainer: Color.lerp(infoContainer, other.infoContainer, t)!,
      onInfo: Color.lerp(onInfo, other.onInfo, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerContainer: Color.lerp(dangerContainer, other.dangerContainer, t)!,
      onDanger: Color.lerp(onDanger, other.onDanger, t)!,
      tableHeader: Color.lerp(tableHeader, other.tableHeader, t)!,
      tableStripe: Color.lerp(tableStripe, other.tableStripe, t)!,
      documentPaper: Color.lerp(documentPaper, other.documentPaper, t)!,
      documentInk: Color.lerp(documentInk, other.documentInk, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
      brandRed: Color.lerp(brandRed, other.brandRed, t)!,
      brandBlue: Color.lerp(brandBlue, other.brandBlue, t)!,
      glassSurface: Color.lerp(glassSurface, other.glassSurface, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      elevatedShadow: Color.lerp(elevatedShadow, other.elevatedShadow, t)!,
    );
  }
}

/// Shorthand akses tema pada [BuildContext].
extension AppThemeContext on BuildContext {
  ColorScheme get colorScheme => Theme.of(this).colorScheme;

  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;

  AppSemanticColors get semantic =>
      Theme.of(this).extension<AppSemanticColors>() ??
      (isDarkMode ? AppSemanticColors.dark : AppSemanticColors.light);
}

/// Konfigurasi [ThemeData] Material 3 untuk Light Mode dan Dark Mode.
abstract final class AppTheme {
  static ThemeData get lightTheme => _buildTheme(
        brightness: Brightness.light,
        colorScheme: const ColorScheme(
          brightness: Brightness.light,
          primary: AppColors.lightPrimary,
          onPrimary: AppColors.lightOnPrimary,
          primaryContainer: AppColors.lightPrimaryContainer,
          onPrimaryContainer: AppColors.lightOnPrimaryContainer,
          secondary: AppColors.lightPrimaryAccent,
          onSecondary: AppColors.lightOnAccent,
          secondaryContainer: AppColors.lightPrimaryAccentContainer,
          onSecondaryContainer: AppColors.lightPrimaryAccent,
          surface: AppColors.lightSurface,
          onSurface: AppColors.lightTextPrimary,
          onSurfaceVariant: AppColors.lightTextSecondary,
          surfaceContainerLowest: AppColors.lightBackground,
          surfaceContainerLow: AppColors.lightSurface,
          surfaceContainer: AppColors.lightSurface,
          surfaceContainerHigh: AppColors.lightSurfaceVariant,
          surfaceContainerHighest: AppColors.lightSurfaceVariant,
          outline: AppColors.lightOutline,
          outlineVariant: AppColors.lightOutline,
          error: AppColors.lightDanger,
          onError: AppColors.lightOnDanger,
          errorContainer: AppColors.lightDangerContainer,
          onErrorContainer: AppColors.lightDanger,
          scrim: AppColors.lightScrim,
          shadow: AppColors.lightScrim,
        ),
        semantic: AppSemanticColors.light,
        scaffoldBackground: AppColors.lightBackground,
      );

  static ThemeData get darkTheme => _buildTheme(
        brightness: Brightness.dark,
        colorScheme: const ColorScheme(
          brightness: Brightness.dark,
          primary: AppColors.darkPrimary,
          onPrimary: AppColors.darkOnPrimary,
          primaryContainer: AppColors.darkPrimaryContainer,
          onPrimaryContainer: AppColors.darkOnPrimaryContainer,
          secondary: AppColors.darkPrimary,
          onSecondary: AppColors.darkOnPrimary,
          secondaryContainer: AppColors.darkPrimaryContainer,
          onSecondaryContainer: AppColors.darkPrimary,
          surface: AppColors.darkSurface,
          onSurface: AppColors.darkTextPrimary,
          onSurfaceVariant: AppColors.darkTextSecondary,
          surfaceContainerLowest: AppColors.darkBackground,
          surfaceContainerLow: AppColors.darkSurface,
          surfaceContainer: AppColors.darkSurface,
          surfaceContainerHigh: AppColors.darkSurfaceVariant,
          surfaceContainerHighest: AppColors.darkSurfaceVariant,
          outline: AppColors.darkOutline,
          outlineVariant: AppColors.darkOutline,
          error: AppColors.darkDanger,
          onError: AppColors.darkOnDanger,
          errorContainer: AppColors.darkDangerContainer,
          onErrorContainer: AppColors.darkDanger,
          scrim: AppColors.darkScrim,
          shadow: AppColors.darkScrim,
        ),
        semantic: AppSemanticColors.dark,
        scaffoldBackground: AppColors.darkBackground,
      );

  static ThemeData _buildTheme({
    required Brightness brightness,
    required ColorScheme colorScheme,
    required AppSemanticColors semantic,
    required Color scaffoldBackground,
  }) {
    final bool isDark = brightness == Brightness.dark;
    final Color surface = colorScheme.surface;
    final Color onSurface = colorScheme.onSurface;
    final Color outline = colorScheme.outline;
    final Color primary = colorScheme.primary;
    final Color onPrimary = colorScheme.onPrimary;
    final Color surfaceVariant = semantic.surfaceVariant;
    final Color textSecondary = semantic.textSecondary;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: 'Inter',
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBackground,
      canvasColor: surface,
      cardColor: surface,
      dividerColor: outline,
      extensions: <ThemeExtension<dynamic>>[semantic],
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        foregroundColor: onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: onSurface,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
        iconTheme: IconThemeData(color: onSurface),
        systemOverlayStyle:
            isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      ),
      cardTheme: CardThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: outline, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: isDark ? 0 : 8,
        titleTextStyle: TextStyle(
          color: onSurface,
          fontSize: 17,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
          fontFamily: 'Inter',
        ),
        contentTextStyle: TextStyle(
          color: textSecondary,
          fontSize: 13.5,
          height: 1.45,
          fontFamily: 'Inter',
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: outline, width: 1),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        modalBackgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        showDragHandle: false,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        elevation: isDark ? 0 : 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: outline),
        ),
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        menuStyle: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(surface),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          side: WidgetStatePropertyAll(BorderSide(color: outline)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? surfaceVariant : primary,
        contentTextStyle: TextStyle(
          color: isDark ? onSurface : onPrimary,
          fontSize: 13.5,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: isDark ? BorderSide(color: outline) : BorderSide.none,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceVariant,
        hintStyle: TextStyle(color: textSecondary),
        labelStyle: TextStyle(color: textSecondary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: semantic.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: semantic.danger, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: onSurface,
          side: BorderSide(color: outline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: primary),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: onPrimary,
        elevation: isDark ? 0 : 2,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: surface,
        selectedItemColor: primary,
        unselectedItemColor: textSecondary,
        elevation: 0,
        type: BottomNavigationBarType.fixed,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: primary,
        unselectedLabelColor: textSecondary,
        indicatorColor: primary,
        dividerColor: outline,
        labelStyle: const TextStyle(
          fontFamily: 'Inter',
          fontWeight: FontWeight.w700,
          fontSize: 13.5,
        ),
        unselectedLabelStyle: const TextStyle(
          fontFamily: 'Inter',
          fontWeight: FontWeight.w500,
          fontSize: 13.5,
        ),
      ),
      dataTableTheme: DataTableThemeData(
        headingRowColor: WidgetStatePropertyAll(surfaceVariant),
        dividerThickness: 1,
        headingTextStyle: TextStyle(
          color: onSurface,
          fontWeight: FontWeight.w700,
          fontSize: 12.5,
          fontFamily: 'Inter',
        ),
        dataTextStyle: TextStyle(
          color: onSurface,
          fontSize: 13,
          fontFamily: 'Inter',
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      dividerTheme: DividerThemeData(
        color: outline,
        thickness: 1,
        space: 1,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceVariant,
        selectedColor: colorScheme.primaryContainer,
        side: BorderSide(color: outline),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
        ),
        labelStyle: TextStyle(color: onSurface, fontSize: 12.5),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return onPrimary;
          return isDark ? onSurface : surface;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return primary;
          return surfaceVariant;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return primary;
          return outline;
        }),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return primary;
          return Colors.transparent;
        }),
        checkColor: WidgetStatePropertyAll(onPrimary),
        side: BorderSide(color: outline, width: 1.5),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: isDark ? surfaceVariant : primary,
        headerForegroundColor: isDark ? onSurface : onPrimary,
        dividerColor: outline,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: outline),
        ),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: surface,
        dialBackgroundColor: surfaceVariant,
        hourMinuteColor: surfaceVariant,
        hourMinuteTextColor: onSurface,
        dialTextColor: onSurface,
        entryModeIconColor: textSecondary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: outline),
        ),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.hovered)) {
            return textSecondary.withValues(alpha: 0.7);
          }
          return outline.withValues(alpha: isDark ? 0.9 : 0.85);
        }),
        trackColor: const WidgetStatePropertyAll(Colors.transparent),
        radius: const Radius.circular(8),
        thickness: const WidgetStatePropertyAll(6),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: primary,
        linearTrackColor: surfaceVariant,
        circularTrackColor: surfaceVariant,
      ),
      tooltipTheme: TooltipThemeData(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isDark ? surfaceVariant : primary,
          borderRadius: BorderRadius.circular(8),
          border: isDark ? Border.all(color: outline) : null,
          boxShadow: isDark
              ? const []
              : [
                  BoxShadow(
                    color: semantic.elevatedShadow,
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        textStyle: TextStyle(
          color: isDark ? onSurface : onPrimary,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
