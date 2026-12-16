import 'package:luxcie/app/theme/app_colors.dart';
import 'package:luxcie/app/theme/app_radius.dart';
import 'package:luxcie/app/theme/app_spacing.dart';
import 'package:luxcie/app/theme/app_text_styles.dart';
import 'package:material_ui/material_ui.dart';

abstract final class AppTheme {
  static final light = _build(AppColors.lightScheme, AppColors.light);
  static final dark = _build(AppColors.darkScheme, AppColors.dark);
  static const motion = Duration(milliseconds: 200);

  static ThemeData _build(ColorScheme scheme, AppColors colors) {
    final typography = AppTextStyles.forScheme(scheme);
    final background = scheme.surfaceContainerLowest;
    const control = RoundedRectangleBorder(borderRadius: AppRadius.control);
    const target = Size(48, 48);
    final border = OutlineInputBorder(
      borderRadius: AppRadius.control,
      borderSide: BorderSide(color: scheme.outline),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      extensions: [colors],
      fontFamily: AppTextStyles.family,
      textTheme: typography,
      scaffoldBackgroundColor: background,
      appBarTheme: AppBarThemeData(
        backgroundColor: background,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: typography.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        margin: EdgeInsets.zero,
        elevation: 0,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.card),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        elevation: 0,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.sheet),
      ),
      chipTheme: ChipThemeData(
        shape: AppRadius.pill,
        selectedColor: scheme.secondaryContainer,
        side: BorderSide(color: scheme.outline),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: target,
          shape: control,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(minimumSize: target, shape: control),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: scheme.surface,
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
        hintStyle: typography.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        contentPadding: const EdgeInsets.all(AppSpacing.md),
      ),
    );
  }
}
