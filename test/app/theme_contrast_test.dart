import 'package:flutter_test/flutter_test.dart';
import 'package:luxcie/app/theme/app_colors.dart';
import 'package:luxcie/app/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

double _contrast(Color foreground, Color background) {
  final a = foreground.computeLuminance() + 0.05;
  final b = background.computeLuminance() + 0.05;
  return a > b ? a / b : b / a;
}

void main() {
  for (final theme in [AppTheme.light, AppTheme.dark]) {
    final scheme = theme.colorScheme;
    final colors = theme.colors;

    test('${scheme.brightness.name} text and controls meet 4.5:1', () {
      void check(String name, Color foreground, Color background) {
        expect(
          _contrast(foreground, background),
          greaterThanOrEqualTo(4.5),
          reason: name,
        );
      }

      for (final background in [
        scheme.surface,
        theme.scaffoldBackgroundColor,
      ]) {
        check('primary text', scheme.onSurface, background);
        check('secondary text', scheme.onSurfaceVariant, background);
        check('income', colors.income, background);
        check('text button', scheme.primary, background);
        check('error', scheme.error, background);
      }
      check('filled button', scheme.onPrimary, scheme.primary);
      check('selected label', scheme.onSecondaryContainer, theme.accentSoft);
      check('error surface', scheme.onError, scheme.error);
      check('section text', scheme.onSurface, scheme.surfaceTint);
      check('section label', scheme.onSurfaceVariant, scheme.surfaceTint);
    });

    test(
      '${scheme.brightness.name} balance gradient meets both text thresholds',
      () {
        final gradient = colors.balanceGradient;
        expect(gradient.colors, hasLength(2));
        for (var step = 0; step <= 256; step++) {
          final background = Color.lerp(
            gradient.colors.first,
            gradient.colors.last,
            step / 256,
          )!;
          final ratio = _contrast(colors.onBalance, background);
          expect(
            ratio,
            greaterThanOrEqualTo(3.0),
            reason: 'large balance at $step/256',
          );
          expect(
            ratio,
            greaterThanOrEqualTo(4.5),
            reason: 'small label at $step/256',
          );
        }
      },
    );
  }
}
