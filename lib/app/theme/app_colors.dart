import 'package:material_ui/material_ui.dart';

/// Material colors live in ColorScheme. These are Luxcie's additional roles.
@immutable
final class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.primaryDeep,
    required this.accent,
    required this.income,
    required this.incomeIndicator,
    required this.expense,
    required this.warning,
    required this.balanceStart,
    required this.balanceEnd,
  });

  static const lightScheme = ColorScheme.light(
    primary: Color(0xFF2563EB),
    onPrimary: Colors.white,
    secondary: Color(0xFF2563EB),
    onSecondary: Colors.white,
    secondaryContainer: Color(0xFFE0F2FE),
    onSecondaryContainer: Color(0xFF0F172A),
    surface: Colors.white,
    surfaceContainerLowest: Color(0xFFF8FAFC),
    surfaceTint: Color(0xFFEFF6FF),
    onSurface: Color(0xFF0F172A),
    onSurfaceVariant: Color(0xFF475569),
    outline: Color(0xFFE2E8F0),
    error: Color(0xFFDC2626),
    onError: Colors.white,
  );
  static const darkScheme = ColorScheme.dark(
    primary: Color(0xFF60A5FA),
    onPrimary: Color(0xFF0B1220),
    secondary: Color(0xFF60A5FA),
    onSecondary: Color(0xFF0B1220),
    secondaryContainer: Color(0xFF12304F),
    onSecondaryContainer: Color(0xFFE2E8F0),
    surface: Color(0xFF111A2E),
    surfaceContainerLowest: Color(0xFF0B1220),
    surfaceTint: Color(0xFF16233D),
    onSurface: Color(0xFFE2E8F0),
    onSurfaceVariant: Color(0xFF94A3B8),
    outline: Color(0xFF23324D),
    error: Color(0xFFF87171),
    onError: Color(0xFF0B1220),
  );

  static const light = AppColors(
    primaryDeep: Color(0xFF1D4ED8),
    accent: Color(0xFF38BDF8),
    income: Color(0xFF0F766E),
    incomeIndicator: Color(0xFF0D9488),
    expense: Color(0xFFE11D48),
    warning: Color(0xFFD97706),
    balanceStart: Color(0xFF1D4ED8),
    balanceEnd: Color(0xFF0378AF),
  );

  static const dark = AppColors(
    primaryDeep: Color(0xFF3B82F6),
    accent: Color(0xFF7DD3FC),
    income: Color(0xFF2DD4BF),
    incomeIndicator: Color(0xFF2DD4BF),
    expense: Color(0xFFFB7185),
    warning: Color(0xFFFBBF24),
    balanceStart: Color(0xFF1E40AF),
    balanceEnd: Color(0xFF036992),
  );

  final Color primaryDeep;
  final Color accent;
  final Color income;
  final Color incomeIndicator;
  final Color expense;
  final Color warning;
  final Color balanceStart;
  final Color balanceEnd;
  Color get onBalance => Colors.white;

  LinearGradient get balanceGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [balanceStart, balanceEnd],
  );

  @override
  AppColors copyWith({
    Color? primaryDeep,
    Color? accent,
    Color? income,
    Color? incomeIndicator,
    Color? expense,
    Color? warning,
    Color? balanceStart,
    Color? balanceEnd,
  }) => AppColors(
    primaryDeep: primaryDeep ?? this.primaryDeep,
    accent: accent ?? this.accent,
    income: income ?? this.income,
    incomeIndicator: incomeIndicator ?? this.incomeIndicator,
    expense: expense ?? this.expense,
    warning: warning ?? this.warning,
    balanceStart: balanceStart ?? this.balanceStart,
    balanceEnd: balanceEnd ?? this.balanceEnd,
  );

  @override
  AppColors lerp(covariant AppColors? other, double t) {
    if (other == null) return this;
    return AppColors(
      primaryDeep: Color.lerp(primaryDeep, other.primaryDeep, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      income: Color.lerp(income, other.income, t)!,
      incomeIndicator: Color.lerp(incomeIndicator, other.incomeIndicator, t)!,
      expense: Color.lerp(expense, other.expense, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      balanceStart: Color.lerp(balanceStart, other.balanceStart, t)!,
      balanceEnd: Color.lerp(balanceEnd, other.balanceEnd, t)!,
    );
  }
}

extension LuxcieTheme on ThemeData {
  AppColors get colors => extension<AppColors>()!;
  Color get accentSoft => colorScheme.secondaryContainer;
}
