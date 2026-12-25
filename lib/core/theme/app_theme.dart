import 'package:flutter/material.dart';

import 'app_design_tokens.dart';
import 'app_palette.dart';
import 'app_typography.dart';
import 'masrofy_theme_extension.dart';
import 'soft_field_border.dart';

/// Light and dark themes. Each is built once: settings changes rebuild the
/// app widget often (every time hidden amounts are revealed, for example).
class AppTheme {
  const AppTheme._();

  static final ThemeData _light = _buildTheme(
    colors: AppPalette.light,
    // Amount text colours meet WCAG AA (4.5:1) on every light surface.
    extension: MasrofyThemeExtension(
      income: const Color(0xFF00695C),
      expense: const Color(0xFFB23A1C),
      chartIncome: const Color(0xFF00897B),
      chartExpense: const Color(0xFFC2452A),
      savings: const Color(0xFF4A6F65),
      warning: AppPalette.sand300,
      success: const Color(0xFF2E7D32),
      danger: const Color(0xFFC62828),
      info: const Color(0xFF1565C0),
      budgetSafe: const Color(0xFF1E7B6E),
      budgetWarning: const Color(0xFF8A5C00),
      budgetExceeded: const Color(0xFFC62828),
      elevatedSurface: AppPalette.light.surfaceContainerLowest,
      cardBorder: AppPalette.light.outlineVariant.withValues(alpha: 0.6),
      divider: AppPalette.light.outlineVariant.withValues(alpha: 0.6),
      subtleText: AppPalette.light.onSurfaceVariant,
      maskedAmount: const Color(0xFF6B7280),
      disabled: AppPalette.light.onSurface.withValues(alpha: 0.38),
      heroStart: AppPalette.teal900,
      heroEnd: AppPalette.teal600,
      onHero: Colors.white,
      onHeroMuted: const Color(0xFFCDE9EA),
      heroAccent: AppPalette.sand200,
    ),
  );

  static final ThemeData _dark = _buildTheme(
    colors: AppPalette.dark,
    extension: MasrofyThemeExtension(
      income: const Color(0xFF7DD3C7),
      expense: const Color(0xFFFFA08A),
      chartIncome: const Color(0xFF1FA594),
      chartExpense: const Color(0xFFE8704F),
      savings: const Color(0xFFA7C4B5),
      warning: AppPalette.sand300,
      success: const Color(0xFF81C784),
      danger: const Color(0xFFEF9A9A),
      info: const Color(0xFF90CAF9),
      budgetSafe: const Color(0xFF6FCBB9),
      budgetWarning: const Color(0xFFFFD166),
      budgetExceeded: const Color(0xFFEF9A9A),
      elevatedSurface: AppPalette.dark.surfaceContainerLow,
      cardBorder: AppPalette.dark.outlineVariant.withValues(alpha: 0.6),
      divider: AppPalette.dark.outlineVariant.withValues(alpha: 0.7),
      subtleText: AppPalette.dark.onSurfaceVariant,
      maskedAmount: const Color(0xFF9CA3AF),
      disabled: AppPalette.dark.onSurface.withValues(alpha: 0.42),
      heroStart: const Color(0xFF0B3A40),
      heroEnd: const Color(0xFF14606A),
      onHero: const Color(0xFFF1FAFA),
      onHeroMuted: const Color(0xFFBFDFE0),
      heroAccent: AppPalette.sand200,
    ),
  );

  static ThemeData light() => _light;

  static ThemeData dark() => _dark;

  static ThemeData _buildTheme({
    required ColorScheme colors,
    required MasrofyThemeExtension extension,
  }) {
    final text = AppTypography.build(colors);
    const controlShape = RoundedRectangleBorder(
      borderRadius: AppRadii.control,
    );
    InputBorder fieldBorder([BorderSide side = BorderSide.none]) =>
        SoftFieldBorder(borderRadius: AppRadii.control, borderSide: side);

    return ThemeData(
      useMaterial3: true,
      colorScheme: colors,
      visualDensity: VisualDensity.standard,
      extensions: <ThemeExtension<dynamic>>[extension],
      fontFamily: AppTypography.fontFamily,
      fontFamilyFallback: AppTypography.fontFamilyFallback,
      textTheme: text,
      scaffoldBackgroundColor: colors.surface,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: AppElevation.none,
        scrolledUnderElevation: AppElevation.none,
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        titleTextStyle: text.headlineSmall,
      ),
      cardTheme: CardThemeData(
        elevation: AppElevation.none,
        color: extension.elevatedSurface,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.card),
      ),
      dividerTheme: DividerThemeData(
        color: extension.divider,
        space: AppSpacing.lg,
        thickness: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surfaceContainerHigh,
        hintStyle: text.bodyLarge?.copyWith(color: colors.onSurfaceVariant),
        border: fieldBorder(),
        enabledBorder: fieldBorder(),
        disabledBorder: fieldBorder(),
        focusedBorder: fieldBorder(
          BorderSide(color: colors.primary, width: 1.6),
        ),
        errorBorder: fieldBorder(BorderSide(color: colors.error)),
        focusedErrorBorder: fieldBorder(
          BorderSide(color: colors.error, width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          textStyle: text.titleSmall,
          shape: controlShape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          textStyle: text.titleSmall,
          side: BorderSide(color: colors.outlineVariant),
          shape: controlShape,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          textStyle: text.titleSmall,
          shape: controlShape,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: controlShape,
        ),
      ),
      listTileTheme: ListTileThemeData(
        minVerticalPadding: AppSpacing.sm,
        titleTextStyle: text.bodyLarge,
        subtitleTextStyle: text.bodySmall,
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.card),
      ),
      switchTheme: SwitchThemeData(
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.transparent
              : colors.outline,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colors.surfaceContainerHigh,
        selectedColor: colors.primaryContainer,
        side: BorderSide.none,
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.pill),
        labelStyle: text.labelLarge?.copyWith(color: colors.onSurface),
        showCheckmark: false,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          visualDensity: VisualDensity.standard,
          textStyle: WidgetStatePropertyAll(text.labelLarge),
          side: const WidgetStatePropertyAll(BorderSide.none),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? colors.primaryContainer
                : colors.surfaceContainerHigh,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? colors.onPrimaryContainer
                : colors.onSurfaceVariant,
          ),
          shape: const WidgetStatePropertyAll(controlShape),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.brightness == Brightness.light
            ? colors.surfaceContainerLowest
            : colors.surfaceContainer,
        showDragHandle: true,
        dragHandleColor: colors.outlineVariant,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadii.xl),
          ),
        ),
      ),
      // The default header is transparent, which Flutter reads as dark: the
      // status bar icons turned white on the light date range picker.
      datePickerTheme: DatePickerThemeData(
        rangePickerBackgroundColor: colors.surface,
        rangePickerHeaderBackgroundColor: colors.surface,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.brightness == Brightness.light
            ? colors.surfaceContainerLowest
            : colors.surfaceContainerHigh,
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyMedium,
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.sheet),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: colors.brightness == Brightness.light
            ? colors.surfaceContainerLowest
            : colors.surfaceContainerHigh,
        elevation: AppElevation.medium,
        textStyle: text.bodyMedium,
        shape: controlShape,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        elevation: AppElevation.medium,
        focusElevation: AppElevation.medium,
        hoverElevation: AppElevation.medium,
        highlightElevation: AppElevation.low,
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        extendedTextStyle: text.titleSmall,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadii.lg)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        contentTextStyle: text.bodyMedium?.copyWith(
          color: colors.onInverseSurface,
        ),
        shape: controlShape,
      ),
      tabBarTheme: TabBarThemeData(
        labelStyle: text.titleSmall,
        unselectedLabelStyle: text.titleSmall,
        labelColor: colors.primary,
        unselectedLabelColor: colors.onSurfaceVariant,
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.label,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colors.primary,
        linearTrackColor: colors.surfaceContainerHighest,
        borderRadius: AppRadii.pill,
      ),
      navigationBarTheme: NavigationBarThemeData(
        elevation: AppElevation.none,
        height: 72,
        backgroundColor: extension.elevatedSurface,
        indicatorColor: colors.primaryContainer,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? colors.onPrimaryContainer
                : colors.onSurfaceVariant,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => text.labelMedium?.copyWith(
            color: states.contains(WidgetState.selected)
                ? colors.onSurface
                : colors.onSurfaceVariant,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: extension.elevatedSurface,
        indicatorColor: colors.primaryContainer,
        selectedIconTheme: IconThemeData(color: colors.onPrimaryContainer),
        unselectedIconTheme: IconThemeData(color: colors.onSurfaceVariant),
        selectedLabelTextStyle: text.labelMedium?.copyWith(
          color: colors.onSurface,
        ),
        unselectedLabelTextStyle: text.labelMedium,
      ),
    );
  }
}
