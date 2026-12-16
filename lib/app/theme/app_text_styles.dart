import 'package:material_ui/material_ui.dart';

abstract final class AppTextStyles {
  static const family = 'Inter';
  static const digits = [FontFeature.tabularFigures()];

  static const display = TextStyle(
    fontSize: 36,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: -1,
  );
  static const headline = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 1.3,
    letterSpacing: -0.5,
  );
  static const title = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    height: 1.35,
    letterSpacing: -0.25,
  );
  static const body = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.5,
    letterSpacing: 0,
  );
  static const label = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 1.4,
    letterSpacing: 0,
  );

  static TextTheme forScheme(ColorScheme scheme) =>
      TextTheme(
            displayMedium: display,
            headlineMedium: headline,
            titleLarge: title,
            titleMedium: body.copyWith(fontWeight: FontWeight.w600),
            bodyLarge: body,
            bodyMedium: body,
            labelLarge: body.copyWith(fontWeight: FontWeight.w600),
            labelMedium: label,
          )
          .apply(
            fontFamily: family,
            bodyColor: scheme.onSurface,
            displayColor: scheme.onSurface,
          )
          .copyWith(
            bodySmall: label.copyWith(
              fontFamily: family,
              color: scheme.onSurfaceVariant,
            ),
          );
}
