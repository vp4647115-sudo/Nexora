import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

/// Exact color tokens derived from Nexora-ERP `app/globals.css` and `DESIGN_SYSTEM.md`.
class NexoraTokens {
  NexoraTokens._();

  static const Color primaryBlue = Color(0xFF1D4ED8);
  static const Color primaryButtonBlue = Color(0xFF2055E6);
  static const Color primaryHoverBlue = Color(0xFF173FB0);
  static const Color logoBlue = Color(0xFF204FEC);

  static const Color background = Color(0xFFF6F8FC);
  static const Color card = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE2E8F0);
  static const Color fieldBorder = Color(0xFFCED7E5);
  static const Color fieldBackground = Color(0xFFFAFBFD);

  static const Color textPrimary = Color(0xFF101829);
  static const Color textHeading = Color(0xFF11213C);
  static const Color textMuted = Color(0xFF58677E);
  static const Color textCaption = Color(0xFF718096);
  static const Color navInactive = Color(0xFF44516A);

  static const Color heroBackground = Color(0xFFEAF2FF);
  static const Color heroBorder = Color(0xFFDCE8FC);
  static const Color skyBackground = Color(0xFFC3DCFF);
  static const Color selectedSurface = Color(0xFFEAF1FF);
  static const Color tabsBackground = Color(0xFFE7EDF7);

  // Role & status tones from page.tsx `colors` & `tints`
  static const Color toneBlue = Color(0xFF255BEA);
  static const Color tintBlue = Color(0xFFEAF1FF);

  static const Color tonePurple = Color(0xFF793BE1);
  static const Color tintPurple = Color(0xFFF2EBFF);

  static const Color toneGreen = Color(0xFF07835D);
  static const Color tintGreen = Color(0xFFE2F8EF);
  static const Color presentBg = Color(0xFFD4F6E6);
  static const Color presentText = Color(0xFF01624C);

  static const Color toneAmber = Color(0xFFC36A0A);
  static const Color tintAmber = Color(0xFFFFF3DF);

  static const Color toneRed = Color(0xFFCE4141);
  static const Color tintRed = Color(0xFFFFEBEB);
  static const Color absentBg = Color(0xFFFFE0DF);
  static const Color absentText = Color(0xFFAD2028);
  static const Color errorText = Color(0xFFB91C1C);

  static const Color balanceGradientStart = Color(0xFF143BA9);
  static const Color balanceGradientEnd = Color(0xFF295BEA);
  static const Color toastBackground = Color(0xFF172440);
}

@immutable
class NexoraColors extends ThemeExtension<NexoraColors> {
  const NexoraColors({
    required this.background,
    required this.card,
    required this.border,
    required this.textPrimary,
    required this.textMuted,
    required this.heroBackground,
    required this.heroBorder,
    required this.purple,
    required this.purpleTint,
    required this.green,
    required this.greenTint,
    required this.amber,
    required this.amberTint,
    required this.red,
    required this.redTint,
  });

  final Color background;
  final Color card;
  final Color border;
  final Color textPrimary;
  final Color textMuted;
  final Color heroBackground;
  final Color heroBorder;
  final Color purple;
  final Color purpleTint;
  final Color green;
  final Color greenTint;
  final Color amber;
  final Color amberTint;
  final Color red;
  final Color redTint;

  static const light = NexoraColors(
    background: NexoraTokens.background,
    card: NexoraTokens.card,
    border: NexoraTokens.border,
    textPrimary: NexoraTokens.textPrimary,
    textMuted: NexoraTokens.textMuted,
    heroBackground: NexoraTokens.heroBackground,
    heroBorder: NexoraTokens.heroBorder,
    purple: NexoraTokens.tonePurple,
    purpleTint: NexoraTokens.tintPurple,
    green: NexoraTokens.toneGreen,
    greenTint: NexoraTokens.tintGreen,
    amber: NexoraTokens.toneAmber,
    amberTint: NexoraTokens.tintAmber,
    red: NexoraTokens.toneRed,
    redTint: NexoraTokens.tintRed,
  );

  static Color toneColor(int index) {
    const list = [
      NexoraTokens.toneBlue,
      NexoraTokens.tonePurple,
      NexoraTokens.toneGreen,
      NexoraTokens.toneAmber,
      NexoraTokens.toneRed,
    ];
    return list[index % list.length];
  }

  static Color tintColor(int index) {
    const list = [
      NexoraTokens.tintBlue,
      NexoraTokens.tintPurple,
      NexoraTokens.tintGreen,
      NexoraTokens.tintAmber,
      NexoraTokens.tintRed,
    ];
    return list[index % list.length];
  }

  @override
  NexoraColors copyWith({
    Color? background,
    Color? card,
    Color? border,
    Color? textPrimary,
    Color? textMuted,
    Color? heroBackground,
    Color? heroBorder,
    Color? purple,
    Color? purpleTint,
    Color? green,
    Color? greenTint,
    Color? amber,
    Color? amberTint,
    Color? red,
    Color? redTint,
  }) {
    return NexoraColors(
      background: background ?? this.background,
      card: card ?? this.card,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textMuted: textMuted ?? this.textMuted,
      heroBackground: heroBackground ?? this.heroBackground,
      heroBorder: heroBorder ?? this.heroBorder,
      purple: purple ?? this.purple,
      purpleTint: purpleTint ?? this.purpleTint,
      green: green ?? this.green,
      greenTint: greenTint ?? this.greenTint,
      amber: amber ?? this.amber,
      amberTint: amberTint ?? this.amberTint,
      red: red ?? this.red,
      redTint: redTint ?? this.redTint,
    );
  }

  @override
  NexoraColors lerp(ThemeExtension<NexoraColors>? other, double t) {
    if (other is! NexoraColors) return this;
    return NexoraColors(
      background: Color.lerp(background, other.background, t)!,
      card: Color.lerp(card, other.card, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      heroBackground: Color.lerp(heroBackground, other.heroBackground, t)!,
      heroBorder: Color.lerp(heroBorder, other.heroBorder, t)!,
      purple: Color.lerp(purple, other.purple, t)!,
      purpleTint: Color.lerp(purpleTint, other.purpleTint, t)!,
      green: Color.lerp(green, other.green, t)!,
      greenTint: Color.lerp(greenTint, other.greenTint, t)!,
      amber: Color.lerp(amber, other.amber, t)!,
      amberTint: Color.lerp(amberTint, other.amberTint, t)!,
      red: Color.lerp(red, other.red, t)!,
      redTint: Color.lerp(redTint, other.redTint, t)!,
    );
  }
}

ThemeData buildNexoraTheme() {
  final interFamily = GoogleFonts.inter().fontFamily;
  final baseText = ThemeData.light().textTheme;
  return ThemeData(
    useMaterial3: true,
    fontFamily: interFamily,
    scaffoldBackgroundColor: NexoraTokens.background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: NexoraTokens.primaryBlue,
      primary: NexoraTokens.primaryBlue,
      surface: NexoraTokens.card,
      error: NexoraTokens.errorText,
    ),
    textTheme: baseText.copyWith(
      headlineLarge: baseText.headlineLarge?.copyWith(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.9,
        color: NexoraTokens.textHeading,
      ),
      headlineMedium: baseText.headlineMedium?.copyWith(
        fontSize: 23,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.7,
        color: NexoraTokens.textHeading,
      ),
      titleLarge: baseText.titleLarge?.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        color: NexoraTokens.textPrimary,
      ),
      titleMedium: baseText.titleMedium?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: NexoraTokens.textPrimary,
      ),
      bodyMedium: baseText.bodyMedium?.copyWith(
        fontSize: 14,
        color: NexoraTokens.textPrimary,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      bodySmall: baseText.bodySmall?.copyWith(
        fontSize: 12.5,
        color: NexoraTokens.textMuted,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: NexoraTokens.card,
      foregroundColor: NexoraTokens.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: Border(bottom: BorderSide(color: NexoraTokens.border)),
    ),
    cardTheme: CardThemeData(
      color: NexoraTokens.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(13),
        side: const BorderSide(color: NexoraTokens.border),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: NexoraTokens.fieldBackground,
      constraints: const BoxConstraints(minHeight: 54),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: NexoraTokens.fieldBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: NexoraTokens.fieldBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: NexoraTokens.primaryBlue,
          width: 1.8,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: NexoraTokens.errorText),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: NexoraTokens.primaryButtonBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size(0, 54),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: NexoraTokens.textPrimary,
        backgroundColor: Colors.white,
        minimumSize: const Size(0, 54),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        side: const BorderSide(color: NexoraTokens.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: NexoraTokens.border,
      thickness: 1,
      space: 1,
    ),
    extensions: const [NexoraColors.light],
  );
}
