import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Token dari file FigCraft "Senada Studio Final" (koleksi Warna, Ukuran,
/// Tipografi). Ubah nilainya di sini, jangan tulis angka warna di widget.
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.surface,
    required this.border,
    required this.borderStrong,
    required this.accent,
    required this.accentSubtle,
    required this.accentText,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.success,
    required this.error,
    required this.disabled,
    required this.textDisabled,
    required this.overlay,
  });

  static const light = AppColors(
    background: Color(0xFFFFFFFF),
    surface: Color(0xFFF4F4F5),
    border: Color(0xFFE4E4E7),
    borderStrong: Color(0xFFD4D4D8),
    accent: Color(0xFFB4553A),
    accentSubtle: Color(0xFFFDF2EF),
    accentText: Color(0xFF9A462F),
    textPrimary: Color(0xFF18181B),
    textSecondary: Color(0xFF52525B),
    textMuted: Color(0xFFA1A1AA),
    success: Color(0xFF15803D),
    error: Color(0xFFB91C1C),
    disabled: Color(0xFFE4E4E7),
    textDisabled: Color(0xFF6B6B74),
    overlay: Color(0x9918181B),
  );

  static const dark = AppColors(
    background: Color(0xFF101012),
    surface: Color(0xFF1F1F23),
    border: Color(0xFF2E2E33),
    borderStrong: Color(0xFF46464D),
    accent: Color(0xFFE08A6E),
    accentSubtle: Color(0xFF3A211A),
    accentText: Color(0xFFE08A6E),
    textPrimary: Color(0xFFF4F4F5),
    textSecondary: Color(0xFFA1A1AA),
    textMuted: Color(0xFF8A8A93),
    success: Color(0xFF4CC07A),
    error: Color(0xFFF28B82),
    disabled: Color(0xFF2E2E33),
    textDisabled: Color(0xFF8A8A93),
    overlay: Color(0xB8101012),
  );

  /// Di atas foto: tetap sama di mode terang dan gelap.
  static const alwaysDark = Color(0xFF18181B);
  static const alwaysLight = Color(0xFFFFFFFF);
  static const overlayPhoto = Color(0xC718181B);

  /// Latar halaman masuk panel, yang cuma punya versi terang.
  static const authBackground = Color(0xFFF8F9FA);

  final Color background;
  final Color surface;
  final Color border;
  final Color borderStrong;
  final Color accent;
  final Color accentSubtle;
  final Color accentText;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color success;
  final Color error;
  final Color disabled;
  final Color textDisabled;
  final Color overlay;

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

extension AppColorsContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}

abstract final class AppSpace {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;

  /// Jarak kiri-kanan layar.
  static const double screen = 20;
  static const double xl = 24;
  static const double xxl = 32;
}

abstract final class AppRadius {
  static const double tag = 12;
  static const double field = 16;
  static const double pin = 16;
  static const double card = 20;
  static const double control = 24;
  static const double sheet = 28;
  static const double full = 999;
}

/// Gaya teks tanpa warna; warnanya dipasang lewat `copyWith`.
abstract final class AppText {
  static final display = _style(28, 34, FontWeight.w600);
  static final title = _style(20, 28, FontWeight.w600);
  static final subtitle = _style(16, 24, FontWeight.w600);
  static final body = _style(16, 24, FontWeight.w400);
  static final label = _style(15, 20, FontWeight.w600);
  static final caption = _style(13, 18, FontWeight.w400);

  /// Teks panel admin.
  static final table = _style(14, 20, FontWeight.w400);
  static final tableStrong = _style(14, 20, FontWeight.w600);

  static TextStyle _style(double size, double line, FontWeight weight) =>
      GoogleFonts.figtree(
        fontSize: size,
        height: line / size,
        fontWeight: weight,
        letterSpacing: 0,
      ).copyWith(leadingDistribution: TextLeadingDistribution.even);
}

abstract final class AppTheme {
  static final light = _build(Brightness.light, AppColors.light);
  static final dark = _build(Brightness.dark, AppColors.dark);

  static ThemeData _build(Brightness brightness, AppColors colors) {
    return ThemeData(
      brightness: brightness,
      colorScheme: ColorScheme.fromSeed(
        seedColor: colors.accent,
        brightness: brightness,
        primary: colors.accent,
        surface: colors.background,
        onSurface: colors.textPrimary,
      ),
      scaffoldBackgroundColor: colors.background,
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.light.accent,
        contentTextStyle: AppText.caption.copyWith(
          color: AppColors.alwaysLight,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: colors.border,
        space: 1,
        thickness: 1,
      ),
      extensions: [colors],
    );
  }
}
