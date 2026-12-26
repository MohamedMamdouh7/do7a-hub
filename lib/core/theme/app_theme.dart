import 'package:material_ui/material_ui.dart';

/// The 5 signature themes inspired by Habit360-Personal.
enum AppThemeMode {
  darkBlue,
  dark,
  purple,
  pink,
  light;

  String label(bool isAr) => switch (this) {
        AppThemeMode.darkBlue => isAr ? 'أزرق ليلي' : 'Dark Blue',
        AppThemeMode.dark => isAr ? 'داكن' : 'Dark',
        AppThemeMode.purple => isAr ? 'بنفسجي' : 'Purple',
        AppThemeMode.pink => isAr ? 'وردي ليلي' : 'Pink',
        AppThemeMode.light => isAr ? 'فاتح' : 'Light',
      };

  static AppThemeMode fromKey(String? key) => switch (key) {
        'dark' => AppThemeMode.dark,
        'purple' => AppThemeMode.purple,
        'pink' => AppThemeMode.pink,
        'light' => AppThemeMode.light,
        _ => AppThemeMode.darkBlue,
      };
}

class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.scaffoldBg,
    required this.headerBg,
    required this.cardBg,
    required this.cardElevated,
    required this.navBarBg,
    required this.tealAccent,
    required this.primaryAccent,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.divider,
    required this.danger,
    required this.warning,
    required this.skyTop,
    required this.skyBottom,
    required this.mountainFar,
    required this.mountainNear,
    required this.isLight,
  });

  final Color scaffoldBg;
  final Color headerBg;
  final Color cardBg;
  final Color cardElevated;
  final Color navBarBg;
  final Color tealAccent;
  final Color primaryAccent;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color divider;
  final Color danger;
  final Color warning;
  final Color skyTop;
  final Color skyBottom;
  final Color mountainFar;
  final Color mountainNear;
  final bool isLight;

  static const darkBlue = AppPalette(
    scaffoldBg: Color(0xFF0E1621),
    headerBg: Color(0xFF0B121B),
    cardBg: Color(0xFF182433),
    cardElevated: Color(0xFF202F42),
    navBarBg: Color(0xFF0B121B),
    tealAccent: Color(0xFF00BFA5),
    primaryAccent: Color(0xFF6C72FF),
    textPrimary: Color(0xFFF3F6FA),
    textSecondary: Color(0xFF9FB0C4),
    textMuted: Color(0xFF64778E),
    divider: Color(0xFF223244),
    danger: Color(0xFFFF6B7A),
    warning: Color(0xFFFFC15E),
    skyTop: Color(0xFF060B16),
    skyBottom: Color(0xFF14243A),
    mountainFar: Color(0xFF102033),
    mountainNear: Color(0xFF0E1621),
    isLight: false,
  );

  static const dark = AppPalette(
    scaffoldBg: Color(0xFF0D0D10),
    headerBg: Color(0xFF08080A),
    cardBg: Color(0xFF18181D),
    cardElevated: Color(0xFF222229),
    navBarBg: Color(0xFF0A0A0D),
    tealAccent: Color(0xFF00C4A7),
    primaryAccent: Color(0xFF7B80FF),
    textPrimary: Color(0xFFF5F5F7),
    textSecondary: Color(0xFFA0A0AD),
    textMuted: Color(0xFF686875),
    divider: Color(0xFF26262F),
    danger: Color(0xFFFF6B7A),
    warning: Color(0xFFFFC15E),
    skyTop: Color(0xFF040407),
    skyBottom: Color(0xFF171722),
    mountainFar: Color(0xFF13131A),
    mountainNear: Color(0xFF0D0D10),
    isLight: false,
  );

  static const purple = AppPalette(
    scaffoldBg: Color(0xFF150E24),
    headerBg: Color(0xFF100A1C),
    cardBg: Color(0xFF221838),
    cardElevated: Color(0xFF2D204A),
    navBarBg: Color(0xFF100A1C),
    tealAccent: Color(0xFF1CD6B8),
    primaryAccent: Color(0xFF9B72FF),
    textPrimary: Color(0xFFF6F2FF),
    textSecondary: Color(0xFFB7A8D6),
    textMuted: Color(0xFF7D6B9E),
    divider: Color(0xFF322552),
    danger: Color(0xFFFF6B8B),
    warning: Color(0xFFFFCA68),
    skyTop: Color(0xFF0A0516),
    skyBottom: Color(0xFF261647),
    mountainFar: Color(0xFF1D1236),
    mountainNear: Color(0xFF150E24),
    isLight: false,
  );

  static const pink = AppPalette(
    scaffoldBg: Color(0xFF1D0F18),
    headerBg: Color(0xFF150A11),
    cardBg: Color(0xFF2C1725),
    cardElevated: Color(0xFF3A1F31),
    navBarBg: Color(0xFF150A11),
    tealAccent: Color(0xFF18C9B0),
    primaryAccent: Color(0xFFFF6FA5),
    textPrimary: Color(0xFFFFF2F7),
    textSecondary: Color(0xFFD9B0C2),
    textMuted: Color(0xFF996C80),
    divider: Color(0xFF422337),
    danger: Color(0xFFFF6B7A),
    warning: Color(0xFFFFCA68),
    skyTop: Color(0xFF12060E),
    skyBottom: Color(0xFF38162B),
    mountainFar: Color(0xFF281120),
    mountainNear: Color(0xFF1D0F18),
    isLight: false,
  );

  static const light = AppPalette(
    scaffoldBg: Color(0xFFF3F5F8),
    headerBg: Color(0xFFFFFFFF),
    cardBg: Color(0xFFFFFFFF),
    cardElevated: Color(0xFFECEFF4),
    navBarBg: Color(0xFFFFFFFF),
    tealAccent: Color(0xFF009E88),
    primaryAccent: Color(0xFF555BFF),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF475569),
    textMuted: Color(0xFF8392A5),
    divider: Color(0xFFE2E8F0),
    danger: Color(0xFFE53950),
    warning: Color(0xFFD9820B),
    skyTop: Color(0xFF1E3A5F),
    skyBottom: Color(0xFF3B6E9C),
    mountainFar: Color(0xFF2A5077),
    mountainNear: Color(0xFFF3F5F8),
    isLight: true,
  );

  static AppPalette of(AppThemeMode mode) => switch (mode) {
        AppThemeMode.darkBlue => darkBlue,
        AppThemeMode.dark => dark,
        AppThemeMode.purple => purple,
        AppThemeMode.pink => pink,
        AppThemeMode.light => light,
      };

  @override
  AppPalette copyWith({
    Color? scaffoldBg,
    Color? headerBg,
    Color? cardBg,
    Color? cardElevated,
    Color? navBarBg,
    Color? tealAccent,
    Color? primaryAccent,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? divider,
    Color? danger,
    Color? warning,
    Color? skyTop,
    Color? skyBottom,
    Color? mountainFar,
    Color? mountainNear,
    bool? isLight,
  }) =>
      AppPalette(
        scaffoldBg: scaffoldBg ?? this.scaffoldBg,
        headerBg: headerBg ?? this.headerBg,
        cardBg: cardBg ?? this.cardBg,
        cardElevated: cardElevated ?? this.cardElevated,
        navBarBg: navBarBg ?? this.navBarBg,
        tealAccent: tealAccent ?? this.tealAccent,
        primaryAccent: primaryAccent ?? this.primaryAccent,
        textPrimary: textPrimary ?? this.textPrimary,
        textSecondary: textSecondary ?? this.textSecondary,
        textMuted: textMuted ?? this.textMuted,
        divider: divider ?? this.divider,
        danger: danger ?? this.danger,
        warning: warning ?? this.warning,
        skyTop: skyTop ?? this.skyTop,
        skyBottom: skyBottom ?? this.skyBottom,
        mountainFar: mountainFar ?? this.mountainFar,
        mountainNear: mountainNear ?? this.mountainNear,
        isLight: isLight ?? this.isLight,
      );

  @override
  AppPalette lerp(covariant AppPalette? other, double t) {
    if (other == null) return this;
    return AppPalette(
      scaffoldBg: Color.lerp(scaffoldBg, other.scaffoldBg, t)!,
      headerBg: Color.lerp(headerBg, other.headerBg, t)!,
      cardBg: Color.lerp(cardBg, other.cardBg, t)!,
      cardElevated: Color.lerp(cardElevated, other.cardElevated, t)!,
      navBarBg: Color.lerp(navBarBg, other.navBarBg, t)!,
      tealAccent: Color.lerp(tealAccent, other.tealAccent, t)!,
      primaryAccent: Color.lerp(primaryAccent, other.primaryAccent, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      skyTop: Color.lerp(skyTop, other.skyTop, t)!,
      skyBottom: Color.lerp(skyBottom, other.skyBottom, t)!,
      mountainFar: Color.lerp(mountainFar, other.mountainFar, t)!,
      mountainNear: Color.lerp(mountainNear, other.mountainNear, t)!,
      isLight: t < 0.5 ? isLight : other.isLight,
    );
  }
}

extension AppPaletteContext on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>() ?? AppPalette.darkBlue;
}

ThemeData buildAppTheme(AppThemeMode mode) {
  final p = AppPalette.of(mode);
  final brightness = p.isLight ? Brightness.light : Brightness.dark;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: p.tealAccent,
    onPrimary: p.isLight ? Colors.white : const Color(0xFF04261F),
    secondary: p.primaryAccent,
    onSecondary: Colors.white,
    error: p.danger,
    onError: Colors.white,
    surface: p.cardBg,
    onSurface: p.textPrimary,
    outline: p.divider,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: p.scaffoldBg,
    canvasColor: p.scaffoldBg,
    dividerColor: p.divider,
    appBarTheme: AppBarTheme(
      backgroundColor: p.headerBg,
      foregroundColor: p.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
    ),
    cardTheme: CardThemeData(
      color: p.cardBg,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: p.divider, width: 1),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.cardElevated,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: p.divider),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: p.divider),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: p.tealAccent, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      labelStyle: TextStyle(color: p.textSecondary),
      hintStyle: TextStyle(color: p.textMuted),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: p.tealAccent,
      foregroundColor: p.isLight ? Colors.white : const Color(0xFF04261F),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: p.navBarBg,
      selectedItemColor: p.tealAccent,
      unselectedItemColor: p.textMuted,
      type: BottomNavigationBarType.fixed,
      elevation: 0,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: p.navBarBg,
      indicatorColor: p.tealAccent.withValues(alpha: 0.16),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 11,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? p.tealAccent : p.textMuted,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(color: selected ? p.tealAccent : p.textMuted, size: 22);
      }),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: p.cardElevated,
      contentTextStyle: TextStyle(color: p.textPrimary),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    extensions: [p],
  );
}
