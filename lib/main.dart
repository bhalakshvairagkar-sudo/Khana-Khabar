// =============================================================================
// Khana Khabar (खाना खबर) — Build with Gemini Hackathon · v3.1 "Street Poster"
// Flutter app: Supabase backend + Gemini AI + Speech-to-Text
//
// CORE & NEW FEATURES (v3.1):
//   • Preserves 100% of v3 "Street Poster" visual identity, 360° Vendor Card
//     Studio, Sketched Street-Food Background, PixelEmoji sprites, Menu CRUD,
//     Cost-per-Plate calculator, Customer Discovery, Ratings & Grounded Assistant.
//   • Feature 1 — Complete Bolke Hisaab (FREE voice-first & text bookkeeping):
//     - Microphone speech-to-text (Hindi hi_IN, English en_IN, Marathi mr_IN)
//     - Gemini structured extraction + strict schema validation & ambiguity flags
//     - Editable review cards, original transcript preservation, explicit confirm
//     - Full 14-day filterable confirmed sales/expense ledger
//   • Feature 2 — AI Business Advisor (Raju-Style Easy Guidance):
//     - Strictly isolated to the authenticated vendor's real records
//     - Deterministic metrics calculated in code first, then compact structured
//       context sent to Gemini
//     - Easy, everyday Hindi/Hinglish/English language with an illustrative story
//       example of "Raju bhaiya", clearly separating Measured Facts, Action
//       Steps, Illustrative Raju Example, and Data Freshness
//   • Feature 3 — Tomorrow's Demand Predictor:
//     - Transparent statistical weighted-weekday baseline (NOT an LLM guess)
//     - Handles missing days honestly, displays confidence & low-data warnings,
//       modelVersion, and clearly labelled demo sample history preview
//     - Gemini explains the forecast in plain language without altering numbers
// =============================================================================

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

// -----------------------------------------------------------------------------
// CONFIG — Supabase & Gemini Key / Proxy Integration
// -----------------------------------------------------------------------------

const String supabaseUrl = 'https://yuahmobqdamozisiwfqv.supabase.co';
const String supabaseAnonKey = 'sb_publishable_jwMRYUmBdt1YmOcy9TvIDw_q6c8MdeK';

// Pass a key at build/run time via:
//   flutter run --dart-define=GEMINI_API_KEY=AIza...
// Or deploy a server proxy (recommended for production) via:
//   flutter run --dart-define=GEMINI_PROXY_URL=https://<project>.supabase.co/functions/v1/gemini-proxy
// You can also enter a session key in Settings -> AI Connection for local demos.
const String _envGeminiApiKey = String.fromEnvironment(
  'GEMINI_API_KEY',
  defaultValue: '',
);
const String _envGeminiProxyUrl = String.fromEnvironment(
  'GEMINI_PROXY_URL',
  defaultValue: '',
);

final ValueNotifier<String> runtimeGeminiKeyNotifier = ValueNotifier<String>(
  _envGeminiApiKey,
);
final ValueNotifier<String> runtimeGeminiProxyNotifier = ValueNotifier<String>(
  _envGeminiProxyUrl,
);

// Demo-only premium entitlement state (server-side check required in prod).
final ValueNotifier<bool> demoPremiumUnlockedNotifier = ValueNotifier<bool>(
  true,
);

const List<String> _geminiFallbackModels = [
  'gemini-flash-latest',
  'gemini-3.8-flash',
  'gemini-3.5-flash-lite',
];

Uri _geminiUriFor(String model) => Uri.parse(
  'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent',
);

// -----------------------------------------------------------------------------
// ENTRY POINT
// -----------------------------------------------------------------------------

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseAnonKey);
  runApp(const KhanaKhabarApp());
}

SupabaseClient get supabase => Supabase.instance.client;

// -----------------------------------------------------------------------------
// BRAND — Exact Pitch-Deck Palette, Poster Typography & Logo
// -----------------------------------------------------------------------------

class AppColors {
  AppColors._();

  static const masalaRed = Color(0xFFE42320); // dominant hunger red
  static const deepMasala = Color(0xFFB81A17); // pressed / deep red
  static const haldi = Color(0xFFFFC23D); // haldi amber / highlights
  static const pudina = Color(0xFF1F9D63); // pudina green / open / profit
  static const chai = Color(0xFF8C7F6E); // chai taupe / muted text
  static const creamLight = Color(0xFFFBF6EC); // pitch-deck cream canvas
  static const creamCard = Color(0xFFF7EEDC); // warm poster card paper
  static const inkDark = Color(0xFF151515); // bold comic/poster ink
  static const charcoal = Color(0xFF232220); // dark-mode surface
  static const neelBlue = Color(0xFF2E6F9E); // accent blue
  static const geminiCyan = Color(0xFF38BDF8); // PPT Gemini sparkle accent
  static const geminiViolet = Color(0xFFA855F7); // PPT Gemini sparkle prism

  static const List<AccentPreset> accentPresets = [
    AccentPreset('E42320', 'Masala Red', 'मसाला लाल', 'B81A17'),
    AccentPreset('FFC23D', 'Haldi Gold', 'हल्दी गोल्ड', 'D98A00'),
    AccentPreset('1F9D63', 'Pudina Green', 'पुदीना हरा', '11663F'),
    AccentPreset('151515', 'Ink Poster', 'स्याही काला', '3A3530'),
    AccentPreset('8C7F6E', 'Cutting Chai', 'कटिंग चाय', '594E41'),
    AccentPreset('2E6F9E', 'Neel Metro', 'नील मेट्रो', '1B4666'),
    AccentPreset('D94E1F', 'Tandoor Orange', 'तंदूर नारंगी', '912B09'),
    AccentPreset('7C2D6B', 'Jamun Berry', 'जामुन बैंगनी', '4A1540'),
  ];
}

class AccentPreset {
  final String hex;
  final String labelEn;
  final String labelHi;
  final String secondaryHex;
  const AccentPreset(this.hex, this.labelEn, this.labelHi, this.secondaryHex);
}

class AppTypography {
  AppTypography._();

  static TextStyle wordmark({
    double size = 34,
    Color color = AppColors.creamLight,
  }) =>
      GoogleFonts.shrikhand(
        fontSize: size,
        color: color,
        letterSpacing: 0.4,
        height: 1.0,
      );

  static TextStyle posterHeading({
    double size = 20,
    Color? color,
    FontWeight weight = FontWeight.w800,
    double letterSpacing = -0.3,
  }) =>
      GoogleFonts.spaceGrotesk(
        fontSize: size,
        fontWeight: weight,
        color: color,
        letterSpacing: letterSpacing,
      );

  static TextStyle mono({
    double size = 12,
    Color? color,
    FontWeight weight = FontWeight.w700,
  }) =>
      GoogleFonts.spaceMono(
        fontSize: size,
        fontWeight: weight,
        color: color,
      );

  static TextStyle hindi({
    double size = 14,
    Color? color,
    FontWeight weight = FontWeight.w700,
  }) =>
      GoogleFonts.notoSansDevanagari(
        fontSize: size,
        fontWeight: weight,
        color: color,
      );

  static TextStyle pixel({
    double size = 9,
    Color? color,
  }) =>
      GoogleFonts.pressStart2p(
        fontSize: size,
        color: color,
        height: 1.3,
      );
}

Color colorFromHex(String? hex, {Color fallback = AppColors.masalaRed}) {
  if (hex == null || hex.isEmpty) return fallback;
  var h = hex.replaceAll('#', '').trim();
  if (h.length == 6) h = 'FF$h';
  final v = int.tryParse(h, radix: 16);
  if (v == null) return fallback;
  return Color(v);
}

Color contrastInkOn(Color bg) {
  return bg.computeLuminance() > 0.56 ? AppColors.inkDark : AppColors.creamLight;
}

ThemeData buildAppTheme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final bg = isDark ? AppColors.inkDark : AppColors.creamLight;
  final cardBg = isDark ? AppColors.charcoal : Colors.white;
  final ink = isDark ? AppColors.creamLight : AppColors.inkDark;

  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.masalaRed,
    brightness: brightness,
    primary: AppColors.masalaRed,
    secondary: AppColors.haldi,
    tertiary: AppColors.pudina,
    surface: isDark ? AppColors.charcoal : AppColors.creamCard,
  );

  final baseText = GoogleFonts.plusJakartaSansTextTheme(
    ThemeData(brightness: brightness).textTheme,
  ).apply(bodyColor: ink, displayColor: ink);

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: bg,
    textTheme: baseText.copyWith(
      headlineMedium: AppTypography.posterHeading(size: 26, color: ink),
      headlineSmall: AppTypography.posterHeading(size: 22, color: ink),
      titleLarge: AppTypography.posterHeading(size: 19, color: ink),
      titleMedium: AppTypography.posterHeading(size: 16, color: ink),
      labelLarge: AppTypography.posterHeading(size: 14, color: ink),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: isDark ? AppColors.charcoal : AppColors.creamLight,
      foregroundColor: ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: AppTypography.posterHeading(
        size: 19,
        color: ink,
        weight: FontWeight.w800,
      ),
    ),
    cardTheme: CardThemeData(
      color: cardBg,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: isDark
              ? AppColors.creamLight.withValues(alpha: 0.16)
              : AppColors.inkDark,
          width: 1.6,
        ),
      ),
      margin: const EdgeInsets.only(bottom: 10),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.masalaRed,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: isDark ? Colors.white24 : AppColors.inkDark,
            width: 1.5,
          ),
        ),
        textStyle: AppTypography.posterHeading(size: 14, color: Colors.white),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: isDark ? AppColors.haldi : AppColors.inkDark,
        backgroundColor: isDark ? AppColors.charcoal : AppColors.creamCard,
        side: BorderSide(
          color: isDark ? AppColors.haldi : AppColors.inkDark,
          width: 1.6,
        ),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: AppTypography.posterHeading(size: 14),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: isDark ? AppColors.charcoal : Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: isDark ? Colors.white24 : AppColors.inkDark,
          width: 1.5,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: isDark
              ? Colors.white24
              : AppColors.inkDark.withValues(alpha: 0.55),
          width: 1.4,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.masalaRed, width: 2),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: isDark ? AppColors.charcoal : AppColors.creamCard,
      indicatorColor: AppColors.masalaRed,
      iconTheme: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return const IconThemeData(color: Colors.white);
        }
        return IconThemeData(color: isDark ? Colors.white70 : AppColors.inkDark);
      }),
      labelTextStyle: WidgetStateProperty.all(
        AppTypography.posterHeading(size: 11, color: ink),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.inkDark,
      contentTextStyle: AppTypography.posterHeading(
        size: 13,
        color: AppColors.creamLight,
        weight: FontWeight.w600,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}

final ValueNotifier<ThemeMode> themeModeNotifier = ValueNotifier<ThemeMode>(
  ThemeMode.light,
);

// -----------------------------------------------------------------------------
// NEO-BRUTALIST POSTER CONTAINERS, MARQUEE & GEMINI SPARKLE
// -----------------------------------------------------------------------------

class PosterBox extends StatelessWidget {
  final Widget child;
  final Color? color;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double shadowOffset;
  final Color? borderColor;

  const PosterBox({
    super.key,
    required this.child,
    this.color,
    this.padding = const EdgeInsets.all(14),
    this.radius = 18,
    this.shadowOffset = 4,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = color ?? (isDark ? AppColors.charcoal : Colors.white);
    final border = borderColor ??
        (isDark ? AppColors.creamLight.withValues(alpha: 0.25) : AppColors.inkDark);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: border, width: 1.8),
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black54 : AppColors.inkDark,
            offset: Offset(shadowOffset, shadowOffset),
            blurRadius: 0,
          ),
        ],
      ),
      child: child,
    );
  }
}

class PptMarqueeTicker extends StatefulWidget {
  final String text;
  final Color backgroundColor;
  final Color textColor;
  const PptMarqueeTicker({
    super.key,
    this.text =
    'GEMINI KHATA  ✦  LIVE MENUS  ✦  DAILY RATINGS  ✦  COST PER PLATE  ✦  HINDI + ENGLISH  ✦  THELA  ✦  CART  ✦  STALL  ✦  CUSTOMER  ✦  ',
    this.backgroundColor = AppColors.inkDark,
    this.textColor = AppColors.creamLight,
  });

  @override
  State<PptMarqueeTicker> createState() => _PptMarqueeTickerState();
}

class _PptMarqueeTickerState extends State<PptMarqueeTicker>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 18),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 30,
      width: double.infinity,
      decoration: BoxDecoration(
        color: widget.backgroundColor,
        border: const Border.symmetric(
          horizontal: BorderSide(color: AppColors.inkDark, width: 1.5),
        ),
      ),
      clipBehavior: Clip.hardEdge,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          return FractionalTranslation(
            translation: Offset(-_c.value, 0),
            child: OverflowBox(
              maxWidth: double.infinity,
              alignment: Alignment.centerLeft,
              child: Row(
                children: [
                  Text(
                    widget.text,
                    style: AppTypography.mono(
                      size: 11,
                      color: widget.textColor,
                      weight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    widget.text,
                    style: AppTypography.mono(
                      size: 11,
                      color: widget.textColor,
                      weight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class GeminiSparkle extends StatefulWidget {
  final double size;
  final bool animate;
  const GeminiSparkle({super.key, this.size = 20, this.animate = true});

  @override
  State<GeminiSparkle> createState() => _GeminiSparkleState();
}

class _GeminiSparkleState extends State<GeminiSparkle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );

  @override
  void initState() {
    super.initState();
    if (widget.animate) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final scale = widget.animate
            ? 0.92 + 0.1 * math.sin(_c.value * math.pi * 2)
            : 1.0;
        return Transform.scale(
          scale: scale,
          child: SizedBox(
            width: widget.size,
            height: widget.size,
            child: CustomPaint(painter: _GeminiSparklePainter(_c.value)),
          ),
        );
      },
    );
  }
}

class _GeminiSparklePainter extends CustomPainter {
  final double phase;
  _GeminiSparklePainter(this.phase);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final path = Path()
      ..moveTo(cx, 0)
      ..quadraticBezierTo(cx, cy, size.width, cy)
      ..quadraticBezierTo(cx, cy, cx, size.height)
      ..quadraticBezierTo(cx, cy, 0, cy)
      ..quadraticBezierTo(cx, cy, cx, 0)
      ..close();

    final rect = Offset.zero & size;
    final shift = math.sin(phase * math.pi * 2) * 0.4;
    final shader = LinearGradient(
      begin: Alignment(-1 + shift, -1),
      end: Alignment(1, 1 - shift),
      colors: const [
        AppColors.geminiCyan,
        AppColors.haldi,
        AppColors.masalaRed,
        AppColors.inkDark,
      ],
    ).createShader(rect);

    canvas.drawPath(path, Paint()..shader = shader);
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.inkDark.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.05,
    );
  }

  @override
  bool shouldRepaint(covariant _GeminiSparklePainter oldDelegate) =>
      oldDelegate.phase != phase;
}

class KhanaKhabarMark extends StatelessWidget {
  final double size;
  final Color? primaryColor;
  const KhanaKhabarMark({super.key, this.size = 54, this.primaryColor});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _LogoMarkPainter(primaryColor ?? AppColors.masalaRed),
      ),
    );
  }
}

class _LogoMarkPainter extends CustomPainter {
  final Color red;
  _LogoMarkPainter(this.red);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final ink = Paint()
      ..color = AppColors.inkDark
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.5, w * 0.045)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final badgeCenter = Offset(w * 0.5, h * 0.52);
    canvas.drawCircle(
      badgeCenter,
      w * 0.43,
      Paint()..color = AppColors.haldi,
    );
    canvas.drawCircle(badgeCenter, w * 0.43, ink);

    final bowlTop = h * 0.48;
    final bowlPath = Path()
      ..moveTo(w * 0.22, bowlTop)
      ..lineTo(w * 0.78, bowlTop)
      ..quadraticBezierTo(w * 0.74, h * 0.76, w * 0.50, h * 0.77)
      ..quadraticBezierTo(w * 0.26, h * 0.76, w * 0.22, bowlTop)
      ..close();
    canvas.drawPath(bowlPath, Paint()..color = red);
    canvas.drawPath(bowlPath, ink);

    final rimRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.19, bowlTop - h * 0.05, w * 0.62, h * 0.075),
      Radius.circular(w * 0.04),
    );
    canvas.drawRRect(rimRect, Paint()..color = AppColors.creamLight);
    canvas.drawRRect(rimRect, ink);

    final wheelCenter = Offset(w * 0.5, h * 0.84);
    canvas.drawCircle(wheelCenter, w * 0.09, Paint()..color = AppColors.creamLight);
    canvas.drawCircle(wheelCenter, w * 0.09, ink);
    canvas.drawCircle(wheelCenter, w * 0.025, Paint()..color = AppColors.inkDark);

    final steamPaint = Paint()
      ..color = AppColors.inkDark
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.2, w * 0.032)
      ..strokeCap = StrokeCap.round;
    final s1 = Path()
      ..moveTo(w * 0.34, h * 0.39)
      ..cubicTo(w * 0.28, h * 0.30, w * 0.39, h * 0.25, w * 0.34, h * 0.16);
    final s2 = Path()
      ..moveTo(w * 0.66, h * 0.39)
      ..cubicTo(w * 0.72, h * 0.30, w * 0.61, h * 0.25, w * 0.66, h * 0.16);
    canvas.drawPath(s1, steamPaint);
    canvas.drawPath(s2, steamPaint);

    final leaf = Path()
      ..moveTo(w * 0.68, bowlTop - h * 0.05)
      ..quadraticBezierTo(w * 0.82, bowlTop - h * 0.17, w * 0.85, bowlTop - h * 0.03)
      ..quadraticBezierTo(w * 0.76, bowlTop + h * 0.01, w * 0.68, bowlTop - h * 0.05);
    canvas.drawPath(leaf, Paint()..color = AppColors.pudina);
    canvas.drawPath(leaf, ink);

    final sx = w * 0.50;
    final sy = h * 0.22;
    final sr = w * 0.13;
    final star = Path()
      ..moveTo(sx, sy - sr)
      ..quadraticBezierTo(sx, sy, sx + sr, sy)
      ..quadraticBezierTo(sx, sy, sx, sy + sr)
      ..quadraticBezierTo(sx, sy, sx - sr, sy)
      ..quadraticBezierTo(sx, sy, sx, sy - sr)
      ..close();
    canvas.drawPath(
      star,
      Paint()
        ..shader = const LinearGradient(
          colors: [AppColors.geminiCyan, AppColors.masalaRed, AppColors.inkDark],
        ).createShader(Rect.fromCircle(center: Offset(sx, sy), radius: sr)),
    );
    canvas.drawPath(star, ink..strokeWidth = math.max(1.0, w * 0.025));
  }

  @override
  bool shouldRepaint(covariant _LogoMarkPainter oldDelegate) =>
      oldDelegate.red != red;
}

class KhanaKhabarLogo extends StatelessWidget {
  final bool compact;
  const KhanaKhabarLogo({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (compact) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const KhanaKhabarMark(size: 32),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'khana khabar',
                style: AppTypography.wordmark(
                  size: 17,
                  color: isDark ? AppColors.creamLight : AppColors.inkDark,
                ),
              ),
              Text(
                'खाना खबर · हिंदी + EN',
                style: AppTypography.hindi(
                  size: 9,
                  color: AppColors.masalaRed,
                ),
              ),
            ],
          ),
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const KhanaKhabarMark(size: 82),
        const SizedBox(height: 12),
        PosterBox(
          color: AppColors.masalaRed,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          radius: 18,
          shadowOffset: 5,
          child: Column(
            children: [
              Text(
                'khana khabar',
                style: AppTypography.wordmark(
                  size: 30,
                  color: AppColors.creamLight,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'STREET FOOD. REAL NUMBERS. REAL MOOD.',
                    style: AppTypography.mono(
                      size: 8.5,
                      color: AppColors.haldi,
                      weight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'खाना खबर · हिंदी + English',
              style: AppTypography.hindi(
                size: 13,
                color: isDark ? AppColors.creamLight : AppColors.inkDark,
              ),
            ),
            const SizedBox(width: 8),
            const GeminiSparkle(size: 16),
          ],
        ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// PIXELATED EMOJIS IN THE EXACT PPT PALETTE
// -----------------------------------------------------------------------------

enum PixelSprite {
  thela,
  samosa,
  chai,
  misal,
  vadapav,
  chili,
  star,
  fire,
  sparkle,
  rupee,
  trophy,
  heart,
}

extension PixelSpriteX on PixelSprite {
  String get id => name;

  String label(bool isHindi) => switch (this) {
    PixelSprite.thela => isHindi ? 'ठेला' : 'Thela',
    PixelSprite.samosa => isHindi ? 'समोसा' : 'Samosa',
    PixelSprite.chai => isHindi ? 'चाय' : 'Chai',
    PixelSprite.misal => isHindi ? 'मिसल' : 'Misal',
    PixelSprite.vadapav => isHindi ? 'वड़ा पाव' : 'Vada Pav',
    PixelSprite.chili => isHindi ? 'तीखा' : 'Spicy',
    PixelSprite.star => isHindi ? 'स्टार' : 'Star',
    PixelSprite.fire => isHindi ? 'हॉट' : 'Hot',
    PixelSprite.sparkle => 'Gemini',
    PixelSprite.rupee => isHindi ? 'कमाई' : 'Profit',
    PixelSprite.trophy => isHindi ? 'बेस्ट' : 'Best',
    PixelSprite.heart => isHindi ? 'दिल से' : 'Dil Se',
  };

  static PixelSprite fromId(String? id) {
    return PixelSprite.values.firstWhere(
          (e) => e.name == id,
      orElse: () => PixelSprite.thela,
    );
  }

  static PixelSprite guessForDish(String text) {
    final t = text.toLowerCase();
    if (t.contains('chai') || t.contains('tea') || t.contains('coffee')) {
      return PixelSprite.chai;
    }
    if (t.contains('vada') || t.contains('pav') || t.contains('burger')) {
      return PixelSprite.vadapav;
    }
    if (t.contains('samosa') || t.contains('kachori') || t.contains('patties')) {
      return PixelSprite.samosa;
    }
    if (t.contains('misal') ||
        t.contains('chaat') ||
        t.contains('puri') ||
        t.contains('bhel') ||
        t.contains('thali') ||
        t.contains('bhaji')) {
      return PixelSprite.misal;
    }
    if (t.contains('mirchi') || t.contains('spicy') || t.contains('chilli')) {
      return PixelSprite.chili;
    }
    if (t.contains('snack')) return PixelSprite.samosa;
    return PixelSprite.thela;
  }
}

class PixelEmoji extends StatelessWidget {
  final PixelSprite sprite;
  final double size;
  const PixelEmoji(this.sprite, {super.key, this.size = 24});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _PixelEmojiPainter(sprite)),
    );
  }
}

class _PixelEmojiPainter extends CustomPainter {
  final PixelSprite sprite;
  _PixelEmojiPainter(this.sprite);

  static const Map<String, Color> _palette = {
    'K': AppColors.inkDark,
    'R': AppColors.masalaRed,
    'D': AppColors.deepMasala,
    'H': AppColors.haldi,
    'G': AppColors.pudina,
    'C': AppColors.creamLight,
    'T': AppColors.chai,
    'B': AppColors.geminiCyan,
    'W': Colors.white,
  };

  List<String> _grid() {
    switch (sprite) {
      case PixelSprite.samosa:
        return [
          '.....KK.....',
          '....KHHK....',
          '...KHHHHK...',
          '...KHKKHK...',
          '..KHHHHHHK..',
          '..KHHKHHHK..',
          '.KHHHHHHHHK.',
          '.KGGGGGGGGK.',
          '.KKKKKKKKKK.',
          '............',
        ];
      case PixelSprite.chai:
        return [
          '...C...C....',
          '....C...C...',
          '..KKKKKKKK..',
          '..KCCCCCCK..',
          '..KTTTTTTKK.',
          '..KTTTTTTK.K',
          '..KTTTTTTKK.',
          '...KTTTTK...',
          '...KTTTTK...',
          '...KKKKKK...',
        ];
      case PixelSprite.misal:
        return [
          '...C..C..C..',
          '....C..C....',
          '.KKKKKKKKKK.',
          '.KHHHHHHHHK.',
          '.KRRRRRRRRK.',
          '.KRRRRDRRRK.',
          '..KRRRRRRK..',
          '...KRRRRK...',
          '...KKKKKK...',
          '............',
        ];
      case PixelSprite.vadapav:
        return [
          '..KKKKKKKK..',
          '.KTTTTTTTTK.',
          '.KGGGGGGGGK.',
          '.KHHHHHHHHK.',
          '.KRRRRRRRRK.',
          '.KTTTTTTTTK.',
          '..KKKKKKKK..',
          '............',
        ];
      case PixelSprite.chili:
        return [
          '.......KK...',
          '......KGGK..',
          '.....KGGK...',
          '....KRRK....',
          '...KRRRK....',
          '..KRRRRK....',
          '..KRRDK.....',
          '...KRK......',
          '....K.......',
        ];
      case PixelSprite.thela:
        return [
          '.KKKKKKKKKK.',
          '.KRRCCRRCCK.',
          '.KRRCCRRCCK.',
          '..K..KK..K..',
          '.KKKKKKKKKK.',
          '.KHHHHHHHHK.',
          '.KRRRRRRRRK.',
          '..KK....KK..',
          '.KCCK..KCCK.',
          '..KK....KK..',
        ];
      case PixelSprite.star:
        return [
          '....KK....',
          '....HK....',
          '..KKHHKK..',
          '.KHHHHHHK.',
          '..KHHHHK..',
          '..KHHHHK..',
          '.KHHKKHHK.',
          '.KK....KK.',
        ];
      case PixelSprite.fire:
        return [
          '....KK....',
          '...KRRK...',
          '..KRRRRK..',
          '.KRRHHRRK.',
          '.KRHHHHRK.',
          '.KRHHHHRK.',
          '..KHHHHK..',
          '...KKKK...',
        ];
      case PixelSprite.sparkle:
        return [
          '....KK....',
          '....BB....',
          '...KBBK...',
          '..KBHHBK..',
          'KKBHRRHBKK',
          '..KBRRBK..',
          '...KRRK...',
          '....RR....',
          '....KK....',
        ];
      case PixelSprite.rupee:
        return [
          '..KKKKKK..',
          '.KHHHHHHK.',
          '.KHKKKKHK.',
          '.KHHKKHHK.',
          '.KHKKKKHK.',
          '.KHHKHHHK.',
          '.KHHHHHHK.',
          '..KKKKKK..',
        ];
      case PixelSprite.trophy:
        return [
          '.KKKKKKKK.',
          'KKHHHHHHKK',
          'K.KHHHHK.K',
          '.KKHHHHKK.',
          '...KHHK...',
          '...KHHK...',
          '..KTTTTK..',
          '..KKKKKK..',
        ];
      case PixelSprite.heart:
        return [
          '.KKK..KKK.',
          'KRRRKRRRRK',
          'KRWRRRRRRK',
          'KRRRRRRRRK',
          '.KRRRRRRK.',
          '..KRRRRK..',
          '...KRRK...',
          '....KK....',
        ];
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rows = _grid();
    final rowCount = rows.length;
    final colCount = rows.first.length;
    final cell = math.min(size.width / colCount, size.height / rowCount);
    final offsetX = (size.width - cell * colCount) / 2;
    final offsetY = (size.height - cell * rowCount) / 2;

    final paint = Paint()..style = PaintingStyle.fill;
    for (var r = 0; r < rowCount; r++) {
      final line = rows[r];
      for (var c = 0; c < line.length; c++) {
        final ch = line[c];
        final color = _palette[ch];
        if (color == null) continue;
        paint.color = color;
        canvas.drawRect(
          Rect.fromLTWH(
            offsetX + c * cell,
            offsetY + r * cell,
            cell + 0.35,
            cell + 0.35,
          ),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PixelEmojiPainter oldDelegate) =>
      oldDelegate.sprite != sprite;
}

// -----------------------------------------------------------------------------
// SKETCHED STREET-FOOD & VENDOR CHARACTER BACKGROUND
// -----------------------------------------------------------------------------

class StreetFoodSketchBackground extends StatefulWidget {
  final Widget child;
  const StreetFoodSketchBackground({super.key, required this.child});

  @override
  State<StreetFoodSketchBackground> createState() =>
      _StreetFoodSketchBackgroundState();
}

class _StreetFoodSketchBackgroundState
    extends State<StreetFoodSketchBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 7),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) {
                return CustomPaint(
                  painter: _StreetFoodSketchPainter(
                    phase: _c.value,
                    isDark: isDark,
                  ),
                );
              },
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _StreetFoodSketchPainter extends CustomPainter {
  final double phase;
  final bool isDark;
  _StreetFoodSketchPainter({required this.phase, required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final strokeColor = isDark
        ? AppColors.haldi.withValues(alpha: 0.08)
        : AppColors.inkDark.withValues(alpha: 0.07);
    final accentColor = isDark
        ? AppColors.masalaRed.withValues(alpha: 0.09)
        : AppColors.masalaRed.withValues(alpha: 0.075);

    final ink = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final accent = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final drift = math.sin(phase * math.pi * 2) * 5;

    _drawSamosa(canvas, Offset(size.width * 0.80, 74 + drift * 0.6), 44, ink, accent);
    _drawChaiGlass(canvas, Offset(size.width * 0.14, 118 - drift * 0.5), 38, ink, accent);
    _drawVadaPav(canvas, Offset(size.width * 0.84, size.height * 0.44 + drift), 46, ink, accent);
    _drawJalebi(canvas, Offset(size.width * 0.12, size.height * 0.56 - drift * 0.7), 32, accent);
    _drawVendorThelaCharacter(
      canvas,
      Offset(size.width * 0.18, size.height * 0.84 + drift * 0.4),
      ink,
      accent,
    );
    _drawMisalBowl(
      canvas,
      Offset(size.width * 0.82, size.height * 0.82 - drift * 0.4),
      44,
      ink,
      accent,
    );
  }

  void _drawSamosa(Canvas canvas, Offset c, double s, Paint ink, Paint accent) {
    final p = Path()
      ..moveTo(c.dx, c.dy - s * 0.55)
      ..lineTo(c.dx + s * 0.55, c.dy + s * 0.35)
      ..quadraticBezierTo(c.dx, c.dy + s * 0.52, c.dx - s * 0.55, c.dy + s * 0.35)
      ..close();
    canvas.drawPath(p, ink);
    canvas.drawLine(
      Offset(c.dx, c.dy - s * 0.55),
      Offset(c.dx + s * 0.08, c.dy + s * 0.42),
      accent,
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(c.dx - s * 0.68, c.dy + s * 0.35),
        width: s * 0.42,
        height: s * 0.28,
      ),
      0,
      math.pi,
      true,
      accent,
    );
  }

  void _drawChaiGlass(Canvas canvas, Offset c, double s, Paint ink, Paint accent) {
    final glass = Path()
      ..moveTo(c.dx - s * 0.34, c.dy - s * 0.45)
      ..lineTo(c.dx + s * 0.34, c.dy - s * 0.45)
      ..lineTo(c.dx + s * 0.24, c.dy + s * 0.45)
      ..lineTo(c.dx - s * 0.24, c.dy + s * 0.45)
      ..close();
    canvas.drawPath(glass, ink);
    canvas.drawLine(Offset(c.dx, c.dy - s * 0.4), Offset(c.dx, c.dy + s * 0.42), ink);
    canvas.drawLine(
      Offset(c.dx - s * 0.14, c.dy - s * 0.4),
      Offset(c.dx - s * 0.10, c.dy + s * 0.42),
      ink,
    );
    final steam = Path()
      ..moveTo(c.dx - 6, c.dy - s * 0.55)
      ..cubicTo(c.dx - 14, c.dy - s * 0.78, c.dx + 2, c.dy - s * 0.85, c.dx - 5, c.dy - s * 1.05);
    canvas.drawPath(steam, accent);
  }

  void _drawVadaPav(Canvas canvas, Offset c, double s, Paint ink, Paint accent) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(c.dx, c.dy - s * 0.18), width: s * 0.9, height: s * 0.36),
        const Radius.circular(10),
      ),
      ink,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(c.dx, c.dy + s * 0.04), width: s * 0.78, height: s * 0.24),
      accent,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(c.dx, c.dy + s * 0.24), width: s * 0.86, height: s * 0.26),
        const Radius.circular(8),
      ),
      ink,
    );
    final mirchi = Path()
      ..moveTo(c.dx + s * 0.35, c.dy - s * 0.35)
      ..quadraticBezierTo(c.dx + s * 0.65, c.dy - s * 0.5, c.dx + s * 0.7, c.dy - s * 0.2);
    canvas.drawPath(mirchi, accent);
  }

  void _drawJalebi(Canvas canvas, Offset c, double r, Paint accent) {
    final p = Path();
    for (double t = 0; t < math.pi * 5.2; t += 0.2) {
      final rad = (t / (math.pi * 5.2)) * r;
      final pt = Offset(c.dx + math.cos(t) * rad, c.dy + math.sin(t) * rad);
      if (t == 0) {
        p.moveTo(pt.dx, pt.dy);
      } else {
        p.lineTo(pt.dx, pt.dy);
      }
    }
    canvas.drawPath(p, accent);
  }

  void _drawMisalBowl(Canvas canvas, Offset c, double s, Paint ink, Paint accent) {
    final bowl = Path()
      ..moveTo(c.dx - s * 0.55, c.dy)
      ..lineTo(c.dx + s * 0.55, c.dy)
      ..quadraticBezierTo(c.dx + s * 0.45, c.dy + s * 0.5, c.dx, c.dy + s * 0.52)
      ..quadraticBezierTo(c.dx - s * 0.45, c.dy + s * 0.5, c.dx - s * 0.55, c.dy)
      ..close();
    canvas.drawPath(bowl, ink);
    canvas.drawArc(
      Rect.fromCenter(center: Offset(c.dx, c.dy - 4), width: s * 0.7, height: s * 0.2),
      math.pi,
      math.pi,
      false,
      accent,
    );
    final steam = Path()
      ..moveTo(c.dx, c.dy - 14)
      ..cubicTo(c.dx - 8, c.dy - 26, c.dx + 8, c.dy - 34, c.dx, c.dy - 46);
    canvas.drawPath(steam, accent);
  }

  void _drawVendorThelaCharacter(Canvas canvas, Offset base, Paint ink, Paint accent) {
    final head = Offset(base.dx - 26, base.dy - 58);
    canvas.drawCircle(head, 12, ink);
    canvas.drawArc(
      Rect.fromCenter(center: Offset(head.dx, head.dy - 6), width: 26, height: 14),
      math.pi,
      math.pi,
      true,
      accent,
    );
    canvas.drawArc(
      Rect.fromCenter(center: Offset(head.dx + 1, head.dy + 3), width: 10, height: 6),
      0,
      math.pi,
      false,
      ink,
    );
    canvas.drawLine(Offset(head.dx, head.dy + 12), Offset(head.dx, base.dy - 18), ink);
    canvas.drawLine(Offset(head.dx, head.dy + 20), Offset(base.dx + 12, base.dy - 36), ink);
    canvas.drawLine(Offset(base.dx + 12, base.dy - 36), Offset(base.dx + 22, base.dy - 24), accent);

    final cartRect = Rect.fromLTWH(base.dx - 10, base.dy - 24, 72, 26);
    canvas.drawRect(cartRect, ink);
    canvas.drawLine(Offset(base.dx - 8, base.dy - 24), Offset(base.dx - 8, base.dy - 72), ink);
    canvas.drawLine(Offset(base.dx + 60, base.dy - 24), Offset(base.dx + 60, base.dy - 72), ink);
    final awning = Path()
      ..moveTo(base.dx - 14, base.dy - 72)
      ..lineTo(base.dx + 66, base.dy - 72)
      ..lineTo(base.dx + 62, base.dy - 60)
      ..lineTo(base.dx - 10, base.dy - 60)
      ..close();
    canvas.drawPath(awning, accent);

    canvas.drawArc(
      Rect.fromCenter(center: Offset(base.dx + 24, base.dy - 24), width: 28, height: 18),
      0,
      math.pi,
      true,
      accent,
    );

    void wheel(Offset wc) {
      canvas.drawCircle(wc, 12, ink);
      canvas.drawCircle(wc, 3, accent);
      canvas.drawLine(Offset(wc.dx - 12, wc.dy), Offset(wc.dx + 12, wc.dy), ink);
      canvas.drawLine(Offset(wc.dx, wc.dy - 12), Offset(wc.dx, wc.dy + 12), ink);
    }

    wheel(Offset(base.dx + 6, base.dy + 12));
    wheel(Offset(base.dx + 46, base.dy + 12));
  }

  @override
  bool shouldRepaint(covariant _StreetFoodSketchPainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.isDark != isDark;
}

// -----------------------------------------------------------------------------
// SMOOTH ANIMATION HELPERS
// -----------------------------------------------------------------------------

class FadeInSlide extends StatefulWidget {
  final Widget child;
  final Duration delay;
  final Duration duration;
  const FadeInSlide({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 420),
  });

  @override
  State<FadeInSlide> createState() => _FadeInSlideState();
}

class _FadeInSlideState extends State<FadeInSlide>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: widget.duration);
  late final Animation<double> _fade =
      CurvedAnimation(parent: _c, curve: Curves.easeOut);
  late final Animation<Offset> _slide = Tween<Offset>(
    begin: const Offset(0, 0.08),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _c, curve: Curves.easeOutCubic));

  @override
  void initState() {
    super.initState();
    Future.delayed(widget.delay, () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}

class PulsingDot extends StatefulWidget {
  final Color color;
  final double size;
  const PulsingDot({super.key, required this.color, this.size = 10});

  @override
  State<PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<PulsingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value;
        return Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: widget.color,
            boxShadow: [
              BoxShadow(
                color: widget.color.withValues(alpha: 0.55 * (1 - t)),
                blurRadius: 6 + 10 * t,
                spreadRadius: 1 + 3 * t,
              ),
            ],
          ),
        );
      },
    );
  }
}

Route<T> fadeSlideRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 340),
    pageBuilder: (context, animation, secondary) => page,
    transitionsBuilder: (context, animation, secondary, child) {
      final curved =
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position:
              Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero)
                  .animate(curved),
          child: child,
        ),
      );
    },
  );
}

// -----------------------------------------------------------------------------
// LANGUAGE & SMALL HELPERS
// -----------------------------------------------------------------------------

final ValueNotifier<bool> isHindiNotifier = ValueNotifier<bool>(false);

String tr(String en, String hi) => isHindiNotifier.value ? hi : en;

Widget trText(
  String en,
  String hi, {
  TextStyle? style,
  TextAlign? textAlign,
  int? maxLines,
  TextOverflow? overflow,
}) {
  return ValueListenableBuilder<bool>(
    valueListenable: isHindiNotifier,
    builder: (_, isHindi, __) => Text(
      isHindi ? hi : en,
      style: style,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
    ),
  );
}

class LangToggleButton extends StatelessWidget {
  final bool dense;
  const LangToggleButton({super.key, this.dense = false});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: isHindiNotifier,
      builder: (_, isHindi, __) {
        return InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => isHindiNotifier.value = !isHindiNotifier.value,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: isHindi ? AppColors.haldi : AppColors.creamCard,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.inkDark, width: 1.5),
            ),
            child: Text(
              isHindi ? 'EN' : 'हिंदी',
              style: AppTypography.mono(
                size: 11,
                color: AppColors.inkDark,
                weight: FontWeight.w700,
              ),
            ),
          ),
        );
      },
    );
  }
}

String dateStringFor(DateTime dt) => DateFormat('yyyy-MM-dd').format(dt);
String todayDateString() => dateStringFor(DateTime.now());
String tomorrowDateString() =>
    dateStringFor(DateTime.now().add(const Duration(days: 1)));

String weekdayName(int weekday, {bool isHindi = false}) {
  const en = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  const hi = [
    'सोमवार',
    'मंगलवार',
    'बुधवार',
    'गुरुवार',
    'शुक्रवार',
    'शनिवार',
    'रविवार',
  ];
  final idx = (weekday - 1).clamp(0, 6);
  return isHindi ? hi[idx] : en[idx];
}

String formatTimeAgo(DateTime? dt) {
  if (dt == null) return tr('never', 'कभी नहीं');
  final diff = DateTime.now().difference(dt);
  if (diff.inSeconds < 60) return tr('just now', 'अभी-अभी');
  if (diff.inMinutes < 60) {
    return tr('${diff.inMinutes}m ago', '${diff.inMinutes} मिनट पहले');
  }
  if (diff.inHours < 24) {
    return tr('${diff.inHours}h ago', '${diff.inHours} घंटे पहले');
  }
  return tr('${diff.inDays}d ago', '${diff.inDays} दिन पहले');
}

void showSnack(BuildContext context, String message, {bool isError = false}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: isError ? AppColors.deepMasala : AppColors.inkDark,
    ),
  );
}

Future<void> openMaps(String address) async {
  final uri = Uri.parse(
    'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(address)}',
  );
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}

String formatDistance(double? km) {
  if (km == null) return '';
  if (km < 1) return '${(km * 1000).round()} m';
  return '${km.toStringAsFixed(1)} km';
}

// -----------------------------------------------------------------------------
// ENUMS
// -----------------------------------------------------------------------------

enum MenuAvailability { available, almostSoldOut, soldOut }

extension MenuAvailabilityX on MenuAvailability {
  String get dbValue => switch (this) {
    MenuAvailability.available => 'available',
    MenuAvailability.almostSoldOut => 'almost_sold_out',
    MenuAvailability.soldOut => 'sold_out',
  };

  String label(bool isHindi) => switch (this) {
    MenuAvailability.available => isHindi ? 'उपलब्ध' : 'Available',
    MenuAvailability.almostSoldOut =>
      isHindi ? 'जल्दी खत्म' : 'Almost Sold Out',
    MenuAvailability.soldOut => isHindi ? 'खत्म' : 'Sold Out',
  };

  String shortLabel(bool isHindi) => switch (this) {
    MenuAvailability.available => isHindi ? 'उपलब्ध' : 'Avail',
    MenuAvailability.almostSoldOut => isHindi ? 'कम' : 'Low',
    MenuAvailability.soldOut => isHindi ? 'खत्म' : 'Out',
  };

  Color get color => switch (this) {
    MenuAvailability.available => AppColors.pudina,
    MenuAvailability.almostSoldOut => AppColors.haldi,
    MenuAvailability.soldOut => AppColors.masalaRed,
  };

  static MenuAvailability fromDb(String? v) {
    switch (v) {
      case 'almost_sold_out':
        return MenuAvailability.almostSoldOut;
      case 'sold_out':
        return MenuAvailability.soldOut;
      default:
        return MenuAvailability.available;
    }
  }
}

enum NotificationKind { question, reply, system }

extension NotificationKindX on NotificationKind {
  String get dbValue => switch (this) {
    NotificationKind.question => 'question',
    NotificationKind.reply => 'reply',
    NotificationKind.system => 'system',
  };

  static NotificationKind fromDb(String? v) {
    switch (v) {
      case 'question':
        return NotificationKind.question;
      case 'reply':
        return NotificationKind.reply;
      default:
        return NotificationKind.system;
    }
  }

  IconData get icon => switch (this) {
    NotificationKind.question => Icons.question_answer_outlined,
    NotificationKind.reply => Icons.reply_all_outlined,
    NotificationKind.system => Icons.notifications_outlined,
  };
}

enum SpeechLanguage {
  hindi('hi_IN', 'हिंदी', 'HI'),
  english('en_IN', 'English', 'EN'),
  marathi('mr_IN', 'मराठी', 'MR');

  final String localeId;
  final String label;
  final String shortCode;
  const SpeechLanguage(this.localeId, this.label, this.shortCode);
}

// -----------------------------------------------------------------------------
// CARD CUSTOMIZATION & DATA MODELS
// -----------------------------------------------------------------------------

enum CardPatternStyle { solid, stripes, dots, checks, grid }

extension CardPatternStyleX on CardPatternStyle {
  String label(bool isHindi) => switch (this) {
    CardPatternStyle.solid => isHindi ? 'प्लेन' : 'Poster Solid',
    CardPatternStyle.stripes => isHindi ? 'धारियां' : 'Thela Stripes',
    CardPatternStyle.dots => isHindi ? 'हल्दी डॉट्स' : 'Haldi Dots',
    CardPatternStyle.checks => isHindi ? 'चेक्स' : 'Chai Checks',
    CardPatternStyle.grid => isHindi ? 'ग्रिड' : 'Metro Grid',
  };

  static CardPatternStyle fromString(String? s) =>
      CardPatternStyle.values.firstWhere(
        (e) => e.name == s,
        orElse: () => CardPatternStyle.stripes,
      );
}

enum CardFrameStyle { brutalist, goldFoil, ticket, clean }

extension CardFrameStyleX on CardFrameStyle {
  String label(bool isHindi) => switch (this) {
    CardFrameStyle.brutalist => isHindi ? 'पोस्टर बॉर्डर' : 'Ink Poster',
    CardFrameStyle.goldFoil => isHindi ? 'गोल्ड फॉइल' : 'Haldi Gold Foil',
    CardFrameStyle.ticket => isHindi ? 'टिकट कट' : 'Street Ticket',
    CardFrameStyle.clean => isHindi ? 'क्लीन' : 'Clean Modern',
  };

  static CardFrameStyle fromString(String? s) =>
      CardFrameStyle.values.firstWhere(
        (e) => e.name == s,
        orElse: () => CardFrameStyle.brutalist,
      );
}

class VendorCardConfig {
  final CardPatternStyle pattern;
  final CardFrameStyle frameStyle;
  final String secondaryHex;
  final String stampText;
  final String timings;
  final String story;
  final PixelSprite mascot;
  final int spiceLevel; // 1..5
  final bool acceptsUpi;
  final bool acceptsCash;
  final String hygieneNote;

  const VendorCardConfig({
    this.pattern = CardPatternStyle.stripes,
    this.frameStyle = CardFrameStyle.brutalist,
    this.secondaryHex = 'B81A17',
    this.stampText = 'FRESH DAILY',
    this.timings = '8:30 AM – 10:00 PM',
    this.story = 'Serving hot, handmade street food fresh from the tawa every day.',
    this.mascot = PixelSprite.thela,
    this.spiceLevel = 3,
    this.acceptsUpi = true,
    this.acceptsCash = true,
    this.hygieneNote = 'Fresh oil & filtered water',
  });

  VendorCardConfig copyWith({
    CardPatternStyle? pattern,
    CardFrameStyle? frameStyle,
    String? secondaryHex,
    String? stampText,
    String? timings,
    String? story,
    PixelSprite? mascot,
    int? spiceLevel,
    bool? acceptsUpi,
    bool? acceptsCash,
    String? hygieneNote,
  }) =>
      VendorCardConfig(
        pattern: pattern ?? this.pattern,
        frameStyle: frameStyle ?? this.frameStyle,
        secondaryHex: secondaryHex ?? this.secondaryHex,
        stampText: stampText ?? this.stampText,
        timings: timings ?? this.timings,
        story: story ?? this.story,
        mascot: mascot ?? this.mascot,
        spiceLevel: spiceLevel ?? this.spiceLevel,
        acceptsUpi: acceptsUpi ?? this.acceptsUpi,
        acceptsCash: acceptsCash ?? this.acceptsCash,
        hygieneNote: hygieneNote ?? this.hygieneNote,
      );

  Map<String, dynamic> toJson() => {
    'pattern': pattern.name,
    'frame_style': frameStyle.name,
    'secondary_hex': secondaryHex,
    'stamp_text': stampText,
    'timings': timings,
    'story': story,
    'mascot': mascot.name,
    'spice_level': spiceLevel,
    'accepts_upi': acceptsUpi,
    'accepts_cash': acceptsCash,
    'hygiene_note': hygieneNote,
  };

  factory VendorCardConfig.fromJson(Map<String, dynamic>? j) {
    if (j == null || j.isEmpty) return const VendorCardConfig();
    return VendorCardConfig(
      pattern: CardPatternStyleX.fromString(j['pattern'] as String?),
      frameStyle: CardFrameStyleX.fromString(j['frame_style'] as String?),
      secondaryHex: (j['secondary_hex'] ?? 'B81A17').toString(),
      stampText: (j['stamp_text'] ?? 'FRESH DAILY').toString(),
      timings: (j['timings'] ?? '8:30 AM – 10:00 PM').toString(),
      story: (j['story'] ??
              'Serving hot, handmade street food fresh from the tawa every day.')
          .toString(),
      mascot: PixelSpriteX.fromId(j['mascot'] as String?),
      spiceLevel: ((j['spice_level'] as num?)?.toInt() ?? 3).clamp(1, 5),
      acceptsUpi: (j['accepts_upi'] as bool?) ?? true,
      acceptsCash: (j['accepts_cash'] as bool?) ?? true,
      hygieneNote: (j['hygiene_note'] ?? 'Fresh oil & filtered water').toString(),
    );
  }
}

class HeroItem {
  final String emoji;
  final String title;
  final String subtitle;

  const HeroItem({required this.emoji, required this.title, this.subtitle = ''});

  bool get isPixelSprite => emoji.startsWith('px:');
  PixelSprite get pixelSprite =>
      PixelSpriteX.fromId(emoji.replaceFirst('px:', ''));

  Map<String, dynamic> toJson() => {
    'emoji': emoji,
    'title': title,
    'subtitle': subtitle,
  };

  factory HeroItem.fromJson(Map<String, dynamic> j) => HeroItem(
    emoji: (j['emoji'] ?? 'px:samosa').toString(),
    title: (j['title'] ?? '').toString(),
    subtitle: (j['subtitle'] ?? '').toString(),
  );

  static (List<HeroItem>, VendorCardConfig?) parseListAndFallbackConfig(
      dynamic raw) {
    if (raw == null) return ([], null);
    List<dynamic> list;
    if (raw is String) {
      try {
        list = jsonDecode(raw) as List<dynamic>;
      } catch (_) {
        return ([], null);
      }
    } else if (raw is List) {
      list = raw;
    } else {
      return ([], null);
    }
    final items = <HeroItem>[];
    VendorCardConfig? cfg;
    for (final entry in list.whereType<Map>()) {
      final map = Map<String, dynamic>.from(entry);
      if (map['emoji'] == '__cfg__') {
        try {
          final parsed = jsonDecode((map['subtitle'] ?? '{}').toString());
          if (parsed is Map<String, dynamic>) {
            cfg = VendorCardConfig.fromJson(parsed);
          }
        } catch (_) {}
      } else {
        items.add(HeroItem.fromJson(map));
      }
    }
    return (items, cfg);
  }

  static List<Map<String, dynamic>> listToJson(List<HeroItem> items) =>
      items.map((e) => e.toJson()).toList();
}

const List<String> kHeroEmojiChoices = [
  'px:samosa',
  'px:misal',
  'px:vadapav',
  'px:chai',
  'px:chili',
  'px:thela',
  'px:fire',
  'px:star',
  'px:trophy',
  'px:heart',
  'px:sparkle',
  'px:rupee',
  '🍲',
  '🍛',
  '🥘',
  '🫓',
  '🌶️',
  '🥟',
  '🍵',
  '🔥',
  '⭐',
  '🏆',
];

class VendorModel {
  final String id;
  final String ownerId;
  final String name;
  final String category;
  final String address;
  final bool isOpen;
  final bool isSampleData;
  final String tagline;
  final String accentHex;
  final List<HeroItem> heroItems;
  final VendorCardConfig cardConfig;
  final double? latitude;
  final double? longitude;

  VendorModel({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.category,
    required this.address,
    required this.isOpen,
    required this.isSampleData,
    this.tagline = '',
    this.accentHex = 'E42320',
    this.heroItems = const [],
    this.cardConfig = const VendorCardConfig(),
    this.latitude,
    this.longitude,
  });

  Color get accentColor => colorFromHex(accentHex);
  Color get secondaryColor => colorFromHex(
    cardConfig.secondaryHex,
    fallback: Color.lerp(accentColor, AppColors.inkDark, 0.35)!,
  );
  bool get hasLocation => latitude != null && longitude != null;

  VendorModel copyWith({
    bool? isOpen,
    String? tagline,
    String? accentHex,
    List<HeroItem>? heroItems,
    VendorCardConfig? cardConfig,
    double? latitude,
    double? longitude,
  }) =>
      VendorModel(
        id: id,
        ownerId: ownerId,
        name: name,
        category: category,
        address: address,
        isOpen: isOpen ?? this.isOpen,
        isSampleData: isSampleData,
        tagline: tagline ?? this.tagline,
        accentHex: accentHex ?? this.accentHex,
        heroItems: heroItems ?? this.heroItems,
        cardConfig: cardConfig ?? this.cardConfig,
        latitude: latitude ?? this.latitude,
        longitude: longitude ?? this.longitude,
      );

  factory VendorModel.fromMap(Map<String, dynamic> m) {
    final (heroes, fallbackCfg) =
        HeroItem.parseListAndFallbackConfig(m['hero_items']);
    final rawCfg = m['card_config'];
    VendorCardConfig cfg;
    if (rawCfg is Map && rawCfg.isNotEmpty) {
      cfg = VendorCardConfig.fromJson(Map<String, dynamic>.from(rawCfg));
    } else if (fallbackCfg != null) {
      cfg = fallbackCfg;
    } else {
      cfg = VendorCardConfig(
        mascot: PixelSpriteX.guessForDish((m['category'] ?? '').toString()),
      );
    }

    return VendorModel(
      id: m['id'] as String,
      ownerId: m['owner_id'] as String,
      name: (m['name'] ?? '') as String,
      category: (m['category'] ?? '') as String,
      address: (m['address'] ?? '') as String,
      isOpen: (m['status'] as String?) == 'open',
      isSampleData: (m['is_sample_data'] as bool?) ?? false,
      tagline: (m['tagline'] ?? '') as String,
      accentHex: (m['accent_hex'] ?? 'E42320') as String,
      heroItems: heroes,
      cardConfig: cfg,
      latitude: (m['latitude'] as num?)?.toDouble(),
      longitude: (m['longitude'] as num?)?.toDouble(),
    );
  }
}

class MenuItemModel {
  final String id;
  final String vendorId;
  final String name;
  final num price;
  final MenuAvailability availability;
  final DateTime? updatedAt;

  MenuItemModel({
    required this.id,
    required this.vendorId,
    required this.name,
    required this.price,
    required this.availability,
    required this.updatedAt,
  });

  factory MenuItemModel.fromMap(Map<String, dynamic> m) => MenuItemModel(
    id: m['id'] as String,
    vendorId: m['vendor_id'] as String,
    name: (m['name'] ?? '') as String,
    price: (m['price'] ?? 0) as num,
    availability: MenuAvailabilityX.fromDb(m['availability'] as String?),
    updatedAt: m['updated_at'] == null
        ? null
        : DateTime.tryParse(m['updated_at'] as String),
  );
}

class QuestionModel {
  final String id;
  final String vendorId;
  final String customerId;
  final String text;
  final String status;
  final String? reply;
  final DateTime? createdAt;

  QuestionModel({
    required this.id,
    required this.vendorId,
    required this.customerId,
    required this.text,
    required this.status,
    required this.reply,
    required this.createdAt,
  });

  bool get isPending => status == 'pending';

  factory QuestionModel.fromMap(Map<String, dynamic> m) => QuestionModel(
    id: m['id'] as String,
    vendorId: m['vendor_id'] as String,
    customerId: (m['customer_id'] ?? '') as String,
    text: (m['text'] ?? '') as String,
    status: (m['status'] ?? 'pending') as String,
    reply: m['reply'] as String?,
    createdAt: m['created_at'] == null
        ? null
        : DateTime.tryParse(m['created_at'] as String),
  );
}

class RatingModel {
  final String id;
  final String vendorId;
  final int stars;
  final String? comment;
  final String date;

  RatingModel({
    required this.id,
    required this.vendorId,
    required this.stars,
    required this.comment,
    required this.date,
  });

  factory RatingModel.fromMap(Map<String, dynamic> m) => RatingModel(
    id: m['id'] as String,
    vendorId: m['vendor_id'] as String,
    stars: (m['stars'] ?? 0) as int,
    comment: m['comment'] as String?,
    date: (m['date'] ?? '') as String,
  );
}

class ParsedEntry {
  String type; // 'sale' or 'expense'
  String? dishId;
  final TextEditingController nameCtrl;
  final TextEditingController quantityCtrl;
  final TextEditingController unitCtrl;
  final TextEditingController amountCtrl;
  final TextEditingController dateCtrl;
  final TextEditingController noteCtrl;
  final String originalTranscript;
  final bool usedOfflineFallback;

  ParsedEntry({
    required this.type,
    this.dishId,
    required String name,
    required String quantity,
    required String unit,
    required String amount,
    String? date,
    String note = '',
    this.originalTranscript = '',
    this.usedOfflineFallback = false,
  })  : nameCtrl = TextEditingController(text: name),
        quantityCtrl = TextEditingController(text: quantity),
        unitCtrl = TextEditingController(text: unit),
        amountCtrl = TextEditingController(text: amount),
        dateCtrl = TextEditingController(
          text: (date != null && date.trim().isNotEmpty)
              ? date.trim()
              : todayDateString(),
        ),
        noteCtrl = TextEditingController(text: note);

  void dispose() {
    nameCtrl.dispose();
    quantityCtrl.dispose();
    unitCtrl.dispose();
    amountCtrl.dispose();
    dateCtrl.dispose();
    noteCtrl.dispose();
  }

  /// Flags missing or ambiguous fields instead of silently guessing.
  List<String> get validationWarnings {
    final warnings = <String>[];
    if (nameCtrl.text.trim().isEmpty) {
      warnings.add(tr('Item/dish name is missing', 'आइटम/डिश का नाम खाली है'));
    }
    final amtStr = amountCtrl.text.trim();
    final amt = num.tryParse(amtStr);
    if (amtStr.isEmpty || amt == null || amt <= 0) {
      warnings.add(tr('Total amount (₹) missing — please enter', 'कुल राशि (₹) दर्ज करें'));
    }
    final qtyStr = quantityCtrl.text.trim();
    if (qtyStr.isEmpty || num.tryParse(qtyStr) == null) {
      warnings.add(tr('Quantity unclear — please check', 'मात्रा स्पष्ट नहीं है — जांचें'));
    }
    if (type == 'expense' && unitCtrl.text.trim().isEmpty) {
      warnings.add(tr('Unit missing (e.g. kg, litre, pcs)', 'इकाई लिखें (जैसे kg, litre)'));
    }
    if (noteCtrl.text.trim().isNotEmpty) {
      warnings.add(noteCtrl.text.trim());
    }
    return warnings;
  }

  bool get isBlockingValid {
    final amt = num.tryParse(amountCtrl.text.trim());
    return nameCtrl.text.trim().isNotEmpty && amt != null && amt > 0;
  }

  factory ParsedEntry.fromJson(
    Map<String, dynamic> j, {
    String originalTranscript = '',
    List<MenuItemModel> menu = const [],
    bool usedOfflineFallback = false,
  }) {
    final rawType = (j['type'] ?? j['recordType'] ?? 'sale')
        .toString()
        .toLowerCase()
        .trim();
    final type = rawType == 'expense' ? 'expense' : 'sale';
    final name = (j['item_name'] ?? j['dishName'] ?? j['name'] ?? j['item'] ?? '')
        .toString()
        .trim();

    String? matchedDishId;
    if (type == 'sale' && name.isNotEmpty) {
      final lower = name.toLowerCase();
      for (final m in menu) {
        if (m.name.toLowerCase() == lower ||
            m.name.toLowerCase().contains(lower) ||
            lower.contains(m.name.toLowerCase())) {
          matchedDishId = m.id;
          break;
        }
      }
    }

    String cleanNum(dynamic val) {
      if (val == null) return '';
      final s = val.toString().trim();
      if (s == 'null' || s.isEmpty) return '';
      return s;
    }

    return ParsedEntry(
      type: type,
      dishId: matchedDishId ?? j['dishId']?.toString(),
      name: name,
      quantity: cleanNum(j['quantity'] ?? j['qty']),
      unit: cleanNum(j['unit']),
      amount: cleanNum(j['amount']),
      date: cleanNum(j['date']),
      note: cleanNum(j['note'] ?? j['notes']),
      originalTranscript: originalTranscript,
      usedOfflineFallback: usedOfflineFallback,
    );
  }
}

class NotificationModel {
  final String id;
  final String userId;
  final String? vendorId;
  final NotificationKind kind;
  final String title;
  final String body;
  final bool isRead;
  final DateTime? createdAt;

  NotificationModel({
    required this.id,
    required this.userId,
    required this.vendorId,
    required this.kind,
    required this.title,
    required this.body,
    required this.isRead,
    required this.createdAt,
  });

  factory NotificationModel.fromMap(Map<String, dynamic> m) =>
      NotificationModel(
        id: m['id'] as String,
        userId: (m['user_id'] ?? '') as String,
        vendorId: m['vendor_id'] as String?,
        kind: NotificationKindX.fromDb(m['type'] as String?),
        title: (m['title'] ?? '') as String,
        body: (m['body'] ?? '') as String,
        isRead: (m['is_read'] as bool?) ?? false,
        createdAt: m['created_at'] == null
            ? null
            : DateTime.tryParse(m['created_at'] as String),
      );
}

// -----------------------------------------------------------------------------
// DOMAIN ENGINES (Bolke Hisaab Validator, Advisor Metrics, Demand Predictor)
// -----------------------------------------------------------------------------

class KhataSchemaValidator {
  static List<ParsedEntry> parseAndValidate(
    String rawJson, {
    required String originalTranscript,
    List<MenuItemModel> menu = const [],
  }) {
    final cleaned = GeminiService.stripCodeFence(rawJson);
    try {
      final decoded = jsonDecode(cleaned);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map>()
          .map(
            (e) => ParsedEntry.fromJson(
              Map<String, dynamic>.from(e),
              originalTranscript: originalTranscript,
              menu: menu,
            ),
          )
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Deterministic offline rule parser ONLY used when user explicitly picks
  /// offline demo parsing without an active Gemini key. Never labeled as Gemini.
  static List<ParsedEntry> parseOfflineRuleFallback(
    String text, {
    List<MenuItemModel> menu = const [],
  }) {
    final parts = text
        .split(RegExp(r'[.,;\n]+|\band\b|\baur\b|और', caseSensitive: false))
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();

    final results = <ParsedEntry>[];
    final expenseKeywords = RegExp(
      r'\b(kg|kilo|litre|liter|gram|gm|oil|tel|pyaaz|onion|aloo|potato|gas|cylinder|sugar|cheeni|doodh|milk|pav|bought|liya|kharida|kharch|expense|spent)\b',
      caseSensitive: false,
    );

    for (final part in parts) {
      final isExpense = expenseKeywords.hasMatch(part);
      final qtyMatch = RegExp(r'(\d+(?:\.\d+)?)\s*(kg|kilo|litre|liter|l|plate|plates|pcs|cup)?',
              caseSensitive: false)
          .firstMatch(part);

      String qty = '';
      String unit = '';
      if (qtyMatch != null) {
        qty = qtyMatch.group(1) ?? '';
        unit = (qtyMatch.group(2) ?? (isExpense ? '' : 'plate')).toLowerCase();
      }

      // Check for explicit total amount ("for 500", "500 rs", "2400 mein", "₹300")
      final totalMatch = RegExp(
        r'(?:for|of|₹|rs\.?)\s*(\d+(?:\.\d+)?)|(\d+(?:\.\d+)?)\s*(?:mein|me|ka|ki|ke|rupaye|rupees|rs|₹)\b',
        caseSensitive: false,
      ).firstMatch(part);

      String amount = '';
      String note = 'Offline parser: please verify qty & total amount';
      if (totalMatch != null) {
        final v = totalMatch.group(1) ?? totalMatch.group(2) ?? '';
        if (part.toLowerCase().contains('kilo') ||
            part.toLowerCase().contains('each') ||
            part.toLowerCase().contains('at ')) {
          final qNum = num.tryParse(qty);
          final rate = num.tryParse(v);
          if (qNum != null && rate != null) {
            amount = (qNum * rate).toStringAsFixed(0);
            note = 'Calculated $qNum × ₹$rate — please confirm';
          }
        } else {
          amount = v;
        }
      }

      var cleanName = part
          .replaceAll(RegExp(r'\d+(?:\.\d+)?'), '')
          .replaceAll(
            RegExp(
              r'\b(aaj|today|sold|bike|bika|bought|liya|kharida|mein|me|ka|ki|ke|for|at|each|rupaye|rupees|rs|kg|kilo|litre|liter|plate|plates)\b',
              caseSensitive: false,
            ),
            '',
          )
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      if (cleanName.isEmpty) cleanName = isExpense ? 'Ingredient' : 'Dish';

      results.add(
        ParsedEntry.fromJson(
          {
            'type': isExpense ? 'expense' : 'sale',
            'item_name': cleanName,
            'quantity': qty.isEmpty ? null : num.tryParse(qty),
            'unit': unit,
            'amount': amount.isEmpty ? null : num.tryParse(amount),
            'note': note,
          },
          originalTranscript: text,
          menu: menu,
          usedOfflineFallback: true,
        ),
      );
    }
    return results;
  }
}

// --- Business Advisor Deterministic Metrics Engine ---------------------------

enum DataSufficiency { empty, low, good }

class AdvisorMetricsSummary {
  final num totalSalesAmount;
  final int totalSalesCount;
  final num totalExpensesAmount;
  final int totalExpensesCount;
  final num grossCashFlow;
  final String? topDishByRevenue;
  final num topDishRevenue;
  final String? topDishByQty;
  final num topDishQty;
  final String? biggestExpenseItem;
  final num biggestExpenseAmount;
  final double biggestExpenseSharePct;
  final String? bestWeekday;
  final num bestWeekdaySales;
  final int activeDaysCount;
  final String? latestRecordDate;
  final int menuItemsCount;
  final double? avgRating;
  final int ratingCount;
  final bool hasSampleData;
  final DataSufficiency sufficiency;

  const AdvisorMetricsSummary({
    required this.totalSalesAmount,
    required this.totalSalesCount,
    required this.totalExpensesAmount,
    required this.totalExpensesCount,
    required this.grossCashFlow,
    required this.topDishByRevenue,
    required this.topDishRevenue,
    required this.topDishByQty,
    required this.topDishQty,
    required this.biggestExpenseItem,
    required this.biggestExpenseAmount,
    required this.biggestExpenseSharePct,
    required this.bestWeekday,
    required this.bestWeekdaySales,
    required this.activeDaysCount,
    required this.latestRecordDate,
    required this.menuItemsCount,
    required this.avgRating,
    required this.ratingCount,
    required this.hasSampleData,
    required this.sufficiency,
  });

  Map<String, dynamic> toCompactJson() => {
    'totalSalesAmount': totalSalesAmount,
    'totalSalesCount': totalSalesCount,
    'totalExpensesAmount': totalExpensesAmount,
    'totalExpensesCount': totalExpensesCount,
    'grossCashFlowBeforeOverheads': grossCashFlow,
    'topDishByRevenue': topDishByRevenue,
    'topDishRevenue': topDishRevenue,
    'topDishByQty': topDishByQty,
    'topDishQty': topDishQty,
    'biggestExpenseItem': biggestExpenseItem,
    'biggestExpenseAmount': biggestExpenseAmount,
    'biggestExpenseSharePct': biggestExpenseSharePct.toStringAsFixed(1),
    'bestWeekday': bestWeekday,
    'bestWeekdaySales': bestWeekdaySales,
    'activeDaysCount': activeDaysCount,
    'latestRecordDate': latestRecordDate,
    'menuItemsCount': menuItemsCount,
    'avgRating': avgRating?.toStringAsFixed(1),
    'ratingCount': ratingCount,
    'hasSampleData': hasSampleData,
    'sufficiency': sufficiency.name,
  };
}

class AdvisorResponse {
  final String headline;
  final List<String> measuredFacts;
  final List<String> practicalSteps;
  final String rajuExampleTitle;
  final String rajuExampleStory;
  final String dataFreshnessNote;
  final bool isLiveGemini;

  const AdvisorResponse({
    required this.headline,
    required this.measuredFacts,
    required this.practicalSteps,
    required this.rajuExampleTitle,
    required this.rajuExampleStory,
    required this.dataFreshnessNote,
    required this.isLiveGemini,
  });
}

class AdvisorMetricsEngine {
  static AdvisorMetricsSummary compute({
    required VendorModel vendor,
    required List<Map<String, dynamic>> salesRows,
    required List<Map<String, dynamic>> expenseRows,
    required List<MenuItemModel> menu,
    required List<RatingModel> ratings,
  }) {
    num salesSum = 0;
    final dishRev = <String, num>{};
    final dishQty = <String, num>{};
    final daySales = <String, num>{};
    final dates = <String>{};
    bool sampleFound = vendor.isSampleData;
    String? latest;

    for (final s in salesRows) {
      final amt = (s['amount'] as num?) ?? 0;
      final qty = (s['quantity'] as num?) ?? 0;
      final dish = (s['dish'] ?? s['dish_name_snapshot'] ?? 'Item').toString();
      final date = (s['date'] ?? '').toString();
      if (s['is_sample_data'] == true) sampleFound = true;
      salesSum += amt;
      dishRev[dish] = (dishRev[dish] ?? 0) + amt;
      dishQty[dish] = (dishQty[dish] ?? 0) + qty;
      if (date.isNotEmpty) {
        dates.add(date);
        daySales[date] = (daySales[date] ?? 0) + amt;
        if (latest == null || date.compareTo(latest) > 0) latest = date;
      }
    }

    num expenseSum = 0;
    final expByItem = <String, num>{};
    for (final e in expenseRows) {
      final amt = (e['amount'] as num?) ?? 0;
      final item = (e['item'] ?? 'Expense').toString();
      final date = (e['date'] ?? '').toString();
      if (e['is_sample_data'] == true) sampleFound = true;
      expenseSum += amt;
      expByItem[item] = (expByItem[item] ?? 0) + amt;
      if (date.isNotEmpty) {
        dates.add(date);
        if (latest == null || date.compareTo(latest) > 0) latest = date;
      }
    }

    String? topRevDish;
    num topRevVal = 0;
    dishRev.forEach((k, v) {
      if (v > topRevVal) {
        topRevVal = v;
        topRevDish = k;
      }
    });

    String? topQtyDish;
    num topQtyVal = 0;
    dishQty.forEach((k, v) {
      if (v > topQtyVal) {
        topQtyVal = v;
        topQtyDish = k;
      }
    });

    String? bigExpItem;
    num bigExpVal = 0;
    expByItem.forEach((k, v) {
      if (v > bigExpVal) {
        bigExpVal = v;
        bigExpItem = k;
      }
    });
    final bigExpPct =
        expenseSum > 0 ? (bigExpVal / expenseSum) * 100.0 : 0.0;

    final weekdaySums = <int, num>{};
    final weekdayCounts = <int, int>{};
    daySales.forEach((d, amt) {
      final parsed = DateTime.tryParse(d);
      if (parsed != null) {
        weekdaySums[parsed.weekday] = (weekdaySums[parsed.weekday] ?? 0) + amt;
        weekdayCounts[parsed.weekday] = (weekdayCounts[parsed.weekday] ?? 0) + 1;
      }
    });
    String? bestWd;
    num bestWdAvg = 0;
    weekdaySums.forEach((wd, total) {
      final avg = total / (weekdayCounts[wd] ?? 1);
      if (avg > bestWdAvg) {
        bestWdAvg = avg;
        bestWd = weekdayName(wd);
      }
    });

    double? avgRating;
    if (ratings.isNotEmpty) {
      avgRating =
          ratings.map((r) => r.stars).reduce((a, b) => a + b) / ratings.length;
    }

    final totalEntries = salesRows.length + expenseRows.length;
    final sufficiency = totalEntries == 0
        ? DataSufficiency.empty
        : (dates.length < 3 || totalEntries < 5)
            ? DataSufficiency.low
            : DataSufficiency.good;

    return AdvisorMetricsSummary(
      totalSalesAmount: salesSum,
      totalSalesCount: salesRows.length,
      totalExpensesAmount: expenseSum,
      totalExpensesCount: expenseRows.length,
      grossCashFlow: salesSum - expenseSum,
      topDishByRevenue: topRevDish,
      topDishRevenue: topRevVal,
      topDishByQty: topQtyDish,
      topDishQty: topQtyVal,
      biggestExpenseItem: bigExpItem,
      biggestExpenseAmount: bigExpVal,
      biggestExpenseSharePct: bigExpPct,
      bestWeekday: bestWd,
      bestWeekdaySales: bestWdAvg,
      activeDaysCount: dates.length,
      latestRecordDate: latest,
      menuItemsCount: menu.length,
      avgRating: avgRating,
      ratingCount: ratings.length,
      hasSampleData: sampleFound,
      sufficiency: sufficiency,
    );
  }

  static AdvisorResponse buildOfflineSummary({
    required VendorModel vendor,
    required AdvisorMetricsSummary m,
    required bool isHindi,
  }) {
    final facts = <String>[];
    if (m.sufficiency == DataSufficiency.empty) {
      facts.add(
        isHindi
            ? 'अभी तक कोई बिक्री या खर्च रिकॉर्ड नहीं मिला है। पहले बोलके हिसाब में 1–2 दिन की एंट्री जोड़ें।'
            : 'No confirmed sales or expense records found yet. Add entries in Bolke Hisaab first.',
      );
    } else {
      facts.add(
        isHindi
            ? 'कुल बिक्री ₹${m.totalSalesAmount} (${m.totalSalesCount} एंट्री) और कुल खर्च ₹${m.totalExpensesAmount} (${m.totalExpensesCount} एंट्री)।'
            : 'Recorded sales: ₹${m.totalSalesAmount} (${m.totalSalesCount} entries) vs recorded expenses: ₹${m.totalExpensesAmount} (${m.totalExpensesCount} entries).',
      );
      if (m.topDishByRevenue != null) {
        facts.add(
          isHindi
              ? 'सबसे ज़्यादा कमाई "${m.topDishByRevenue}" से हुई (₹${m.topDishRevenue})।'
              : 'Top earning dish: ${m.topDishByRevenue} (₹${m.topDishRevenue}).',
        );
      }
      if (m.biggestExpenseItem != null) {
        facts.add(
          isHindi
              ? 'सबसे बड़ा खर्च "${m.biggestExpenseItem}" पर हुआ — ₹${m.biggestExpenseAmount} (कुल खर्च का ${m.biggestExpenseSharePct.toStringAsFixed(0)}%)।'
              : 'Biggest expense: ${m.biggestExpenseItem} at ₹${m.biggestExpenseAmount} (${m.biggestExpenseSharePct.toStringAsFixed(0)}% of spend).',
        );
      }
    }

    final steps = isHindi
        ? [
            'हर शाम बंद करने से पहले 1 मिनट बोलकर आज की बिक्री और खर्च सेव करें।',
            if (m.biggestExpenseItem != null)
              '${m.biggestExpenseItem} की कीमत दो थोक दुकानों में चेक करें और बचे हुए माल का हिसाब रखें।'
            else
              'अपनी टॉप 2 डिश के लिए अलग से सामग्री तौलकर रखें ताकि बर्बादी न हो।',
            'मेन्यू में खत्म होने वाली डिश को तुरंत "जल्दी खत्म / खत्म" मार्क करें।',
          ]
        : [
            'Spend 1 minute at closing time to speak today\'s sales & expenses into Bolke Hisaab.',
            if (m.biggestExpenseItem != null)
              'Track ${m.biggestExpenseItem} closely (${m.biggestExpenseSharePct.toStringAsFixed(0)}% of your spend) and compare bulk rates.'
            else
              'Measure batch ingredients for your top 2 dishes to avoid morning over-prep.',
            'Mark dishes "Almost Sold Out" on the Menu tab to attract evening rush customers.',
          ];

    final rajuStory = isHindi
        ? 'राजू भैया का उदाहरण (केवल समझाने के लिए): राजू भैया पुणे में वड़ा पाव का ठेला लगाते थे। पहले वो रोज़ अंदाज़े से 6 किलो आलू उबाल लेते थे और शाम को बचा माल फेंकना पड़ता था। जब उन्होंने 7 दिन बोलके हिसाब लिखा, तो देखा कि मंगलवार को कम और रविवार को दोगुनी बिक्री होती है। अब वो मंगलवार को सिर्फ 3.5 किलो आलू तैयार करते हैं और हर हफ्ते ₹700–₹900 बचा लेते हैं!'
        : 'Raju Bhaiya\'s Example (Illustrative story): Raju used to run a small chaat & vada pav cart and boiled 6 kg potatoes every morning by guesswork. On quiet Tuesdays, leftover batter went to waste. After logging just 1 week in Bolke Hisaab, he saw Tuesday sales were half of Sunday sales — so he cut Tuesday prep by 35% and saved ₹800 every week without losing a single customer!';

    return AdvisorResponse(
      headline: isHindi
          ? 'आपके असली हिसाब की आसान समरी तैयार है'
          : 'Here is your simple shop summary in plain words',
      measuredFacts: facts,
      practicalSteps: steps,
      rajuExampleTitle: isHindi
          ? 'राजू भैया का आसान उदाहरण (सिर्फ समझाने के लिए)'
          : 'Raju Bhaiya\'s Story (Easy Example)',
      rajuExampleStory: rajuStory,
      dataFreshnessNote: isHindi
          ? 'आंकड़े: ${m.activeDaysCount} दिन (${m.latestRecordDate ?? "कोई तारीख नहीं"})। नोट: किराया, बिजली या मजदूरी इसमें शामिल न हो सकती है।'
          : 'Data scope: ${m.activeDaysCount} active day(s), latest ${m.latestRecordDate ?? "none"}. Gross cash flow does not include unlisted rent/labour/overheads.',
      isLiveGemini: false,
    );
  }
}

// --- Tomorrow's Demand Predictor Statistical Engine --------------------------

enum ForecastConfidence { low, medium, high }

extension ForecastConfidenceX on ForecastConfidence {
  String label(bool isHindi) => switch (this) {
    ForecastConfidence.low => isHindi ? 'कम डेटा' : 'LOW DATA',
    ForecastConfidence.medium => isHindi ? 'मध्यम' : 'MEDIUM',
    ForecastConfidence.high => isHindi ? 'अच्छा डेटा' : 'HIGH',
  };

  Color get color => switch (this) {
    ForecastConfidence.low => AppColors.masalaRed,
    ForecastConfidence.medium => AppColors.haldi,
    ForecastConfidence.high => AppColors.pudina,
  };
}

class DishForecast {
  final String dishName;
  final String forecastDate;
  final int predictedQuantity;
  final int rangeLow;
  final int rangeHigh;
  final int comparableDaysCount;
  final int totalReportedDays;
  final num? lastSameWeekdayQty;
  final double overallReportedAvg;
  final ForecastConfidence confidence;
  final String modelVersion;
  final bool isSampleData;
  final String explanationNote;

  const DishForecast({
    required this.dishName,
    required this.forecastDate,
    required this.predictedQuantity,
    required this.rangeLow,
    required this.rangeHigh,
    required this.comparableDaysCount,
    required this.totalReportedDays,
    required this.lastSameWeekdayQty,
    required this.overallReportedAvg,
    required this.confidence,
    required this.modelVersion,
    required this.isSampleData,
    required this.explanationNote,
  });
}

class DemandForecastSummary {
  final String forecastDate;
  final int targetWeekday;
  final String modelVersion;
  final bool isSampleData;
  final int totalReportedDays;
  final ForecastConfidence overallConfidence;
  final List<DishForecast> dishes;
  final String? geminiExplanation;
  final bool isLiveGeminiExplanation;

  const DemandForecastSummary({
    required this.forecastDate,
    required this.targetWeekday,
    required this.modelVersion,
    required this.isSampleData,
    required this.totalReportedDays,
    required this.overallConfidence,
    required this.dishes,
    this.geminiExplanation,
    this.isLiveGeminiExplanation = false,
  });
}

class DemandPredictorEngine {
  static const String currentModelVersion = 'weighted-weekday-baseline-v1';

  /// Builds clearly-labelled 21-day sample sales history for demo/testing when
  /// a vendor has sparse real records.
  static List<Map<String, dynamic>> buildLabelledSampleHistory({
    required List<MenuItemModel> menu,
    DateTime? referenceDate,
  }) {
    final now = referenceDate ?? DateTime.now();
    final dishNames = menu.isNotEmpty
        ? menu.take(3).map((m) => m.name).toList()
        : ['Misal Pav', 'Vada Pav', 'Cutting Chai'];

    final rows = <Map<String, dynamic>>[];
    for (int daysAgo = 1; daysAgo <= 21; daysAgo++) {
      final d = now.subtract(Duration(days: daysAgo));
      // Simulate realistic street-food weekday pattern (Sun/Sat busy, Tue lighter)
      final weekendBoost = (d.weekday == DateTime.sunday)
          ? 1.45
          : (d.weekday == DateTime.saturday)
              ? 1.25
              : (d.weekday == DateTime.tuesday)
                  ? 0.78
                  : 1.0;
      for (var i = 0; i < dishNames.length; i++) {
        final base = i == 0 ? 32 : (i == 1 ? 45 : 65);
        final wave = ((daysAgo + i) % 3) - 1; // -1, 0, +1 variation
        final qty = math.max(5, (base * weekendBoost + wave * 3).round());
        rows.add({
          'dish': dishNames[i],
          'quantity': qty,
          'amount': qty * (i == 0 ? 60 : (i == 1 ? 20 : 15)),
          'date': dateStringFor(d),
          'is_sample_data': true,
        });
      }
    }
    return rows;
  }

  /// Transparent weighted-weekday baseline:
  /// - Uses confirmed sales only.
  /// - Missing days are NOT treated as 0 sales.
  /// - Recent comparable weekdays (same weekday as tomorrow) receive weights [3, 2, 1].
  /// - Falls back to overall reported-day average if 0 comparable weekdays exist.
  static DemandForecastSummary computeForecast({
    required List<Map<String, dynamic>> confirmedSales,
    required bool vendorIsSample,
    DateTime? targetDate,
  }) {
    final tomorrow =
        targetDate ?? DateTime.now().add(const Duration(days: 1));
    final forecastDateStr = dateStringFor(tomorrow);
    final targetWd = tomorrow.weekday;

    bool anySample = vendorIsSample;
    // Map: normalizedDish -> { displayName, date -> totalQty }
    final dishByDate = <String, Map<String, num>>{};
    final displayNames = <String, String>{};
    final allReportedDates = <String>{};

    for (final row in confirmedSales) {
      if (row['is_sample_data'] == true) anySample = true;
      final rawDish = (row['dish'] ?? row['dish_name_snapshot'] ?? '')
          .toString()
          .trim();
      final dateStr = (row['date'] ?? '').toString().trim();
      final qty = (row['quantity'] as num?) ?? 0;
      if (rawDish.isEmpty || dateStr.isEmpty || qty <= 0) continue;

      final key = rawDish.toLowerCase();
      displayNames.putIfAbsent(key, () => rawDish);
      allReportedDates.add(dateStr);
      dishByDate.putIfAbsent(key, () => {});
      dishByDate[key]![dateStr] = (dishByDate[key]![dateStr] ?? 0) + qty;
    }

    final forecasts = <DishForecast>[];
    for (final entry in dishByDate.entries) {
      final dishKey = entry.key;
      final dateMap = entry.value;
      final sortedDates = dateMap.keys.toList()..sort((a, b) => b.compareTo(a));

      final sameWeekdayQtys = <num>[];
      final allQtys = <num>[];

      for (final dStr in sortedDates) {
        final q = dateMap[dStr]!;
        allQtys.add(q);
        final parsed = DateTime.tryParse(dStr);
        if (parsed != null && parsed.weekday == targetWd) {
          sameWeekdayQtys.add(q);
        }
      }

      final overallAvg = allQtys.isEmpty
          ? 0.0
          : allQtys.reduce((a, b) => a + b) / allQtys.length;

      double predicted;
      String note;
      if (sameWeekdayQtys.isNotEmpty) {
        // Weighted average of up to 3 most recent matching weekdays: weights 3, 2, 1
        const weights = [3.0, 2.0, 1.0];
        double wSum = 0;
        double valSum = 0;
        final count = math.min(sameWeekdayQtys.length, 3);
        for (var i = 0; i < count; i++) {
          valSum += sameWeekdayQtys[i] * weights[i];
          wSum += weights[i];
        }
        predicted = valSum / wSum;
        note =
            'Weighted avg of last $count ${weekdayName(targetWd)}(s) [3:2:1]. Missing days excluded.';
      } else {
        predicted = overallAvg;
        note =
            'No prior ${weekdayName(targetWd)} data — using avg across ${allQtys.length} reported day(s).';
      }

      final predInt = math.max(1, predicted.round());
      final spread = math.max(2, (predInt * 0.15).round());

      final conf = sameWeekdayQtys.length >= 4
          ? ForecastConfidence.high
          : sameWeekdayQtys.length >= 2
              ? ForecastConfidence.medium
              : ForecastConfidence.low;

      forecasts.add(
        DishForecast(
          dishName: displayNames[dishKey]!,
          forecastDate: forecastDateStr,
          predictedQuantity: predInt,
          rangeLow: math.max(1, predInt - spread),
          rangeHigh: predInt + spread,
          comparableDaysCount: sameWeekdayQtys.length,
          totalReportedDays: allQtys.length,
          lastSameWeekdayQty:
              sameWeekdayQtys.isNotEmpty ? sameWeekdayQtys.first : null,
          overallReportedAvg: overallAvg,
          confidence: conf,
          modelVersion: currentModelVersion,
          isSampleData: anySample,
          explanationNote: note,
        ),
      );
    }

    forecasts.sort((a, b) => b.predictedQuantity.compareTo(a.predictedQuantity));

    ForecastConfidence overallConf = ForecastConfidence.low;
    if (forecasts.isNotEmpty) {
      final maxComparable = forecasts
          .map((f) => f.comparableDaysCount)
          .reduce(math.max);
      overallConf = maxComparable >= 4
          ? ForecastConfidence.high
          : maxComparable >= 2
              ? ForecastConfidence.medium
              : ForecastConfidence.low;
    }

    return DemandForecastSummary(
      forecastDate: forecastDateStr,
      targetWeekday: targetWd,
      modelVersion: currentModelVersion,
      isSampleData: anySample,
      totalReportedDays: allReportedDates.length,
      overallConfidence: overallConf,
      dishes: forecasts,
    );
  }
}

// -----------------------------------------------------------------------------
// DEMO SAMPLE STORE (Only active in explicit "Preview Demo" mode without login)
// -----------------------------------------------------------------------------

const String kDemoVendorId = 'demo-vendor-001';
final ValueNotifier<String?> demoModeRoleNotifier = ValueNotifier<String?>(null);

Stream<T> _valueStream<T>(ValueNotifier<T> notifier) {
  late StreamController<T> controller;
  void listener() {
    if (!controller.isClosed) controller.add(notifier.value);
  }

  controller = StreamController<T>.broadcast(
    onListen: () {
      controller.add(notifier.value);
      notifier.addListener(listener);
    },
    onCancel: () {
      notifier.removeListener(listener);
    },
  );
  return controller.stream;
}

class DemoSampleStore {
  DemoSampleStore._();
  static bool _initialized = false;

  static late ValueNotifier<List<Map<String, dynamic>>> vendorsNotifier;
  static late ValueNotifier<List<Map<String, dynamic>>> menuNotifier;
  static late ValueNotifier<List<Map<String, dynamic>>> salesNotifier;
  static late ValueNotifier<List<Map<String, dynamic>>> expensesNotifier;
  static late ValueNotifier<List<Map<String, dynamic>>> questionsNotifier;
  static late ValueNotifier<List<RatingModel>> ratingsNotifier;

  static void ensureInitialized() {
    if (_initialized) return;
    _initialized = true;
    final today = todayDateString();
    final nowIso = DateTime.now().toIso8601String();

    vendorsNotifier = ValueNotifier([
      {
        'id': kDemoVendorId,
        'owner_id': 'demo-owner-001',
        'name': 'Raju Misal & Chai Corner (Demo)',
        'category': 'chaat',
        'address': 'FC Road Corner, Near Vaishali, Pune',
        'status': 'open',
        'is_sample_data': true,
        'tagline': 'Hot spicy kat misal & cutting chai since 2016',
        'accent_hex': 'E42320',
        'hero_items': [
          {
            'emoji': 'px:misal',
            'title': 'Kolhapuri Misal',
            'subtitle': 'Extra farsan + 2 pav · ₹60',
          },
          {
            'emoji': 'px:vadapav',
            'title': 'Crispy Vada Pav',
            'subtitle': 'With green chutney · ₹20',
          },
          {
            'emoji': 'px:chai',
            'title': 'Adrak Cutting Chai',
            'subtitle': 'Fresh ginger · ₹15',
          },
        ],
        'card_config': const VendorCardConfig(
          stampText: 'SAMPLE DEMO',
          timings: '7:30 AM – 10:30 PM',
          story:
              'Demo stall seeded with 21 days of sample history for Khana Khabar live testing.',
          mascot: PixelSprite.misal,
          spiceLevel: 4,
          acceptsUpi: true,
          acceptsCash: true,
          hygieneNote: 'Filtered water & fresh sunflower oil',
        ).toJson(),
      },
      {
        'id': 'demo-vendor-002',
        'owner_id': 'demo-owner-002',
        'name': 'Sharma Samosa & Jalebi (Demo)',
        'category': 'snacks',
        'address': 'Laxmi Road Chowk, Pune',
        'status': 'open',
        'is_sample_data': true,
        'tagline': 'Garam desi ghee jalebi & Punjabi samosa',
        'accent_hex': 'FFC23D',
        'hero_items': [
          {
            'emoji': 'px:samosa',
            'title': 'Punjabi Samosa',
            'subtitle': 'With tamarind chutney · ₹30',
          },
        ],
      },
    ]);

    menuNotifier = ValueNotifier([
      {
        'id': 'demo-menu-1',
        'vendor_id': kDemoVendorId,
        'name': 'Misal Pav',
        'price': 60,
        'availability': 'available',
        'updated_at': nowIso,
      },
      {
        'id': 'demo-menu-2',
        'vendor_id': kDemoVendorId,
        'name': 'Vada Pav',
        'price': 20,
        'availability': 'almost_sold_out',
        'updated_at': nowIso,
      },
      {
        'id': 'demo-menu-3',
        'vendor_id': kDemoVendorId,
        'name': 'Cutting Chai',
        'price': 15,
        'availability': 'available',
        'updated_at': nowIso,
      },
      {
        'id': 'demo-menu-4',
        'vendor_id': kDemoVendorId,
        'name': 'Kanda Bhaji',
        'price': 35,
        'availability': 'sold_out',
        'updated_at': nowIso,
      },
    ]);

    final sampleMenu =
        menuNotifier.value.map((e) => MenuItemModel.fromMap(e)).toList();
    final historicalSales = DemandPredictorEngine.buildLabelledSampleHistory(
      menu: sampleMenu,
    );
    salesNotifier = ValueNotifier([
      {
        'id': 'demo-sale-today-1',
        'vendor_id': kDemoVendorId,
        'dish': 'Misal Pav',
        'quantity': 38,
        'amount': 2280,
        'date': today,
        'source': 'bolke_hisaab',
        'is_sample_data': true,
      },
      {
        'id': 'demo-sale-today-2',
        'vendor_id': kDemoVendorId,
        'dish': 'Cutting Chai',
        'quantity': 55,
        'amount': 825,
        'date': today,
        'source': 'bolke_hisaab',
        'is_sample_data': true,
      },
      ...historicalSales,
    ]);

    expensesNotifier = ValueNotifier([
      {
        'id': 'demo-exp-1',
        'vendor_id': kDemoVendorId,
        'item': 'Cooking Oil',
        'quantity': 5,
        'unit': 'litre',
        'amount': 720,
        'date': today,
        'source': 'bolke_hisaab',
        'is_sample_data': true,
      },
      {
        'id': 'demo-exp-2',
        'vendor_id': kDemoVendorId,
        'item': 'Onions (Pyaaz)',
        'quantity': 6,
        'unit': 'kg',
        'amount': 240,
        'date': today,
        'source': 'bolke_hisaab',
        'is_sample_data': true,
      },
      {
        'id': 'demo-exp-3',
        'vendor_id': kDemoVendorId,
        'item': 'Pav & Farsan',
        'quantity': 4,
        'unit': 'kg',
        'amount': 480,
        'date': dateStringFor(DateTime.now().subtract(const Duration(days: 1))),
        'source': 'bolke_hisaab',
        'is_sample_data': true,
      },
    ]);

    questionsNotifier = ValueNotifier([
      {
        'id': 'demo-q-1',
        'vendor_id': kDemoVendorId,
        'customer_id': 'demo-cust-1',
        'text': 'Is Vada Pav still available right now?',
        'status': 'pending',
        'reply': null,
        'created_at': nowIso,
      },
      {
        'id': 'demo-q-2',
        'vendor_id': kDemoVendorId,
        'customer_id': 'demo-cust-2',
        'text': 'Do you accept UPI / GPay?',
        'status': 'answered',
        'reply': 'Yes, UPI and Cash both accepted!',
        'created_at': nowIso,
      },
    ]);

    ratingsNotifier = ValueNotifier([
      RatingModel(
        id: 'r-1',
        vendorId: kDemoVendorId,
        stars: 5,
        comment: 'Super spicy misal & quick service!',
        date: today,
      ),
      RatingModel(
        id: 'r-2',
        vendorId: kDemoVendorId,
        stars: 4,
        comment: 'Fresh pav and hot ginger chai',
        date: dateStringFor(DateTime.now().subtract(const Duration(days: 1))),
      ),
      RatingModel(
        id: 'r-3',
        vendorId: kDemoVendorId,
        stars: 5,
        comment: 'Great value for ₹60',
        date: dateStringFor(DateTime.now().subtract(const Duration(days: 2))),
      ),
    ]);
  }

  static bool isDemoVendor(String vendorId) =>
      vendorId == kDemoVendorId || vendorId.startsWith('demo-vendor-');

  static VendorModel get demoVendor {
    ensureInitialized();
    return VendorModel.fromMap(vendorsNotifier.value.first);
  }
}

// -----------------------------------------------------------------------------
// SUPABASE SERVICES
// -----------------------------------------------------------------------------

class ProfileService {
  static Future<String?> fetchRole(String userId) async {
    final rows =
        await supabase.from('profiles').select().eq('id', userId).limit(1);
    if (rows.isEmpty) return null;
    return rows.first['role'] as String?;
  }

  static Future<void> createProfile(String userId, String role) async {
    await supabase.from('profiles').upsert({
      'id': userId,
      'role': role,
    });
  }
}

class VendorService {
  static Future<VendorModel?> fetchMyVendor(String ownerId) async {
    final rows = await supabase
        .from('vendors')
        .select()
        .eq('owner_id', ownerId)
        .limit(1);
    if (rows.isEmpty) return null;
    return VendorModel.fromMap(rows.first);
  }

  static Future<VendorModel> createVendor({
    required String ownerId,
    required String name,
    required String category,
    required String address,
    required bool isSampleData,
    String tagline = '',
    double? latitude,
    double? longitude,
  }) async {
    final row = await supabase
        .from('vendors')
        .insert({
          'owner_id': ownerId,
          'name': name,
          'category': category,
          'address': address,
          'status': 'closed',
          'is_sample_data': isSampleData,
          'tagline': tagline,
          'accent_hex': 'E42320',
          'hero_items': <Map<String, dynamic>>[],
          'latitude': latitude,
          'longitude': longitude,
        })
        .select()
        .single();
    return VendorModel.fromMap(row);
  }

  static Future<void> setStatus(String vendorId, bool isOpen) async {
    if (DemoSampleStore.isDemoVendor(vendorId)) {
      DemoSampleStore.ensureInitialized();
      DemoSampleStore.vendorsNotifier.value =
          DemoSampleStore.vendorsNotifier.value
              .map((v) => v['id'] == vendorId
                  ? {...v, 'status': isOpen ? 'open' : 'closed'}
                  : v)
              .toList();
      return;
    }
    await supabase
        .from('vendors')
        .update({'status': isOpen ? 'open' : 'closed'}).eq('id', vendorId);
  }

  static Future<void> updateCard({
    required String vendorId,
    required String tagline,
    required String accentHex,
    required List<HeroItem> heroItems,
    required VendorCardConfig cardConfig,
  }) async {
    final cleanHeroes = HeroItem.listToJson(heroItems);
    if (DemoSampleStore.isDemoVendor(vendorId)) {
      DemoSampleStore.ensureInitialized();
      DemoSampleStore.vendorsNotifier.value =
          DemoSampleStore.vendorsNotifier.value
              .map((v) => v['id'] == vendorId
                  ? {
                      ...v,
                      'tagline': tagline,
                      'accent_hex': accentHex,
                      'hero_items': cleanHeroes,
                      'card_config': cardConfig.toJson(),
                    }
                  : v)
              .toList();
      return;
    }
    try {
      await supabase.from('vendors').update({
        'tagline': tagline,
        'accent_hex': accentHex,
        'hero_items': cleanHeroes,
        'card_config': cardConfig.toJson(),
      }).eq('id', vendorId);
    } on PostgrestException catch (e) {
      if (e.message.contains('card_config')) {
        final packed = [
          ...cleanHeroes,
          {
            'emoji': '__cfg__',
            'title': '__card_config__',
            'subtitle': jsonEncode(cardConfig.toJson()),
          },
        ];
        await supabase.from('vendors').update({
          'tagline': tagline,
          'accent_hex': accentHex,
          'hero_items': packed,
        }).eq('id', vendorId);
      } else {
        rethrow;
      }
    }
  }

  static Future<void> updateLocation({
    required String vendorId,
    required double latitude,
    required double longitude,
  }) async {
    await supabase.from('vendors').update({
      'latitude': latitude,
      'longitude': longitude,
    }).eq('id', vendorId);
  }

  static Stream<List<Map<String, dynamic>>> vendorsStream() {
    if (demoModeRoleNotifier.value != null) {
      DemoSampleStore.ensureInitialized();
      return _valueStream(DemoSampleStore.vendorsNotifier);
    }
    return supabase
        .from('vendors')
        .stream(primaryKey: ['id']).order('status');
  }
}

class MenuService {
  static Stream<List<Map<String, dynamic>>> menuStream(String vendorId) {
    if (DemoSampleStore.isDemoVendor(vendorId)) {
      DemoSampleStore.ensureInitialized();
      return _valueStream(DemoSampleStore.menuNotifier);
    }
    return supabase
        .from('menu_items')
        .stream(primaryKey: ['id'])
        .eq('vendor_id', vendorId)
        .order('updated_at');
  }

  static Future<List<MenuItemModel>> fetchMenu(String vendorId) async {
    if (DemoSampleStore.isDemoVendor(vendorId)) {
      DemoSampleStore.ensureInitialized();
      return DemoSampleStore.menuNotifier.value
          .where((m) => m['vendor_id'] == vendorId)
          .map((e) => MenuItemModel.fromMap(e))
          .toList();
    }
    final rows = await supabase
        .from('menu_items')
        .select()
        .eq('vendor_id', vendorId)
        .order('updated_at');
    return rows.map((e) => MenuItemModel.fromMap(e)).toList();
  }

  static Future<void> addItem({
    required String vendorId,
    required String name,
    required num price,
  }) async {
    if (DemoSampleStore.isDemoVendor(vendorId)) {
      DemoSampleStore.ensureInitialized();
      DemoSampleStore.menuNotifier.value = [
        ...DemoSampleStore.menuNotifier.value,
        {
          'id': 'demo-menu-${DateTime.now().millisecondsSinceEpoch}',
          'vendor_id': vendorId,
          'name': name,
          'price': price,
          'availability': 'available',
          'updated_at': DateTime.now().toIso8601String(),
        },
      ];
      return;
    }
    await supabase.from('menu_items').insert({
      'vendor_id': vendorId,
      'name': name,
      'price': price,
      'availability': 'available',
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  static Future<void> updatePrice(String itemId, num price) async {
    if (itemId.startsWith('demo-menu-')) {
      DemoSampleStore.ensureInitialized();
      DemoSampleStore.menuNotifier.value = DemoSampleStore.menuNotifier.value
          .map((m) => m['id'] == itemId
              ? {
                  ...m,
                  'price': price,
                  'updated_at': DateTime.now().toIso8601String(),
                }
              : m)
          .toList();
      return;
    }
    await supabase.from('menu_items').update({
      'price': price,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', itemId);
  }

  static Future<void> updateAvailability(
    String itemId,
    MenuAvailability availability,
  ) async {
    if (itemId.startsWith('demo-menu-')) {
      DemoSampleStore.ensureInitialized();
      DemoSampleStore.menuNotifier.value = DemoSampleStore.menuNotifier.value
          .map((m) => m['id'] == itemId
              ? {
                  ...m,
                  'availability': availability.dbValue,
                  'updated_at': DateTime.now().toIso8601String(),
                }
              : m)
          .toList();
      return;
    }
    await supabase.from('menu_items').update({
      'availability': availability.dbValue,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', itemId);
  }

  static Future<void> deleteItem(String itemId) async {
    if (itemId.startsWith('demo-menu-')) {
      DemoSampleStore.ensureInitialized();
      DemoSampleStore.menuNotifier.value = DemoSampleStore.menuNotifier.value
          .where((m) => m['id'] != itemId)
          .toList();
      return;
    }
    await supabase.from('menu_items').delete().eq('id', itemId);
  }
}

class EntryService {
  static Future<void> saveEntries(
    String vendorId,
    List<ParsedEntry> entries, {
    bool isSampleData = false,
  }) async {
    if (DemoSampleStore.isDemoVendor(vendorId)) {
      DemoSampleStore.ensureInitialized();
      final newSales = <Map<String, dynamic>>[];
      final newExps = <Map<String, dynamic>>[];
      for (final e in entries) {
        final qty = num.tryParse(e.quantityCtrl.text.trim());
        final amt = num.tryParse(e.amountCtrl.text.trim());
        final date = e.dateCtrl.text.trim().isEmpty
            ? todayDateString()
            : e.dateCtrl.text.trim();
        if (e.type == 'expense') {
          newExps.add({
            'id': 'demo-exp-${DateTime.now().microsecondsSinceEpoch}',
            'vendor_id': vendorId,
            'item': e.nameCtrl.text.trim(),
            'quantity': qty,
            'unit': e.unitCtrl.text.trim(),
            'amount': amt,
            'date': date,
            'source': 'bolke_hisaab',
            'is_sample_data': true,
          });
        } else {
          newSales.add({
            'id': 'demo-sale-${DateTime.now().microsecondsSinceEpoch}',
            'vendor_id': vendorId,
            'dish': e.nameCtrl.text.trim(),
            'quantity': qty,
            'amount': amt,
            'date': date,
            'source': 'bolke_hisaab',
            'is_sample_data': true,
          });
        }
      }
      if (newSales.isNotEmpty) {
        DemoSampleStore.salesNotifier.value = [
          ...newSales,
          ...DemoSampleStore.salesNotifier.value,
        ];
      }
      if (newExps.isNotEmpty) {
        DemoSampleStore.expensesNotifier.value = [
          ...newExps,
          ...DemoSampleStore.expensesNotifier.value,
        ];
      }
      return;
    }
    final nowIso = DateTime.now().toIso8601String();
    for (final e in entries) {
      final quantity = num.tryParse(e.quantityCtrl.text.trim());
      final amount = num.tryParse(e.amountCtrl.text.trim());
      final date = e.dateCtrl.text.trim().isEmpty
          ? todayDateString()
          : e.dateCtrl.text.trim();
      final source = e.usedOfflineFallback ? 'manual_offline' : 'bolke_hisaab';

      if (e.type == 'expense') {
        final fullPayload = {
          'vendor_id': vendorId,
          'item': e.nameCtrl.text.trim(),
          'quantity': quantity,
          'unit': e.unitCtrl.text.trim(),
          'amount': amount,
          'date': date,
          'source': source,
          'confirmed_at': nowIso,
          'original_transcript': e.originalTranscript,
          'notes': e.noteCtrl.text.trim(),
          'is_sample_data': isSampleData,
        };
        try {
          await supabase.from('expenses').insert(fullPayload);
        } on PostgrestException {
          await supabase.from('expenses').insert({
            'vendor_id': vendorId,
            'item': e.nameCtrl.text.trim(),
            'quantity': quantity,
            'unit': e.unitCtrl.text.trim(),
            'amount': amount,
            'date': date,
            'source': 'gemini_parsed',
            'confirmed_at': nowIso,
          });
        }
      } else {
        final fullPayload = {
          'vendor_id': vendorId,
          'dish': e.nameCtrl.text.trim(),
          'dish_id': e.dishId,
          'quantity': quantity,
          'amount': amount,
          'date': date,
          'source': source,
          'confirmed_at': nowIso,
          'original_transcript': e.originalTranscript,
          'notes': e.noteCtrl.text.trim(),
          'is_sample_data': isSampleData,
        };
        try {
          await supabase.from('sales').insert(fullPayload);
        } on PostgrestException {
          await supabase.from('sales').insert({
            'vendor_id': vendorId,
            'dish': e.nameCtrl.text.trim(),
            'quantity': quantity,
            'amount': amount,
            'date': date,
            'source': 'gemini_parsed',
            'confirmed_at': nowIso,
          });
        }
      }
    }
  }

  static Future<List<Map<String, dynamic>>> fetchTodaySales(
    String vendorId,
  ) async {
    if (DemoSampleStore.isDemoVendor(vendorId)) {
      DemoSampleStore.ensureInitialized();
      return DemoSampleStore.salesNotifier.value
          .where((s) => s['date'] == todayDateString())
          .toList();
    }
    return supabase
        .from('sales')
        .select()
        .eq('vendor_id', vendorId)
        .eq('date', todayDateString());
  }

  static Future<List<Map<String, dynamic>>> fetchTodayExpenses(
    String vendorId,
  ) async {
    if (DemoSampleStore.isDemoVendor(vendorId)) {
      DemoSampleStore.ensureInitialized();
      return DemoSampleStore.expensesNotifier.value
          .where((e) => e['date'] == todayDateString())
          .toList();
    }
    return supabase
        .from('expenses')
        .select()
        .eq('vendor_id', vendorId)
        .eq('date', todayDateString());
  }

  static Future<List<Map<String, dynamic>>> fetchRecentSales(
    String vendorId, {
    int days = 60,
  }) async {
    final since = dateStringFor(
      DateTime.now().subtract(Duration(days: days)),
    );
    if (DemoSampleStore.isDemoVendor(vendorId)) {
      DemoSampleStore.ensureInitialized();
      return DemoSampleStore.salesNotifier.value
          .where((s) => (s['date'] ?? '').toString().compareTo(since) >= 0)
          .toList();
    }
    return supabase
        .from('sales')
        .select()
        .eq('vendor_id', vendorId)
        .gte('date', since)
        .order('date', ascending: false);
  }

  static Future<List<Map<String, dynamic>>> fetchRecentExpenses(
    String vendorId, {
    int days = 60,
  }) async {
    final since = dateStringFor(
      DateTime.now().subtract(Duration(days: days)),
    );
    if (DemoSampleStore.isDemoVendor(vendorId)) {
      DemoSampleStore.ensureInitialized();
      return DemoSampleStore.expensesNotifier.value
          .where((e) => (e['date'] ?? '').toString().compareTo(since) >= 0)
          .toList();
    }
    return supabase
        .from('expenses')
        .select()
        .eq('vendor_id', vendorId)
        .gte('date', since)
        .order('date', ascending: false);
  }
}

class QuestionService {
  static Stream<List<Map<String, dynamic>>> inboxStream(String vendorId) {
    if (DemoSampleStore.isDemoVendor(vendorId)) {
      DemoSampleStore.ensureInitialized();
      return _valueStream(DemoSampleStore.questionsNotifier);
    }
    return supabase
        .from('questions')
        .stream(primaryKey: ['id'])
        .eq('vendor_id', vendorId)
        .order('created_at');
  }

  static Future<void> ask({
    required VendorModel vendor,
    required String customerId,
    required String text,
  }) async {
    if (DemoSampleStore.isDemoVendor(vendor.id)) {
      DemoSampleStore.ensureInitialized();
      DemoSampleStore.questionsNotifier.value = [
        ...DemoSampleStore.questionsNotifier.value,
        {
          'id': 'demo-q-${DateTime.now().millisecondsSinceEpoch}',
          'vendor_id': vendor.id,
          'customer_id': customerId,
          'text': text,
          'status': 'pending',
          'reply': null,
          'created_at': DateTime.now().toIso8601String(),
        },
      ];
      return;
    }
    await supabase.from('questions').insert({
      'vendor_id': vendor.id,
      'customer_id': customerId,
      'text': text,
      'status': 'pending',
    });
    await NotificationService.create(
      userId: vendor.ownerId,
      vendorId: vendor.id,
      kind: NotificationKind.question,
      title: tr('New question', 'नया प्रश्न'),
      body: text,
    );
  }

  static Future<void> reply({
    required QuestionModel question,
    required String vendorName,
    required String replyText,
  }) async {
    if (question.id.startsWith('demo-q-')) {
      DemoSampleStore.ensureInitialized();
      DemoSampleStore.questionsNotifier.value =
          DemoSampleStore.questionsNotifier.value
              .map((q) => q['id'] == question.id
                  ? {
                      ...q,
                      'status': 'answered',
                      'reply': replyText,
                      'answered_at': DateTime.now().toIso8601String(),
                    }
                  : q)
              .toList();
      return;
    }
    await supabase.from('questions').update({
      'status': 'answered',
      'reply': replyText,
      'answered_at': DateTime.now().toIso8601String(),
    }).eq('id', question.id);
    await NotificationService.create(
      userId: question.customerId,
      vendorId: question.vendorId,
      kind: NotificationKind.reply,
      title: tr('$vendorName replied', '$vendorName ने जवाब दिया'),
      body: replyText,
    );
  }
}

class RatingService {
  static Future<List<RatingModel>> fetchForVendor(String vendorId) async {
    if (DemoSampleStore.isDemoVendor(vendorId)) {
      DemoSampleStore.ensureInitialized();
      return DemoSampleStore.ratingsNotifier.value
          .where((r) => r.vendorId == vendorId)
          .toList();
    }
    final rows =
        await supabase.from('ratings').select().eq('vendor_id', vendorId);
    return rows.map((e) => RatingModel.fromMap(e)).toList();
  }

  static Future<String?> submit({
    required String vendorId,
    required String customerId,
    required int stars,
    required String? comment,
  }) async {
    if (DemoSampleStore.isDemoVendor(vendorId)) {
      DemoSampleStore.ensureInitialized();
      DemoSampleStore.ratingsNotifier.value = [
        RatingModel(
          id: 'r-${DateTime.now().millisecondsSinceEpoch}',
          vendorId: vendorId,
          stars: stars,
          comment: comment,
          date: todayDateString(),
        ),
        ...DemoSampleStore.ratingsNotifier.value,
      ];
      return null;
    }
    try {
      await supabase.from('ratings').insert({
        'vendor_id': vendorId,
        'customer_id': customerId,
        'stars': stars,
        'comment': comment,
        'date': todayDateString(),
      });
      return null;
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        return tr(
          'You have already rated this vendor today.',
          'आपने आज पहले ही रेटिंग दे दी है।',
        );
      }
      return e.message;
    }
  }
}

class NotificationService {
  static Stream<List<NotificationModel>> streamForUser(String userId) {
    return supabase
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('created_at')
        .map((rows) => rows.map((e) => NotificationModel.fromMap(e)).toList());
  }

  static Future<void> create({
    required String userId,
    String? vendorId,
    required NotificationKind kind,
    required String title,
    required String body,
  }) async {
    try {
      await supabase.from('notifications').insert({
        'user_id': userId,
        'vendor_id': vendorId,
        'type': kind.dbValue,
        'title': title,
        'body': body,
        'is_read': false,
      });
    } catch (_) {}
  }

  static Future<void> markRead(String id) async {
    await supabase.from('notifications').update({'is_read': true}).eq('id', id);
  }

  static Future<void> markAllRead(String userId) async {
    await supabase
        .from('notifications')
        .update({'is_read': true})
        .eq('user_id', userId)
        .eq('is_read', false);
  }
}

class LocationService {
  static Future<Position?> requestAndGetPosition() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return null;

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 8),
        ),
      );
    } catch (_) {
      return null;
    }
  }

  static double distanceKm(double lat1, double lng1, double lat2, double lng2) {
    return Geolocator.distanceBetween(lat1, lng1, lat2, lng2) / 1000.0;
  }

  static Future<LocationPermission> currentPermission() =>
      Geolocator.checkPermission();
}

class VendorStats {
  final int salesCount;
  final num salesAmount;
  final int expensesCount;
  final num expensesAmount;
  final int pendingQuestions;
  final double? overallAvg;
  final int overallCount;
  final double? todayAvg;
  final int todayCount;
  final List<Map<String, dynamic>> salesRows;
  final List<Map<String, dynamic>> expenseRows;

  VendorStats({
    required this.salesCount,
    required this.salesAmount,
    required this.expensesCount,
    required this.expensesAmount,
    required this.pendingQuestions,
    required this.overallAvg,
    required this.overallCount,
    required this.todayAvg,
    required this.todayCount,
    required this.salesRows,
    required this.expenseRows,
  });

  num get netProfit => salesAmount - expensesAmount;
}

Future<VendorStats> loadVendorStats(String vendorId) async {
  final sales = await EntryService.fetchTodaySales(vendorId);
  final expenses = await EntryService.fetchTodayExpenses(vendorId);
  final List<dynamic> questions = DemoSampleStore.isDemoVendor(vendorId)
      ? DemoSampleStore.questionsNotifier.value
          .where((q) => q['status'] == 'pending')
          .toList()
      : await supabase
          .from('questions')
          .select()
          .eq('vendor_id', vendorId)
          .eq('status', 'pending');
  final ratings = await RatingService.fetchForVendor(vendorId);
  final today = todayDateString();

  num salesAmount = 0;
  for (final s in sales) {
    salesAmount += (s['amount'] ?? 0) as num;
  }
  num expensesAmount = 0;
  for (final e in expenses) {
    expensesAmount += (e['amount'] ?? 0) as num;
  }

  final todayRatings = ratings.where((r) => r.date == today).toList();
  double? overallAvg;
  if (ratings.isNotEmpty) {
    overallAvg =
        ratings.map((r) => r.stars).reduce((a, b) => a + b) / ratings.length;
  }
  double? todayAvg;
  if (todayRatings.isNotEmpty) {
    todayAvg = todayRatings.map((r) => r.stars).reduce((a, b) => a + b) /
        todayRatings.length;
  }

  return VendorStats(
    salesCount: sales.length,
    salesAmount: salesAmount,
    expensesCount: expenses.length,
    expensesAmount: expensesAmount,
    pendingQuestions: questions.length,
    overallAvg: overallAvg,
    overallCount: ratings.length,
    todayAvg: todayAvg,
    todayCount: todayRatings.length,
    salesRows: sales,
    expenseRows: expenses,
  );
}

// -----------------------------------------------------------------------------
// GEMINI SERVICE (Key/Proxy Aware + Bolke Hisaab + Advisor + Forecast + Chat)
// -----------------------------------------------------------------------------

class AssistantReply {
  final String answer;
  final bool foundInMenu;
  final bool usedFallback;
  final String? diagnostic;

  const AssistantReply({
    required this.answer,
    required this.foundInMenu,
    this.usedFallback = false,
    this.diagnostic,
  });
}

class GeminiService {
  static String get currentKey => runtimeGeminiKeyNotifier.value.trim();
  static String get currentProxyUrl => runtimeGeminiProxyNotifier.value.trim();

  static bool get hasValidKey =>
      (currentKey.startsWith('AIza') || currentKey.startsWith('AQ.')) &&
      currentKey.length > 20;

  static bool get isConfigured => currentProxyUrl.isNotEmpty || hasValidKey;

  static Future<String> _callGemini({
    required String systemInstruction,
    required String userText,
    bool expectJson = true,
  }) async {
    if (!isConfigured) {
      throw Exception(
        'Gemini API key not configured. Add an AQ. or AIza key via --dart-define=GEMINI_API_KEY=... or Settings -> AI Connection.',
      );
    }

    final payload = {
      'system_instruction': {
        'parts': [
          {'text': systemInstruction}
        ]
      },
      'contents': [
        {
          'role': 'user',
          'parts': [
            {'text': userText}
          ]
        }
      ],
      'generationConfig': {
        'temperature': 0.25,
        if (expectJson) 'responseMimeType': 'application/json',
      },
    };

    // Prefer server-side proxy if configured (keeps Gemini secrets server-side).
    // If proxy is missing its server env key (503) and user supplied a local
    // session key in Settings, fall through cleanly to the session key.
    if (currentProxyUrl.isNotEmpty) {
      final token = supabase.auth.currentSession?.accessToken;
      final proxyUri = currentProxyUrl.startsWith('/')
          ? Uri.base.resolve(currentProxyUrl)
          : Uri.parse(currentProxyUrl);
      final res = await http
          .post(
            proxyUri,
            headers: {
              'Content-Type': 'application/json',
              if (token != null) 'Authorization': 'Bearer $token',
            },
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 20));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        if (decoded['text'] != null) return decoded['text'].toString();
        return _extractCandidateText(decoded);
      }
      if (!(res.statusCode == 503 && hasValidKey)) {
        throw Exception('Gemini Proxy ${res.statusCode}: ${res.body}');
      }
    }

    final body = jsonEncode(payload);
    Exception? lastError;
    for (final model in _geminiFallbackModels) {
      try {
        final response = await http
            .post(
              _geminiUriFor(model),
              headers: {
                'Content-Type': 'application/json',
                'x-goog-api-key': currentKey,
              },
              body: body,
            )
            .timeout(const Duration(seconds: 15));

        if (response.statusCode == 404) {
          lastError = Exception('Model $model unavailable (404).');
          continue;
        }
        if (response.statusCode != 200) {
          throw Exception(
            'Gemini API ${response.statusCode}: ${response.body}',
          );
        }

        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        return _extractCandidateText(decoded);
      } on TimeoutException {
        throw Exception('Gemini request timed out after 15 seconds.');
      }
    }
    throw lastError ?? Exception('All Gemini models failed.');
  }

  static String _extractCandidateText(Map<String, dynamic> decoded) {
    final candidates = decoded['candidates'] as List<dynamic>?;
    if (candidates == null || candidates.isEmpty) {
      throw Exception('Gemini returned no candidates.');
    }
    final parts =
        (candidates.first['content']?['parts'] as List<dynamic>?) ?? [];
    return parts
        .where((p) => p is! Map || p['thought'] != true)
        .map((p) => (p is Map ? (p['text'] ?? '') : '').toString())
        .join();
  }

  static String stripCodeFence(String raw) {
    var t = raw.trim();
    if (t.startsWith('```')) {
      t = t.replaceFirst(RegExp(r'^```[a-zA-Z]*\n?'), '');
      if (t.endsWith('```')) {
        t = t.substring(0, t.length - 3);
      }
    }
    return t.trim();
  }

  /// Bolke Hisaab structured extraction grounded in vendor menu & transcript.
  static Future<List<ParsedEntry>> parseEntry(
    String vendorText, {
    List<MenuItemModel> menu = const [],
    String languageHint = 'Hindi/English/Marathi',
  }) async {
    final menuNames = menu.isEmpty
        ? 'No menu items saved yet.'
        : menu.map((m) => '${m.name} (₹${m.price})').join(', ');

    final systemInstruction = '''
You are Bolke Hisaab, an accurate bookkeeping assistant for an Indian street-food vendor.
Input language may be Hindi, English, Hinglish, or Marathi ($languageHint).
Vendor's menu items (for reference if a dish is mentioned): $menuNames
Today's date is ${todayDateString()}.

Return ONLY a JSON array (no markdown). Each element must have these exact keys:
  "type": "sale" or "expense"
  "item_name": dish name (for sale) or ingredient/expense name (for expense)
  "quantity": number or null if unclear/missing
  "unit": short unit ("plate", "kg", "litre", "pcs", etc.) or null
  "amount": total rupee amount as number or null if unclear/missing
  "date": "YYYY-MM-DD" (default "${todayDateString()}" unless user mentioned yesterday/specific date)
  "note": short ambiguity/missing-field question in simple words if anything is uncertain, else ""

Strict rules:
- NEVER guess or fabricate a missing price, quantity, or dish. Set missing numbers to null and explain in "note".
- Multiple items in one sentence must become multiple objects in the JSON array.
- If the vendor says "5 kg pyaaz 40 rupaye kilo", compute total amount = 200 and note "5 kg × ₹40/kg = ₹200".
''';

    final raw = await _callGemini(
      systemInstruction: systemInstruction,
      userText: vendorText,
    );
    return KhataSchemaValidator.parseAndValidate(
      raw,
      originalTranscript: vendorText,
      menu: menu,
    );
  }

  /// Business Advisor: converts deterministic metrics into super-easy, friendly
  /// street-vendor advice with a relatable Raju Bhaiya example!
  static Future<AdvisorResponse> askBusinessAdvisor({
    required VendorModel vendor,
    required AdvisorMetricsSummary metrics,
    required List<MenuItemModel> menu,
    required String question,
    required bool isHindi,
  }) async {
    if (!isConfigured) {
      return AdvisorMetricsEngine.buildOfflineSummary(
        vendor: vendor,
        m: metrics,
        isHindi: isHindi,
      );
    }

    final menuStr = menu.isEmpty
        ? 'No menu items saved.'
        : menu.map((m) => '${m.name}: ₹${m.price} (${m.availability.dbValue})').join('; ');

    final systemInstruction = '''
You are Khana Khabar's Business Advisor helping "${vendor.name}" (an Indian street-food vendor).
Speak in VERY SIMPLE, warm, everyday ${isHindi ? 'Hindi (Devanagari)' : 'English/simple Hinglish'} that a busy thela owner understands in 10 seconds. Avoid corporate/finance jargon!

STRICT DATA ISOLATION & HONESTY:
Here are THIS vendor's ONLY verified numbers (calculated deterministically in code):
${jsonEncode(metrics.toCompactJson())}
Vendor menu: $menuStr

RULES:
1. Measured facts MUST come ONLY from the JSON above. Never invent numbers, profits, or ratings.
2. If data is empty or low (sufficiency = "empty" or "low"), honestly say data is limited and suggest logging a few days first.
3. Never guarantee financial outcomes. Note that rent/labour/overheads may not be included.
4. ALWAYS include a super easy, relatable story example about "Raju Bhaiya" (a fictional street-food vendor) in "raju_example_story" so the vendor immediately understands the concept in real life! Label it as an illustrative example.

Return ONLY a JSON object with these exact keys:
  "headline": short encouraging 1-line summary
  "measured_facts": array of 2-4 simple factual bullet strings strictly from the JSON
  "practical_steps": array of 2-3 simple, actionable steps for today/tomorrow
  "raju_example_title": short title mentioning Raju Bhaiya (e.g. "Raju Bhaiya's Example (Illustrative)")
  "raju_example_story": 2-3 simple sentences explaining the advice through Raju Bhaiya's thela story
  "data_freshness_note": 1 sentence noting active days, latest date, and overhead disclaimer
''';

    try {
      final raw = await _callGemini(
        systemInstruction: systemInstruction,
        userText: question,
      );
      final decoded = jsonDecode(stripCodeFence(raw)) as Map<String, dynamic>;
      List<String> strList(dynamic v) =>
          v is List ? v.map((e) => e.toString()).toList() : <String>[];

      return AdvisorResponse(
        headline: (decoded['headline'] ?? 'Your Shop Advice').toString(),
        measuredFacts: strList(decoded['measured_facts']),
        practicalSteps: strList(decoded['practical_steps']),
        rajuExampleTitle: (decoded['raju_example_title'] ??
                (isHindi
                    ? 'राजू भैया का उदाहरण (समझने के लिए)'
                    : 'Raju Bhaiya\'s Example (Illustrative)'))
            .toString(),
        rajuExampleStory: (decoded['raju_example_story'] ?? '').toString(),
        dataFreshnessNote: (decoded['data_freshness_note'] ?? '').toString(),
        isLiveGemini: true,
      );
    } catch (_) {
      return AdvisorMetricsEngine.buildOfflineSummary(
        vendor: vendor,
        m: metrics,
        isHindi: isHindi,
      );
    }
  }

  /// Explains an already-calculated deterministic demand forecast in easy words.
  /// Never invents or changes predictedQuantity.
  static Future<DemandForecastSummary> explainDemandForecast({
    required VendorModel vendor,
    required DemandForecastSummary forecast,
    required bool isHindi,
  }) async {
    if (forecast.dishes.isEmpty) return forecast;

    final deterministicSummary = isHindi
        ? 'कल ${weekdayName(forecast.targetWeekday, isHindi: true)} (${forecast.forecastDate}) है। पिछले ${forecast.totalReportedDays} दिनों के पक्के रिकॉर्ड के आधार पर: ${forecast.dishes.take(3).map((d) => '${d.dishName} लगभग ${d.predictedQuantity} प्लेट').join(', ')}।${forecast.overallConfidence == ForecastConfidence.low ? ' (डेटा कम है — कृपया कम दिन के हिसाब से सावधानी से तैयारी करें।)' : ''}'
        : 'Tomorrow is ${weekdayName(forecast.targetWeekday)} (${forecast.forecastDate}). Based on ${forecast.totalReportedDays} recorded day(s): ${forecast.dishes.take(3).map((d) => '${d.dishName} ~${d.predictedQuantity} plates').join(', ')}.${forecast.overallConfidence == ForecastConfidence.low ? ' Low-data warning: treat this only as a rough guide.' : ''}';

    if (!isConfigured) {
      return DemandForecastSummary(
        forecastDate: forecast.forecastDate,
        targetWeekday: forecast.targetWeekday,
        modelVersion: forecast.modelVersion,
        isSampleData: forecast.isSampleData,
        totalReportedDays: forecast.totalReportedDays,
        overallConfidence: forecast.overallConfidence,
        dishes: forecast.dishes,
        geminiExplanation: deterministicSummary,
        isLiveGeminiExplanation: false,
      );
    }

    final compactDishes = forecast.dishes
        .take(5)
        .map((d) => {
              'dish': d.dishName,
              'predictedQuantity': d.predictedQuantity,
              'range': '${d.rangeLow}-${d.rangeHigh}',
              'sameWeekdayRecords': d.comparableDaysCount,
              'confidence': d.confidence.name,
            })
        .toList();

    try {
      final raw = await _callGemini(
        expectJson: false,
        systemInstruction: '''
Explain tomorrow's calculated prep forecast to street-food vendor "${vendor.name}" in 2-3 VERY simple ${isHindi ? 'Hindi' : 'English/Hinglish'} sentences.
STRICT RULES:
- Use ONLY the pre-calculated numbers below. Do NOT change or invent any predictedQuantity.
- Mention if confidence is low or if sample data is being used (${forecast.isSampleData}).
- Never promise 100% accuracy.
Data: ${jsonEncode({
          'tomorrow': '${weekdayName(forecast.targetWeekday)} ${forecast.forecastDate}',
          'isSampleData': forecast.isSampleData,
          'dishes': compactDishes,
        })}
''',
        userText: 'Explain tomorrow\'s preparation simply.',
      );
      return DemandForecastSummary(
        forecastDate: forecast.forecastDate,
        targetWeekday: forecast.targetWeekday,
        modelVersion: forecast.modelVersion,
        isSampleData: forecast.isSampleData,
        totalReportedDays: forecast.totalReportedDays,
        overallConfidence: forecast.overallConfidence,
        dishes: forecast.dishes,
        geminiExplanation: raw.trim(),
        isLiveGeminiExplanation: true,
      );
    } catch (_) {
      return DemandForecastSummary(
        forecastDate: forecast.forecastDate,
        targetWeekday: forecast.targetWeekday,
        modelVersion: forecast.modelVersion,
        isSampleData: forecast.isSampleData,
        totalReportedDays: forecast.totalReportedDays,
        overallConfidence: forecast.overallConfidence,
        dishes: forecast.dishes,
        geminiExplanation: deterministicSummary,
        isLiveGeminiExplanation: false,
      );
    }
  }

  static Future<String> draftVendorReply({
    required VendorModel vendor,
    required List<MenuItemModel> menu,
    required String customerQuestion,
  }) async {
    final menuSummary = menu.isEmpty
        ? 'No menu items listed yet.'
        : menu
            .map((m) => '${m.name} (₹${m.price}, ${m.availability.dbValue})')
            .join('; ');
    try {
      final raw = await _callGemini(
        expectJson: false,
        systemInstruction: '''
You help an Indian street food vendor "${vendor.name}" (status: ${vendor.isOpen ? 'OPEN' : 'CLOSED'}) reply warmly and briefly (1-2 sentences) to a customer question using ONLY this menu: $menuSummary.
Match the language of the customer question (Hindi/Hinglish/English). Do not invent items.
''',
        userText: customerQuestion,
      );
      return raw.trim();
    } catch (_) {
      final isHi = isHindiNotifier.value;
      return isHi
          ? 'नमस्ते! ${vendor.name} अभी ${vendor.isOpen ? "खुला है" : "बंद है"}। कृपया हमारे लाइव मेन्यू में उपलब्धता देखें!'
          : 'Namaste! ${vendor.name} is currently ${vendor.isOpen ? "OPEN" : "CLOSED"}. Happy to serve you from our live menu!';
    }
  }

  static Future<AssistantReply> askAssistant({
    required VendorModel vendor,
    required List<MenuItemModel> menu,
    required String question,
  }) async {
    final menuDescription = menu.isEmpty
        ? 'No menu items are published yet.'
        : menu
            .map((m) => '- ${m.name}: ₹${m.price}, ${m.availability.dbValue}')
            .join('\n');

    final systemInstruction = '''
You are a helpful assistant for a street food stall called "${vendor.name}".
The stall is currently ${vendor.isOpen ? "OPEN" : "CLOSED"}.
Timings published by vendor: ${vendor.cardConfig.timings}.
Address: ${vendor.address}.
Payments accepted: ${vendor.cardConfig.acceptsUpi ? "UPI " : ""}${vendor.cardConfig.acceptsCash ? "Cash" : ""}.
Here is the stall's current menu and availability:
$menuDescription

Answer the customer's question using ONLY the information above. Do not
invent dishes, prices, or availability that are not listed. If the question
cannot be answered from this information, say so plainly.

Return ONLY a JSON object (no markdown) with exactly these keys:
  "answer": your reply as plain text, in the same language as the question
  "found_in_menu": true if you answered from the information above, false if
    you could not answer and the question should be forwarded to the vendor
''';

    try {
      final raw = await _callGemini(
        systemInstruction: systemInstruction,
        userText: question,
      );
      final cleaned = stripCodeFence(raw);
      try {
        final decoded = jsonDecode(cleaned) as Map<String, dynamic>;
        final answer = (decoded['answer'] ?? '').toString().trim();
        final found = decoded['found_in_menu'] == true;
        if (answer.isNotEmpty) {
          return AssistantReply(answer: answer, foundInMenu: found);
        }
      } catch (_) {
        if (cleaned.isNotEmpty) {
          return AssistantReply(answer: cleaned, foundInMenu: false);
        }
      }
      return _localMenuFallback(
        vendor: vendor,
        menu: menu,
        question: question,
        diagnostic: 'Empty response from Gemini',
      );
    } catch (e) {
      return _localMenuFallback(
        vendor: vendor,
        menu: menu,
        question: question,
        diagnostic: e.toString(),
      );
    }
  }

  static AssistantReply _localMenuFallback({
    required VendorModel vendor,
    required List<MenuItemModel> menu,
    required String question,
    required String diagnostic,
  }) {
    final q = question.toLowerCase();
    final isHindiQuery = RegExp(
      r'(kya|hai|kitne|khula|band|rupaye|bhav|rate|milta|available|[\u0900-\u097F])',
    ).hasMatch(q);

    if (q.contains('open') ||
        q.contains('close') ||
        q.contains('khula') ||
        q.contains('band') ||
        q.contains('time') ||
        q.contains('timing') ||
        q.contains('kab')) {
      final statusStr = vendor.isOpen
          ? (isHindiQuery ? 'खुला (OPEN)' : 'OPEN right now')
          : (isHindiQuery ? 'बंद (CLOSED)' : 'currently CLOSED');
      return AssistantReply(
        answer: isHindiQuery
            ? '${vendor.name} अभी $statusStr है। समय: ${vendor.cardConfig.timings}।'
            : '${vendor.name} is $statusStr. Published timings: ${vendor.cardConfig.timings}.',
        foundInMenu: true,
        usedFallback: true,
        diagnostic: diagnostic,
      );
    }

    if (q.contains('upi') ||
        q.contains('pay') ||
        q.contains('cash') ||
        q.contains('gpay') ||
        q.contains('phonepe')) {
      final methods = <String>[
        if (vendor.cardConfig.acceptsUpi) 'UPI',
        if (vendor.cardConfig.acceptsCash) 'Cash',
      ];
      return AssistantReply(
        answer: methods.isEmpty
            ? 'Payment methods are not listed — please ask the vendor.'
            : '${vendor.name} accepts: ${methods.join(' & ')}.',
        foundInMenu: methods.isNotEmpty,
        usedFallback: true,
        diagnostic: diagnostic,
      );
    }

    if (q.contains('cheap') ||
        q.contains('lowest') ||
        q.contains('sasta') ||
        q.contains('kam')) {
      if (menu.isNotEmpty) {
        final sorted = [...menu]..sort((a, b) => a.price.compareTo(b.price));
        final c = sorted.first;
        return AssistantReply(
          answer: isHindiQuery
              ? 'सबसे किफायती आइटम: ${c.name} (₹${c.price}) — स्थिति: ${c.availability.label(true)}।'
              : 'Most affordable item on the menu: ${c.name} at ₹${c.price} (${c.availability.label(false)}).',
          foundInMenu: true,
          usedFallback: true,
          diagnostic: diagnostic,
        );
      }
    }

    final matches = menu.where((m) {
      final words = m.name.toLowerCase().split(RegExp(r'\s+'));
      return q.contains(m.name.toLowerCase()) ||
          words.any((w) => w.length >= 3 && q.contains(w));
    }).toList();

    if (matches.isNotEmpty) {
      final summary = matches
          .map((m) =>
              '• ${m.name}: ₹${m.price} (${m.availability.label(isHindiQuery)})')
          .join('\n');
      return AssistantReply(
        answer: isHindiQuery
            ? '${vendor.name} के लाइव मेन्यू से:\n$summary'
            : 'From ${vendor.name}\'s live menu:\n$summary',
        foundInMenu: true,
        usedFallback: true,
        diagnostic: diagnostic,
      );
    }

    if (q.contains('menu') ||
        q.contains('available') ||
        q.contains('price') ||
        q.contains('what') ||
        q.contains('kya') ||
        q.contains('dish')) {
      if (menu.isEmpty) {
        return AssistantReply(
          answer: isHindiQuery
              ? 'इस ठेले ने अभी कोई मेन्यू प्रकाशित नहीं किया है। आप यह प्रश्न सीधे विक्रेता को भेज सकते हैं।'
              : 'No menu is published by this stall yet. You can forward this question to the vendor.',
          foundInMenu: false,
          usedFallback: true,
          diagnostic: diagnostic,
        );
      }
      final avail =
          menu.where((m) => m.availability != MenuAvailability.soldOut).toList();
      final lines = (avail.isNotEmpty ? avail : menu)
          .map((m) =>
              '• ${m.name}: ₹${m.price} (${m.availability.label(isHindiQuery)})')
          .join('\n');
      return AssistantReply(
        answer: isHindiQuery
            ? '${vendor.name} (${vendor.isOpen ? "खुला" : "बंद"}) का मेन्यू:\n$lines'
            : '${vendor.name} is ${vendor.isOpen ? "OPEN" : "CLOSED"}. Live menu:\n$lines',
        foundInMenu: true,
        usedFallback: true,
        diagnostic: diagnostic,
      );
    }

    return AssistantReply(
      answer: isHindiQuery
          ? 'यह जानकारी विक्रेता के प्रकाशित मेन्यू में नहीं है। नीचे बटन दबाकर सीधे विक्रेता से पूछें!'
          : 'This is not listed in the vendor\'s published menu or stall info. Tap below to send this question directly to the vendor!',
      foundInMenu: false,
      usedFallback: true,
      diagnostic: diagnostic,
    );
  }
}

// -----------------------------------------------------------------------------
// GEMINI KEY SETUP BANNER & DIALOG
// -----------------------------------------------------------------------------

Future<void> showGeminiKeyDialog(BuildContext context) async {
  final keyCtrl = TextEditingController(text: runtimeGeminiKeyNotifier.value);
  final proxyCtrl = TextEditingController(
    text: runtimeGeminiProxyNotifier.value,
  );
  await showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Row(
        children: [
          const GeminiSparkle(size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: trText('Gemini AI Connection', 'Gemini AI कनेक्शन'),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            trText(
              'Enter your Google AI Studio key (starts with AQ. or AIza) for local demo testing, or enter your server-side proxy URL for production.',
              'डेमो टेस्टिंग के लिए Google AI Studio की (AQ. या AIza से शुरू) या सर्वर प्रॉक्सी URL दर्ज करें।',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: keyCtrl,
              decoration: const InputDecoration(
                labelText: 'Gemini API Key (AQ.... / AIza...)',
                hintText: 'AQ.Ab8RN6... or AIzaSy...',
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: proxyCtrl,
              decoration: const InputDecoration(
                labelText: 'Server Proxy URL (Optional, Recommended)',
                hintText: 'https://.../functions/v1/gemini-proxy',
                isDense: true,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: trText('Cancel', 'रद्द करें'),
        ),
        FilledButton(
          onPressed: () {
            runtimeGeminiKeyNotifier.value = keyCtrl.text.trim();
            runtimeGeminiProxyNotifier.value = proxyCtrl.text.trim();
            Navigator.pop(context);
            showSnack(
              context,
              GeminiService.isConfigured
                  ? tr('Live Gemini AI connected ✓', 'लाइव Gemini AI जुड़ गया ✓')
                  : tr('Cleared AI key (offline mode)', 'AI की हटाई गई'),
            );
          },
          child: trText('Save', 'सेव करें'),
        ),
      ],
    ),
  );
}

class GeminiStatusBanner extends StatelessWidget {
  const GeminiStatusBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: runtimeGeminiKeyNotifier,
      builder: (_, __, ___) {
        return ValueListenableBuilder<String>(
          valueListenable: runtimeGeminiProxyNotifier,
          builder: (_, __, ___) {
            final ready = GeminiService.isConfigured;
            return InkWell(
              onTap: () => showGeminiKeyDialog(context),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: ready
                      ? AppColors.pudina.withValues(alpha: 0.14)
                      : AppColors.haldi.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: ready ? AppColors.pudina : AppColors.inkDark,
                    width: 1.3,
                  ),
                ),
                child: Row(
                  children: [
                    GeminiSparkle(size: 15, animate: ready),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        ready
                            ? (GeminiService.currentProxyUrl.isNotEmpty
                                ? tr(
                                    'LIVE GEMINI · SERVER PROXY ACTIVE',
                                    'लाइव GEMINI · सर्वर प्रॉक्सी चालू',
                                  )
                                : tr(
                                    'LIVE GEMINI CONNECTED ✓',
                                    'लाइव GEMINI जुड़ा है ✓',
                                  ))
                            : tr(
                                'GEMINI KEY NOT SET — Tap to connect AQ. / AIza key',
                                'GEMINI की सेट नहीं — जोड़ने के लिए टैप करें',
                              ),
                        style: AppTypography.mono(
                          size: 9.5,
                          color: ready ? AppColors.pudina : AppColors.inkDark,
                        ),
                      ),
                    ),
                    const Icon(Icons.key_outlined, size: 15),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

// -----------------------------------------------------------------------------
// APP ROOT & GATE
// -----------------------------------------------------------------------------

class KhanaKhabarApp extends StatelessWidget {
  const KhanaKhabarApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeModeNotifier,
      builder: (context, mode, _) {
        return MaterialApp(
          title: 'Khana Khabar · खाना खबर',
          debugShowCheckedModeBanner: false,
          themeMode: mode,
          theme: buildAppTheme(Brightness.light),
          darkTheme: buildAppTheme(Brightness.dark),
          home: const RootGate(),
        );
      },
    );
  }
}

class RootGate extends StatefulWidget {
  const RootGate({super.key});

  @override
  State<RootGate> createState() => _RootGateState();
}

class _RootGateState extends State<RootGate> {
  late final StreamSubscription<AuthState> _authSub;
  Session? _session;

  @override
  void initState() {
    super.initState();
    _session = supabase.auth.currentSession;
    _authSub = supabase.auth.onAuthStateChange.listen((data) {
      if (mounted) setState(() => _session = data.session);
    });
  }

  @override
  void dispose() {
    _authSub.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String?>(
      valueListenable: demoModeRoleNotifier,
      builder: (context, demoRole, _) {
        if (demoRole == 'vendor') {
          return VendorShell(vendor: DemoSampleStore.demoVendor);
        }
        if (demoRole == 'customer') {
          return const CustomerShell();
        }
        final session = _session;
        if (session == null) return const AuthScreen();
        final userId = session.user.id;

        return FutureBuilder<String?>(
          key: ValueKey(userId),
          future: ProfileService.fetchRole(userId),
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const _LoadingScreen();
            }
            final role = snapshot.data;
            if (role == null) return const RoleSelectScreen();
            if (role == 'vendor') {
              return FutureBuilder<VendorModel?>(
                future: VendorService.fetchMyVendor(userId),
                builder: (context, vendorSnap) {
                  if (vendorSnap.connectionState != ConnectionState.done) {
                    return const _LoadingScreen();
                  }
                  final vendor = vendorSnap.data;
                  if (vendor == null) return const VendorOnboardingScreen();
                  return VendorShell(vendor: vendor);
                },
              );
            }
            return const CustomerShell();
          },
        );
      },
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreetFoodSketchBackground(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const KhanaKhabarMark(size: 68),
              const SizedBox(height: 14),
              Text(
                'khana khabar',
                style: AppTypography.wordmark(
                  size: 26,
                  color: AppColors.masalaRed,
                ),
              ),
              const SizedBox(height: 16),
              const SizedBox(
                width: 120,
                child: LinearProgressIndicator(
                  color: AppColors.masalaRed,
                  backgroundColor: AppColors.creamCard,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// SETTINGS & NOTIFICATIONS
// -----------------------------------------------------------------------------

Future<void> showAppSettingsSheet(BuildContext context) async {
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => const _SettingsSheetBody(),
  );
}

class _SettingsSheetBody extends StatefulWidget {
  const _SettingsSheetBody();

  @override
  State<_SettingsSheetBody> createState() => _SettingsSheetBodyState();
}

class _SettingsSheetBodyState extends State<_SettingsSheetBody> {
  LocationPermission? _permission;
  bool _checkingLocation = false;

  @override
  void initState() {
    super.initState();
    _refreshPermission();
  }

  Future<void> _refreshPermission() async {
    final p = await LocationService.currentPermission();
    if (mounted) setState(() => _permission = p);
  }

  bool get _locationGranted =>
      _permission == LocationPermission.always ||
      _permission == LocationPermission.whileInUse;

  Future<void> _requestLocation() async {
    setState(() => _checkingLocation = true);
    final pos = await LocationService.requestAndGetPosition();
    await _refreshPermission();
    if (mounted) {
      setState(() => _checkingLocation = false);
      showSnack(
        context,
        pos != null
            ? tr('Location access enabled.', 'लोकेशन एक्सेस चालू हो गया।')
            : tr('Could not get location access.', 'लोकेशन एक्सेस नहीं मिला।'),
        isError: pos == null,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = supabase.auth.currentUser;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.chai.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const PixelEmoji(PixelSprite.sparkle, size: 22),
                  const SizedBox(width: 8),
                  trText(
                    'SETTINGS · सेटिंग्स',
                    'सेटिंग्स · SETTINGS',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const _SettingsSection(
                titleEn: 'AI CONNECTION (GEMINI)',
                titleHi: 'AI कनेक्शन (GEMINI)',
                child: GeminiStatusBanner(),
              ),
              const SizedBox(height: 12),
              _SettingsSection(
                titleEn: 'ACCOUNT',
                titleHi: 'खाता',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      demoModeRoleNotifier.value != null
                          ? 'Demo Mode (Sample Data)'
                          : (user?.email ?? '—'),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        if (demoModeRoleNotifier.value != null) {
                          demoModeRoleNotifier.value = null;
                        } else {
                          supabase.auth.signOut();
                        }
                      },
                      icon: const Icon(Icons.logout),
                      label: trText(
                        demoModeRoleNotifier.value != null
                            ? 'Exit Demo Mode'
                            : 'Sign out',
                        demoModeRoleNotifier.value != null
                            ? 'डेमो बंद करें'
                            : 'साइन आउट',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _SettingsSection(
                titleEn: 'APPEARANCE & LANGUAGE',
                titleHi: 'दिखावट और भाषा',
                child: Column(
                  children: [
                    ValueListenableBuilder<ThemeMode>(
                      valueListenable: themeModeNotifier,
                      builder: (context, mode, _) {
                        final isDark = mode == ThemeMode.dark;
                        return Row(
                          children: [
                            const Icon(Icons.light_mode, size: 20),
                            Expanded(
                              child: Switch(
                                value: isDark,
                                activeTrackColor: AppColors.masalaRed,
                                onChanged: (v) => themeModeNotifier.value =
                                    v ? ThemeMode.dark : ThemeMode.light,
                              ),
                            ),
                            const Icon(Icons.dark_mode, size: 20),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        trText(
                          'Language (हिंदी + English)',
                          'भाषा (हिंदी + English)',
                        ),
                        const LangToggleButton(),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _SettingsSection(
                titleEn: 'LOCATION ACCESS',
                titleHi: 'लोकेशन एक्सेस',
                child: Row(
                  children: [
                    Icon(
                      _locationGranted ? Icons.check_circle : Icons.location_off,
                      color:
                          _locationGranted ? AppColors.pudina : AppColors.chai,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: trText(
                        _locationGranted
                            ? 'Enabled — nearby stalls sorted by distance.'
                            : 'Off — turn on to see nearby stalls first.',
                        _locationGranted
                            ? 'चालू — नज़दीकी दुकानें दूरी अनुसार दिखेंगी।'
                            : 'बंद — नज़दीकी दुकानें देखने के लिए चालू करें।',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    if (!_locationGranted)
                      _checkingLocation
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : TextButton(
                              onPressed: _requestLocation,
                              child: trText('Enable', 'चालू करें'),
                            ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  final String titleEn;
  final String titleHi;
  final Widget child;
  const _SettingsSection({
    required this.titleEn,
    required this.titleHi,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return PosterBox(
      color: isDark ? AppColors.charcoal : AppColors.creamCard,
      shadowOffset: 3,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          trText(
            titleEn,
            titleHi,
            style: AppTypography.mono(
              size: 11,
              color: AppColors.masalaRed,
            ),
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

class SettingsIconButton extends StatelessWidget {
  const SettingsIconButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tr('Settings', 'सेटिंग्स'),
      icon: const Icon(Icons.settings_outlined),
      onPressed: () => showAppSettingsSheet(context),
    );
  }
}

class NotificationBellButton extends StatelessWidget {
  const NotificationBellButton({super.key});

  @override
  Widget build(BuildContext context) {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return const SizedBox.shrink();
    return StreamBuilder<List<NotificationModel>>(
      stream: NotificationService.streamForUser(userId),
      builder: (context, snapshot) {
        final unread = (snapshot.data ?? []).where((n) => !n.isRead).length;
        return IconButton(
          tooltip: tr('Notifications', 'सूचनाएं'),
          icon: Badge(
            label: Text('$unread'),
            isLabelVisible: unread > 0,
            backgroundColor: AppColors.masalaRed,
            child: const Icon(Icons.notifications_outlined),
          ),
          onPressed: () => Navigator.of(context)
              .push(fadeSlideRoute(const NotificationsScreen())),
        );
      },
    );
  }
}

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final userId = supabase.auth.currentUser?.id;
    return Scaffold(
      appBar: AppBar(
        title: trText('Notifications', 'सूचनाएं'),
        actions: [
          if (userId != null)
            TextButton(
              onPressed: () => NotificationService.markAllRead(userId),
              child: trText('Mark all read', 'सभी पढ़े हुए करें'),
            ),
        ],
      ),
      body: StreetFoodSketchBackground(
        child: userId == null
            ? const SizedBox.shrink()
            : StreamBuilder<List<NotificationModel>>(
                stream: NotificationService.streamForUser(userId),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final items = [...snapshot.data!]..sort((a, b) =>
                      (b.createdAt ?? DateTime(0))
                          .compareTo(a.createdAt ?? DateTime(0)));
                  if (items.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const PixelEmoji(PixelSprite.chai, size: 42),
                          const SizedBox(height: 10),
                          trText(
                            'No notifications yet.',
                            'अभी तक कोई सूचना नहीं।',
                          ),
                        ],
                      ),
                    );
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.all(14),
                    itemCount: items.length,
                    itemBuilder: (context, i) {
                      final n = items[i];
                      return FadeInSlide(
                        delay: Duration(milliseconds: 30 * i),
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: PosterBox(
                            color: n.isRead ? null : AppColors.creamCard,
                            shadowOffset: 3,
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: CircleAvatar(
                                backgroundColor:
                                    AppColors.masalaRed.withValues(alpha: 0.14),
                                child: Icon(n.kind.icon,
                                    color: AppColors.masalaRed),
                              ),
                              title: Text(
                                n.title,
                                style: TextStyle(
                                  fontWeight: n.isRead
                                      ? FontWeight.w600
                                      : FontWeight.w800,
                                ),
                              ),
                              subtitle: Text(
                                n.body,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: Text(
                                formatTimeAgo(n.createdAt),
                                style: AppTypography.mono(
                                    size: 10, color: AppColors.chai),
                              ),
                              onTap: () {
                                if (!n.isRead) {
                                  NotificationService.markRead(n.id);
                                }
                              },
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// AUTH SCREEN (Pitch-Deck Poster Edition)
// -----------------------------------------------------------------------------

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _isSignUp = false;
  bool _obscure = true;
  bool _loading = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      if (_isSignUp) {
        await supabase.auth.signUp(
          email: _emailCtrl.text.trim(),
          password: _passwordCtrl.text,
        );
      } else {
        await supabase.auth.signInWithPassword(
          email: _emailCtrl.text.trim(),
          password: _passwordCtrl.text,
        );
      }
    } on AuthException catch (e) {
      if (mounted) showSnack(context, e.message, isError: true);
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreetFoodSketchBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.haldi,
                        borderRadius: BorderRadius.circular(8),
                        border:
                            Border.all(color: AppColors.inkDark, width: 1.5),
                      ),
                      child: Row(
                        children: [
                          const GeminiSparkle(size: 13),
                          const SizedBox(width: 5),
                          Text(
                            'POWERED BY GEMINI',
                            style: AppTypography.mono(
                                size: 9, color: AppColors.inkDark),
                          ),
                        ],
                      ),
                    ),
                    const LangToggleButton(),
                  ],
                ),
              ),
              const PptMarqueeTicker(
                backgroundColor: AppColors.inkDark,
                textColor: AppColors.creamLight,
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(22),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 430),
                      child: FadeInSlide(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const KhanaKhabarLogo(),
                            const SizedBox(height: 18),
                            const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                PixelEmoji(PixelSprite.samosa, size: 22),
                                SizedBox(width: 12),
                                PixelEmoji(PixelSprite.chai, size: 22),
                                SizedBox(width: 12),
                                PixelEmoji(PixelSprite.misal, size: 22),
                                SizedBox(width: 12),
                                PixelEmoji(PixelSprite.vadapav, size: 22),
                                SizedBox(width: 12),
                                PixelEmoji(PixelSprite.chili, size: 22),
                              ],
                            ),
                            const SizedBox(height: 18),
                            PosterBox(
                              padding: const EdgeInsets.all(18),
                              shadowOffset: 5,
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    trText(
                                      _isSignUp
                                          ? 'CREATE ACCOUNT'
                                          : 'WELCOME BACK · स्वागत है',
                                      _isSignUp
                                          ? 'नया खाता बनाएं'
                                          : 'वापसी पर स्वागत है',
                                      style: AppTypography.posterHeading(
                                          size: 18),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 4),
                                    trText(
                                      'Thela Se, Dil Se.',
                                      'ठेले से, दिल से।',
                                      style: const TextStyle(
                                        fontStyle: FontStyle.italic,
                                        color: AppColors.chai,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 16),
                                    TextFormField(
                                      controller: _emailCtrl,
                                      keyboardType: TextInputType.emailAddress,
                                      decoration: InputDecoration(
                                        labelText: tr('Email', 'ईमेल'),
                                        prefixIcon:
                                            const Icon(Icons.alternate_email),
                                      ),
                                      validator: (v) =>
                                          (v == null || !v.contains('@'))
                                              ? tr('Enter a valid email',
                                                  'सही ईमेल दर्ज करें')
                                              : null,
                                    ),
                                    const SizedBox(height: 12),
                                    TextFormField(
                                      controller: _passwordCtrl,
                                      obscureText: _obscure,
                                      decoration: InputDecoration(
                                        labelText: tr('Password', 'पासवर्ड'),
                                        prefixIcon:
                                            const Icon(Icons.lock_outline),
                                        suffixIcon: IconButton(
                                          icon: Icon(_obscure
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined),
                                          onPressed: () => setState(
                                              () => _obscure = !_obscure),
                                        ),
                                      ),
                                      validator: (v) => (v == null ||
                                              v.length < 6)
                                          ? tr('At least 6 characters',
                                              'कम से कम 6 अक्षर')
                                          : null,
                                    ),
                                    const SizedBox(height: 18),
                                    FilledButton(
                                      onPressed: _loading ? null : _submit,
                                      child: _loading
                                          ? const SizedBox(
                                              height: 18,
                                              width: 18,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Colors.white,
                                              ),
                                            )
                                          : trText(
                                              _isSignUp
                                                  ? 'Sign up & Start'
                                                  : 'Sign in',
                                              _isSignUp
                                                  ? 'साइन अप करें'
                                                  : 'साइन इन करें',
                                            ),
                                    ),
                                    const SizedBox(height: 8),
                                    TextButton(
                                      onPressed: () => setState(
                                          () => _isSignUp = !_isSignUp),
                                      child: trText(
                                        _isSignUp
                                            ? 'Already have an account? Sign in'
                                            : 'New here? Create an account',
                                        _isSignUp
                                            ? 'पहले से खाता है? साइन इन करें'
                                            : 'नए हैं? नया खाता बनाएं',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            PosterBox(
                              color: AppColors.creamCard,
                              shadowOffset: 4,
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      const PixelEmoji(PixelSprite.sparkle, size: 18),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: trText(
                                          'INSTANT DEMO PREVIEW (SAMPLE DATA)',
                                          'तुरंत डेमो देखें (नमूना डेटा)',
                                          style: AppTypography.mono(
                                            size: 10.5,
                                            color: AppColors.masalaRed,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppColors.inkDark,
                                    ),
                                    onPressed: () {
                                      DemoSampleStore.ensureInitialized();
                                      demoModeRoleNotifier.value = 'vendor';
                                    },
                                    icon: const PixelEmoji(
                                      PixelSprite.thela,
                                      size: 18,
                                    ),
                                    label: trText(
                                      'Open Demo Vendor (Hisaab · Raju AI · Predict)',
                                      'डेमो विक्रेता खोलें (हिसाब · राजू AI · अनुमान)',
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  OutlinedButton.icon(
                                    onPressed: () {
                                      DemoSampleStore.ensureInitialized();
                                      demoModeRoleNotifier.value = 'customer';
                                    },
                                    icon: const PixelEmoji(
                                      PixelSprite.misal,
                                      size: 18,
                                    ),
                                    label: trText(
                                      'Open Demo Customer Discovery',
                                      'डेमो ग्राहक व्यू खोलें',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// ROLE SELECTION ("ONE APP. TWO SIDES.")
// -----------------------------------------------------------------------------

class RoleSelectScreen extends StatefulWidget {
  const RoleSelectScreen({super.key});

  @override
  State<RoleSelectScreen> createState() => _RoleSelectScreenState();
}

class _RoleSelectScreenState extends State<RoleSelectScreen> {
  bool _loading = false;

  Future<void> _pick(String role) async {
    setState(() => _loading = true);
    try {
      final userId = supabase.auth.currentUser!.id;
      await ProfileService.createProfile(userId, role);
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const RootGate()),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: trText('ONE APP. TWO SIDES.', 'एक ऐप। दो पहलू।'),
        actions: const [LangToggleButton(), SizedBox(width: 12)],
      ),
      body: StreetFoodSketchBackground(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    children: [
                      const PptMarqueeTicker(
                        text:
                            'THELA  ✦  CART  ✦  STALL  ✦  CUSTOMER  ✦  THELA  ✦  CART  ✦  STALL  ✦  CUSTOMER  ✦  ',
                        backgroundColor: AppColors.haldi,
                        textColor: AppColors.inkDark,
                      ),
                      const SizedBox(height: 22),
                      trText(
                        '02 · CHOOSE YOUR SIDE',
                        '02 · अपनी भूमिका चुनें',
                        style: AppTypography.mono(
                          size: 12,
                          color: AppColors.masalaRed,
                        ),
                      ),
                      const SizedBox(height: 8),
                      trText(
                        'No simple tool connects the cart to the customer — until now.',
                        'ठेले को ग्राहक से जोड़ने वाला आसान टूल — अब आपके हाथ में।',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 22),
                      Wrap(
                        spacing: 16,
                        runSpacing: 16,
                        alignment: WrapAlignment.center,
                        children: [
                          FadeInSlide(
                            child: _RoleCard(
                              badge: '01 · VENDOR WORKSPACE',
                              sprite: PixelSprite.thela,
                              accent: AppColors.masalaRed,
                              titleEn: "I'm a Vendor",
                              titleHi: 'मैं विक्रेता हूं',
                              bulletsEn: const [
                                'Bolke Hisaab voice bookkeeping (Free)',
                                'AI Advisor (Raju guide) & Demand Predict',
                                'Cost per plate & 360° card',
                              ],
                              bulletsHi: const [
                                'बोलके हिसाब (मुफ्त)',
                                'AI सलाहकार (राजू उदाहरण) और कल का अनुमान',
                                'लागत प्रति प्लेट और 360° कार्ड',
                              ],
                              onTap: () => _pick('vendor'),
                            ),
                          ),
                          FadeInSlide(
                            delay: const Duration(milliseconds: 120),
                            child: _RoleCard(
                              badge: '02 · CUSTOMER DISCOVERY',
                              sprite: PixelSprite.misal,
                              accent: AppColors.pudina,
                              titleEn: "I'm a Customer",
                              titleHi: 'मैं ग्राहक हूं',
                              bulletsEn: const [
                                'Nearby stalls, open ones first',
                                "Today's menu & today's rating",
                                'Gemini answers from live menu',
                              ],
                              bulletsHi: const [
                                'आस-पास के खुले ठेले पहले',
                                'आज का मेन्यू और आज की रेटिंग',
                                'लाइव मेन्यू से जेमिनी जवाब',
                              ],
                              onTap: () => _pick('customer'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final String badge;
  final PixelSprite sprite;
  final Color accent;
  final String titleEn;
  final String titleHi;
  final List<String> bulletsEn;
  final List<String> bulletsHi;
  final VoidCallback onTap;

  const _RoleCard({
    required this.badge,
    required this.sprite,
    required this.accent,
    required this.titleEn,
    required this.titleHi,
    required this.bulletsEn,
    required this.bulletsHi,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 265,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: PosterBox(
          shadowOffset: 5,
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badge,
                  style: AppTypography.mono(size: 9, color: Colors.white),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.creamCard,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.inkDark, width: 1.4),
                    ),
                    child: PixelEmoji(sprite, size: 32),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: trText(
                      titleEn,
                      titleHi,
                      style: AppTypography.posterHeading(size: 19),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ValueListenableBuilder<bool>(
                valueListenable: isHindiNotifier,
                builder: (_, isHi, __) {
                  final list = isHi ? bulletsHi : bulletsEn;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: list
                        .map(
                          (b) => Padding(
                            padding: const EdgeInsets.only(bottom: 5),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '✦ ',
                                  style: TextStyle(
                                    color: accent,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Expanded(
                                  child: Text(b,
                                      style: const TextStyle(fontSize: 12.5)),
                                ),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// VENDOR ONBOARDING
// -----------------------------------------------------------------------------

class VendorOnboardingScreen extends StatefulWidget {
  const VendorOnboardingScreen({super.key});

  @override
  State<VendorOnboardingScreen> createState() => _VendorOnboardingScreenState();
}

class _VendorOnboardingScreenState extends State<VendorOnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _taglineCtrl = TextEditingController();
  String _category = 'chaat';
  bool _isSampleData = false;
  bool _loading = false;
  bool _locating = false;
  double? _lat;
  double? _lng;

  final _categories = const ['chaat', 'tea', 'thali', 'snacks', 'other'];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _addressCtrl.dispose();
    _taglineCtrl.dispose();
    super.dispose();
  }

  Future<void> _useCurrentLocation() async {
    setState(() => _locating = true);
    final pos = await LocationService.requestAndGetPosition();
    if (mounted) {
      setState(() {
        _locating = false;
        _lat = pos?.latitude;
        _lng = pos?.longitude;
      });
      showSnack(
        context,
        pos != null
            ? tr('Pinned your current location.',
                'आपकी वर्तमान लोकेशन सेव हो गई।')
            : tr('Could not get location.', 'लोकेशन नहीं मिली।'),
        isError: pos == null,
      );
    }
  }

  Future<void> _create() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final userId = supabase.auth.currentUser!.id;
      await VendorService.createVendor(
        ownerId: userId,
        name: _nameCtrl.text.trim(),
        category: _category,
        address: _addressCtrl.text.trim(),
        isSampleData: _isSampleData,
        tagline: _taglineCtrl.text.trim(),
        latitude: _lat,
        longitude: _lng,
      );
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const RootGate()),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: trText('Set up your ठेला', 'अपना ठेला सेट करें'),
        actions: const [LangToggleButton(), SizedBox(width: 12)],
      ),
      body: StreetFoodSketchBackground(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: PosterBox(
                padding: const EdgeInsets.all(20),
                shadowOffset: 5,
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(child: KhanaKhabarMark(size: 54)),
                      const SizedBox(height: 12),
                      trText(
                        'CREATE YOUR DIGITAL THELA',
                        'अपना डिजिटल ठेला बनाएं',
                        textAlign: TextAlign.center,
                        style: AppTypography.posterHeading(size: 18),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _nameCtrl,
                        decoration: InputDecoration(
                          labelText: tr('Stall name', 'दुकान का नाम'),
                          prefixIcon: const Icon(Icons.storefront),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? tr('Required', 'आवश्यक')
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _taglineCtrl,
                        maxLength: 60,
                        decoration: InputDecoration(
                          labelText: tr('Catchy one-line tagline (optional)',
                              'एक आकर्षक टैगलाइन (वैकल्पिक)'),
                          hintText: tr(
                              'e.g. "Pune\'s spiciest misal, since 2014"',
                              'उदा. "पुणे का सबसे तीखा मिसल, 2014 से"'),
                        ),
                      ),
                      const SizedBox(height: 4),
                      DropdownButtonFormField<String>(
                        initialValue: _category,
                        decoration: InputDecoration(
                          labelText: tr('Category', 'श्रेणी'),
                        ),
                        items: _categories
                            .map((c) => DropdownMenuItem(
                                value: c, child: Text(c.toUpperCase())))
                            .toList(),
                        onChanged: (v) =>
                            setState(() => _category = v ?? _category),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _addressCtrl,
                        maxLines: 2,
                        decoration: InputDecoration(
                          labelText: tr('Address', 'पता'),
                          prefixIcon: const Icon(Icons.location_on_outlined),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? tr('Required', 'आवश्यक')
                            : null,
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: _locating ? null : _useCurrentLocation,
                        icon: _locating
                            ? const SizedBox(
                                height: 16,
                                width: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2))
                            : Icon(_lat != null
                                ? Icons.check_circle
                                : Icons.my_location),
                        label: trText(
                          _lat != null
                              ? 'Location pinned ✓'
                              : 'Pin my current location',
                          _lat != null
                              ? 'लोकेशन सेव हो गई ✓'
                              : 'मेरी वर्तमान लोकेशन सेव करें',
                        ),
                      ),
                      const SizedBox(height: 4),
                      CheckboxListTile(
                        value: _isSampleData,
                        onChanged: (v) =>
                            setState(() => _isSampleData = v ?? false),
                        contentPadding: EdgeInsets.zero,
                        title: trText(
                          'This is sample/demo data',
                          'यह नमूना/डेमो डेटा है',
                        ),
                        controlAffinity: ListTileControlAffinity.leading,
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: _loading ? null : _create,
                        child: _loading
                            ? const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white),
                              )
                            : trText('Launch ठेला', 'ठेला शुरू करें'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// VENDOR SHELL
// -----------------------------------------------------------------------------

class VendorShell extends StatefulWidget {
  final VendorModel vendor;
  const VendorShell({super.key, required this.vendor});

  @override
  State<VendorShell> createState() => _VendorShellState();
}

class _VendorShellState extends State<VendorShell> {
  int _tab = 0;
  late VendorModel _vendor;

  @override
  void initState() {
    super.initState();
    _vendor = widget.vendor;
  }

  Future<void> _toggleStatus(bool value) async {
    try {
      await VendorService.setStatus(_vendor.id, value);
      setState(() => _vendor = _vendor.copyWith(isOpen: value));
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), isError: true);
    }
  }

  void _onVendorUpdated(VendorModel updated) {
    setState(() => _vendor = updated);
  }

  void _openAdvisor() {
    Navigator.of(context).push(
      fadeSlideRoute(BusinessAdvisorScreen(vendor: _vendor)),
    );
  }

  void _openPredictor() {
    Navigator.of(context).push(
      fadeSlideRoute(DemandPredictorScreen(vendor: _vendor)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tabs = [
      VendorDashboardTab(
        vendor: _vendor,
        onVendorUpdated: _onVendorUpdated,
        onOpenBolkeHisaab: () => setState(() => _tab = 2),
        onOpenAdvisor: _openAdvisor,
        onOpenPredictor: _openPredictor,
      ),
      VendorMenuTab(vendor: _vendor),
      VendorEntryTab(vendor: _vendor),
      VendorCardStudioTab(vendor: _vendor, onSaved: _onVendorUpdated),
      VendorInboxTab(vendor: _vendor),
    ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 12,
        title: Row(
          children: [
            PixelEmoji(_vendor.cardConfig.mascot, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _vendor.name.isEmpty
                    ? tr('My ठेला', 'मेरा ठेला')
                    : _vendor.name,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          if (demoModeRoleNotifier.value != null)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ActionChip(
                backgroundColor: AppColors.haldi,
                label: Text(
                  tr('Switch / Exit Demo', 'डेमो बदलें'),
                  style: AppTypography.mono(size: 9, color: AppColors.inkDark),
                ),
                onPressed: () => demoModeRoleNotifier.value =
                    demoModeRoleNotifier.value == 'vendor' ? 'customer' : null,
              ),
            ),
          InkWell(
            onTap: () => _toggleStatus(!_vendor.isOpen),
            borderRadius: BorderRadius.circular(20),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: _vendor.isOpen ? AppColors.pudina : AppColors.creamCard,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.inkDark, width: 1.5),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PulsingDot(
                    color: _vendor.isOpen ? Colors.white : AppColors.masalaRed,
                    size: 8,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _vendor.isOpen
                        ? tr('OPEN', 'खुला')
                        : tr('CLOSED', 'बंद'),
                    style: AppTypography.mono(
                      size: 10,
                      color:
                          _vendor.isOpen ? Colors.white : AppColors.inkDark,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const NotificationBellButton(),
          const SettingsIconButton(),
        ],
      ),
      body: StreetFoodSketchBackground(
        child: Column(
          children: [
            const PptMarqueeTicker(
              backgroundColor: AppColors.masalaRed,
              textColor: AppColors.creamLight,
              text:
                  '01 · VENDOR WORKSPACE  ✦  BOLKE HISAAB (FREE)  ✦  ADVISOR AI (RAJU GUIDE)  ✦  TOMORROW DEMAND PREDICTOR  ✦  360° CARD  ✦  ',
            ),
            // 1-Tap AI Companion Quick Strip across all Vendor screens
            Container(
              color: AppColors.creamCard,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: _QuickAiPill(
                      icon: Icons.mic,
                      label: tr('Bolke Hisaab', 'बोलके हिसाब'),
                      badge: 'FREE',
                      color: AppColors.pudina,
                      selected: _tab == 2,
                      onTap: () => setState(() => _tab = 2),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _QuickAiPill(
                      icon: Icons.trending_up,
                      label: tr('Predict', 'कल का अनुमान'),
                      badge: 'PRO',
                      color: AppColors.neelBlue,
                      onTap: _openPredictor,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _QuickAiPill(
                      icon: Icons.psychology_alt,
                      label: tr('Advisor AI', 'सलाहकार AI'),
                      badge: 'RAJU',
                      color: AppColors.masalaRed,
                      onTap: _openAdvisor,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                child: KeyedSubtree(key: ValueKey(_tab), child: tabs[_tab]),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.dashboard_outlined),
            selectedIcon: const Icon(Icons.dashboard),
            label: tr('Dashboard', 'डैशबोर्ड'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.menu_book_outlined),
            selectedIcon: const Icon(Icons.menu_book),
            label: tr('Menu', 'मेन्यू'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.mic_none),
            selectedIcon: const Icon(Icons.mic),
            label: tr('Hisaab', 'हिसाब'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.style_outlined),
            selectedIcon: const Icon(Icons.style),
            label: tr('360° Card', '360° कार्ड'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.inbox_outlined),
            selectedIcon: const Icon(Icons.inbox),
            label: tr('Inbox', 'इनबॉक्स'),
          ),
        ],
      ),
    );
  }
}

class _QuickAiPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final String badge;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _QuickAiPill({
    required this.icon,
    required this.label,
    required this.badge,
    required this.color,
    required this.onTap,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? color : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.inkDark, width: 1.4),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 14, color: selected ? Colors.white : color),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.posterHeading(
                  size: 10.5,
                  color: selected ? Colors.white : AppColors.inkDark,
                ),
              ),
            ),
            const SizedBox(width: 3),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(
                color: selected ? AppColors.haldi : color,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                badge,
                style: AppTypography.mono(
                  size: 7.5,
                  color: selected ? AppColors.inkDark : Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- Vendor: Dashboard tab ----------------------------------------------------

class VendorDashboardTab extends StatefulWidget {
  final VendorModel vendor;
  final ValueChanged<VendorModel> onVendorUpdated;
  final VoidCallback onOpenBolkeHisaab;
  final VoidCallback onOpenAdvisor;
  final VoidCallback onOpenPredictor;

  const VendorDashboardTab({
    super.key,
    required this.vendor,
    required this.onVendorUpdated,
    required this.onOpenBolkeHisaab,
    required this.onOpenAdvisor,
    required this.onOpenPredictor,
  });

  @override
  State<VendorDashboardTab> createState() => _VendorDashboardTabState();
}

class _VendorDashboardTabState extends State<VendorDashboardTab> {
  late Future<VendorStats> _statsFuture;
  bool _pinningGps = false;

  final _dishCtrl = TextEditingController(text: 'Misal Pav');
  final _sellPriceCtrl = TextEditingController(text: '60');
  final _platesCtrl = TextEditingController(text: '40');
  final _ing1Ctrl = TextEditingController(text: '200');
  final _ing2Ctrl = TextEditingController(text: '320');
  final _fuelCtrl = TextEditingController(text: '160');

  @override
  void initState() {
    super.initState();
    _statsFuture = loadVendorStats(widget.vendor.id);
  }

  @override
  void dispose() {
    _dishCtrl.dispose();
    _sellPriceCtrl.dispose();
    _platesCtrl.dispose();
    _ing1Ctrl.dispose();
    _ing2Ctrl.dispose();
    _fuelCtrl.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    setState(() {
      _statsFuture = loadVendorStats(widget.vendor.id);
    });
    await _statsFuture;
  }

  Future<void> _updateGpsPin() async {
    setState(() => _pinningGps = true);
    final pos = await LocationService.requestAndGetPosition();
    if (pos != null) {
      await VendorService.updateLocation(
        vendorId: widget.vendor.id,
        latitude: pos.latitude,
        longitude: pos.longitude,
      );
      widget.onVendorUpdated(widget.vendor.copyWith(
        latitude: pos.latitude,
        longitude: pos.longitude,
      ));
      if (mounted) {
        showSnack(context, tr('GPS Pin updated!', 'GPS लोकेशन अपडेट हो गई!'));
      }
    } else if (mounted) {
      showSnack(
        context,
        tr('Location permission needed.', 'लोकेशन की अनुमति दें।'),
        isError: true,
      );
    }
    if (mounted) setState(() => _pinningGps = false);
  }

  @override
  Widget build(BuildContext context) {
    final sell = num.tryParse(_sellPriceCtrl.text) ?? 0;
    final plates = math.max(1, int.tryParse(_platesCtrl.text) ?? 1);
    final totalBatchCost = (num.tryParse(_ing1Ctrl.text) ?? 0) +
        (num.tryParse(_ing2Ctrl.text) ?? 0) +
        (num.tryParse(_fuelCtrl.text) ?? 0);
    final costPerPlate = totalBatchCost / plates;
    final profitPerPlate = sell - costPerPlate;
    final marginPct = sell > 0 ? ((profitPerPlate / sell) * 100) : 0.0;

    return RefreshIndicator(
      onRefresh: _refresh,
      child: FutureBuilder<VendorStats>(
        future: _statsFuture,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final stats = snapshot.data!;
          final profit = stats.netProfit;
          final isPositive = profit >= 0;

          return ListView(
            padding: const EdgeInsets.all(14),
            children: [
              // Live Profit Pulse Banner
              FadeInSlide(
                child: PosterBox(
                  color: AppColors.inkDark,
                  shadowOffset: 5,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const PixelEmoji(PixelSprite.rupee, size: 22),
                          const SizedBox(width: 8),
                          trText(
                            "TODAY'S REAL PROFIT PULSE",
                            'आज का असली मुनाफा',
                            style: AppTypography.mono(
                                size: 11, color: AppColors.haldi),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: isPositive
                                  ? AppColors.pudina
                                  : AppColors.masalaRed,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              isPositive ? 'PROFITABLE' : 'WATCH COSTS',
                              style: AppTypography.mono(
                                  size: 9, color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '₹${profit.toStringAsFixed(0)}',
                            style: AppTypography.posterHeading(
                              size: 34,
                              color: isPositive
                                  ? AppColors.haldi
                                  : AppColors.masalaRed,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  'IN: ₹${stats.salesAmount}  ·  OUT: ₹${stats.expensesAmount}',
                                  style: AppTypography.mono(
                                    size: 11,
                                    color: AppColors.creamLight,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: LinearProgressIndicator(
                                    minHeight: 8,
                                    value: (stats.salesAmount +
                                                stats.expensesAmount) ==
                                            0
                                        ? 0.5
                                        : (stats.salesAmount /
                                                (stats.salesAmount +
                                                    stats.expensesAmount))
                                            .clamp(0.05, 1.0),
                                    backgroundColor: AppColors.masalaRed,
                                    color: AppColors.pudina,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Featured Companion Hub Cards: Tomorrow's Prediction & Advisory AI
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: widget.onOpenPredictor,
                      borderRadius: BorderRadius.circular(18),
                      child: PosterBox(
                        color: AppColors.neelBlue,
                        shadowOffset: 4,
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.trending_up,
                                    color: AppColors.haldi, size: 20),
                                const Spacer(),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 5, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppColors.haldi,
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  child: Text(
                                    'PREMIUM',
                                    style: AppTypography.mono(
                                        size: 8, color: AppColors.inkDark),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            trText(
                              "Tomorrow's Demand",
                              'कल की मांग अनुमान',
                              style: AppTypography.posterHeading(
                                size: 14,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 2),
                            trText(
                              'Statistical prep baseline →',
                              'कल कितनी प्लेट बनाएं →',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: InkWell(
                      onTap: widget.onOpenAdvisor,
                      borderRadius: BorderRadius.circular(18),
                      child: PosterBox(
                        color: AppColors.masalaRed,
                        shadowOffset: 4,
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const GeminiSparkle(size: 18),
                                const Spacer(),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 5, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppColors.haldi,
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  child: Text(
                                    'RAJU GUIDE',
                                    style: AppTypography.mono(
                                        size: 8, color: AppColors.inkDark),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            trText(
                              'AI Business Advisor',
                              'AI व्यापार सलाहकार',
                              style: AppTypography.posterHeading(
                                size: 14,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 2),
                            trText(
                              'Easy advice + Raju story →',
                              'राजू उदाहरण के साथ सलाह →',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Quick Stall Card + GPS Actions
              FadeInSlide(
                delay: const Duration(milliseconds: 50),
                child: PosterBox(
                  shadowOffset: 4,
                  child: Row(
                    children: [
                      PixelEmoji(widget.vendor.cardConfig.mascot, size: 30),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(widget.vendor.name,
                                style: AppTypography.posterHeading(size: 16)),
                            Text(
                              '${widget.vendor.category.toUpperCase()} · ${widget.vendor.address}',
                              style: Theme.of(context).textTheme.bodySmall,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: _pinningGps
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2))
                            : Icon(
                                widget.vendor.hasLocation
                                    ? Icons.my_location
                                    : Icons.location_searching,
                                color: widget.vendor.hasLocation
                                    ? AppColors.pudina
                                    : AppColors.masalaRed,
                              ),
                        tooltip: tr('Update GPS Pin', 'GPS लोकेशन अपडेट करें'),
                        onPressed: _pinningGps ? null : _updateGpsPin,
                      ),
                      IconButton(
                        icon: const Icon(Icons.map_outlined),
                        onPressed: () => openMaps(widget.vendor.address),
                      ),
                    ],
                  ),
                ),
              ),

              if (widget.vendor.isSampleData) ...[
                const SizedBox(height: 10),
                PosterBox(
                  color: const Color(0xFFFFF3CC),
                  shadowOffset: 3,
                  child: Row(
                    children: [
                      const PixelEmoji(PixelSprite.sparkle, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: trText(
                          'Labelled SAMPLE DATA — per pitch-deck transparency.',
                          'नमूना (SAMPLE) डेटा के रूप में चिह्नित।',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.inkDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 12),

              // 4 KPI Grid Tiles
              LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth > 720;
                  return GridView.count(
                    crossAxisCount: wide ? 4 : 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: wide ? 1.45 : 1.38,
                    children: [
                  _StatTile(
                    titleEn: "Today's sales",
                    titleHi: 'आज की बिक्री',
                    value: '${stats.salesCount}',
                    subtitle: '₹${stats.salesAmount}',
                    sprite: PixelSprite.rupee,
                    accent: AppColors.pudina,
                  ),
                  _StatTile(
                    titleEn: "Today's expenses",
                    titleHi: 'आज का खर्च',
                    value: '${stats.expensesCount}',
                    subtitle: '₹${stats.expensesAmount}',
                    sprite: PixelSprite.chili,
                    accent: AppColors.masalaRed,
                  ),
                  _StatTile(
                    titleEn: 'Pending questions',
                    titleHi: 'लंबित प्रश्न',
                    value: '${stats.pendingQuestions}',
                    subtitle: tr('Tap Inbox', 'इनबॉक्स देखें'),
                    sprite: PixelSprite.sparkle,
                    accent: AppColors.neelBlue,
                  ),
                  _StatTile(
                    titleEn: "Today's rating",
                    titleHi: 'आज की रेटिंग',
                    value: stats.todayAvg == null
                        ? '—'
                        : '${stats.todayAvg!.toStringAsFixed(1)} ★',
                    subtitle: tr(
                        '${stats.todayCount} today · ${stats.overallCount} total',
                        'आज ${stats.todayCount} · कुल ${stats.overallCount}'),
                    sprite: PixelSprite.star,
                    accent: AppColors.haldi,
                  ),
                ],
                  );
                },
              ),

              const SizedBox(height: 14),

              // COST PER PLATE & DISH PROFIT CALCULATOR
              PosterBox(
                color: AppColors.creamCard,
                shadowOffset: 4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const PixelEmoji(PixelSprite.misal, size: 22),
                        const SizedBox(width: 8),
                        Expanded(
                          child: trText(
                            'COST PER PLATE & DISH PROFIT',
                            'लागत प्रति प्लेट और मुनाफा',
                            style: AppTypography.posterHeading(
                                size: 15, color: AppColors.inkDark),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: marginPct >= 30
                                ? AppColors.pudina
                                : (marginPct > 0
                                    ? AppColors.haldi
                                    : AppColors.masalaRed),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${marginPct.toStringAsFixed(0)}% MARGIN',
                            style: AppTypography.mono(
                              size: 9,
                              color: marginPct >= 30 || marginPct <= 0
                                  ? Colors.white
                                  : AppColors.inkDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Formula: Σ (qty × unit price) ÷ plates  |  Estimate before overheads',
                      style: AppTypography.mono(
                          size: 10, color: AppColors.chai),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: _dishCtrl,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              labelText: tr('Dish', 'व्यंजन'),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _sellPriceCtrl,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              labelText: tr('Sell ₹', 'बिक्री ₹'),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _platesCtrl,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              labelText: tr('Plates', 'प्लेट'),
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _ing1Ctrl,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              labelText: tr('Veggies ₹', 'सब्जी ₹'),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _ing2Ctrl,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              labelText: tr('Oil/Base ₹', 'तेल/बेस ₹'),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _fuelCtrl,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              labelText: tr('Gas/Pack ₹', 'गैस/पैक ₹'),
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.inkDark,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _CalcStat(
                            label: 'COST / PLATE',
                            value: '₹${costPerPlate.toStringAsFixed(1)}',
                            color: AppColors.haldi,
                          ),
                          _CalcStat(
                            label: 'GROSS PROFIT',
                            value: '₹${profitPerPlate.toStringAsFixed(1)}',
                            color: profitPerPlate >= 0
                                ? AppColors.pudina
                                : AppColors.masalaRed,
                          ),
                          _CalcStat(
                            label: 'BATCH GROSS',
                            value:
                                '₹${(profitPerPlate * plates).toStringAsFixed(0)}',
                            color: AppColors.creamLight,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // BEFORE vs WITH KHANA KHABAR
              PosterBox(
                shadowOffset: 4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    trText(
                      '05 · BEFORE VS WITH KHANA KHABAR',
                      '05 · पहले बनाम खाना खबर के साथ',
                      style: AppTypography.mono(
                          size: 11, color: AppColors.masalaRed),
                    ),
                    const SizedBox(height: 8),
                    const _ImpactRow('Prep', 'From memory', 'Demand Predictor'),
                    const _ImpactRow('Profit', 'Cash in hand', 'Advisor + Cost/Plate'),
                    const _ImpactRow('Khata', 'Paper / forgotten', 'Bolke Hisaab voice'),
                    const _ImpactRow('Visibility', 'Word of mouth', 'Live 360° page'),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CalcStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _CalcStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label,
            style: AppTypography.mono(size: 8.5, color: Colors.white70)),
        const SizedBox(height: 2),
        Text(value,
            style: AppTypography.posterHeading(size: 16, color: color)),
      ],
    );
  }
}

class _ImpactRow extends StatelessWidget {
  final String area;
  final String before;
  final String after;
  const _ImpactRow(this.area, this.before, this.after);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 72,
            child: Text(area,
                style: AppTypography.mono(size: 11, color: AppColors.chai)),
          ),
          Expanded(
            child: Text(
              before,
              style: const TextStyle(
                fontSize: 12,
                decoration: TextDecoration.lineThrough,
                color: AppColors.chai,
              ),
            ),
          ),
          const Icon(Icons.arrow_forward, size: 13, color: AppColors.masalaRed),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              after,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppColors.pudina,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String titleEn;
  final String titleHi;
  final String value;
  final String subtitle;
  final PixelSprite sprite;
  final Color accent;

  const _StatTile({
    required this.titleEn,
    required this.titleHi,
    required this.value,
    required this.subtitle,
    required this.sprite,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return PosterBox(
      shadowOffset: 3,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              PixelEmoji(sprite, size: 20),
              const SizedBox(width: 6),
              Expanded(
                child: trText(
                  titleEn,
                  titleHi,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          Text(
            value,
            style: AppTypography.posterHeading(size: 24, color: accent),
          ),
          Text(
            subtitle,
            style: AppTypography.mono(size: 10, color: AppColors.chai),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

// --- Vendor: Menu tab (1-tap segmented availability + quick presets) ---------

class VendorMenuTab extends StatefulWidget {
  final VendorModel vendor;
  const VendorMenuTab({super.key, required this.vendor});

  @override
  State<VendorMenuTab> createState() => _VendorMenuTabState();
}

class _VendorMenuTabState extends State<VendorMenuTab> {
  late final Stream<List<Map<String, dynamic>>> _stream;
  MenuAvailability? _filter;

  static const _quickTemplates = [
    ('Misal Pav', 60),
    ('Vada Pav', 20),
    ('Cutting Chai', 15),
    ('Samosa Plate', 30),
    ('Pani Puri', 35),
  ];

  @override
  void initState() {
    super.initState();
    _stream = MenuService.menuStream(widget.vendor.id);
  }

  Future<void> _addItemDialog({String? prefillName, num? prefillPrice}) async {
    final nameCtrl = TextEditingController(text: prefillName ?? '');
    final priceCtrl =
        TextEditingController(text: prefillPrice?.toString() ?? '');
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: trText('Add menu item', 'मेन्यू आइटम जोड़ें'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration:
                  InputDecoration(labelText: tr('Dish name', 'व्यंजन का नाम')),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: priceCtrl,
              keyboardType: TextInputType.number,
              decoration:
                  InputDecoration(labelText: tr('Price (₹)', 'कीमत (₹)')),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: trText('Cancel', 'रद्द करें'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: trText('Add', 'जोड़ें'),
          ),
        ],
      ),
    );

    if (result == true && nameCtrl.text.trim().isNotEmpty) {
      final price = num.tryParse(priceCtrl.text.trim()) ?? 0;
      try {
        await MenuService.addItem(
          vendorId: widget.vendor.id,
          name: nameCtrl.text.trim(),
          price: price,
        );
      } catch (e) {
        if (mounted) showSnack(context, e.toString(), isError: true);
      }
    }
  }

  Future<void> _editPriceDialog(MenuItemModel item) async {
    final priceCtrl = TextEditingController(text: item.price.toString());
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${item.name} · ₹'),
        content: TextField(
          controller: priceCtrl,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration:
              InputDecoration(labelText: tr('New price (₹)', 'नई कीमत (₹)')),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: trText('Cancel', 'रद्द करें'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: trText('Update', 'अपडेट करें'),
          ),
        ],
      ),
    );
    if (ok == true) {
      final p = num.tryParse(priceCtrl.text.trim());
      if (p != null) await MenuService.updatePrice(item.id, p);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.masalaRed,
        foregroundColor: Colors.white,
        onPressed: () => _addItemDialog(),
        icon: const Icon(Icons.add),
        label: trText('Add dish', 'डिश जोड़ें'),
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
            child: Row(
              children: [
                FilterChip(
                  selected: _filter == null,
                  label: trText('All', 'सभी'),
                  onSelected: (_) => setState(() => _filter = null),
                ),
                const SizedBox(width: 6),
                ...MenuAvailability.values.map(
                  (a) => Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: FilterChip(
                      selected: _filter == a,
                      avatar: Icon(Icons.circle, size: 10, color: a.color),
                      label: ValueListenableBuilder<bool>(
                        valueListenable: isHindiNotifier,
                        builder: (_, isHi, __) => Text(a.label(isHi)),
                      ),
                      onSelected: (_) =>
                          setState(() => _filter = _filter == a ? null : a),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: _stream,
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final allItems = snapshot.data!
                    .map((m) => MenuItemModel.fromMap(m))
                    .toList();
                final items = _filter == null
                    ? allItems
                    : allItems
                        .where((e) => e.availability == _filter)
                        .toList();

                if (allItems.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const PixelEmoji(PixelSprite.samosa, size: 42),
                          const SizedBox(height: 10),
                          trText(
                            'No dishes yet. Tap a preset or + to add!',
                            'अभी कोई मेन्यू आइटम नहीं। नीचे से जल्दी जोड़ें!',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            alignment: WrapAlignment.center,
                            children: _quickTemplates
                                .map((t) => ActionChip(
                                      avatar: PixelEmoji(
                                          PixelSpriteX.guessForDish(t.$1),
                                          size: 16),
                                      label: Text('${t.$1} · ₹${t.$2}'),
                                      onPressed: () => MenuService.addItem(
                                        vendorId: widget.vendor.id,
                                        name: t.$1,
                                        price: t.$2,
                                      ),
                                    ))
                                .toList(),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 88),
                  itemCount: items.length,
                  itemBuilder: (context, i) {
                    final item = items[i];
                    return FadeInSlide(
                      delay: Duration(milliseconds: 30 * i),
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: PosterBox(
                          shadowOffset: 3,
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  PixelEmoji(
                                      PixelSpriteX.guessForDish(item.name),
                                      size: 26),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.name,
                                          style: AppTypography.posterHeading(
                                              size: 16),
                                        ),
                                        Text(
                                          '${tr("updated", "अपडेट")} ${formatTimeAgo(item.updatedAt)}',
                                          style: AppTypography.mono(
                                              size: 10, color: AppColors.chai),
                                        ),
                                      ],
                                    ),
                                  ),
                                  InkWell(
                                    onTap: () => _editPriceDialog(item),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 5),
                                      decoration: BoxDecoration(
                                        color: AppColors.haldi,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                            color: AppColors.inkDark,
                                            width: 1.4),
                                      ),
                                      child: Text(
                                        '₹${item.price} ✎',
                                        style: AppTypography.mono(
                                            size: 13,
                                            color: AppColors.inkDark),
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline,
                                        size: 20),
                                    onPressed: () =>
                                        MenuService.deleteItem(item.id),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: MenuAvailability.values.map((a) {
                                  final selected = item.availability == a;
                                  return Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 3),
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(10),
                                        onTap: () =>
                                            MenuService.updateAvailability(
                                                item.id, a),
                                        child: AnimatedContainer(
                                          duration:
                                              const Duration(milliseconds: 180),
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 7),
                                          decoration: BoxDecoration(
                                            color: selected
                                                ? a.color
                                                : AppColors.creamCard,
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            border: Border.all(
                                              color: AppColors.inkDark,
                                              width: selected ? 1.8 : 1.0,
                                            ),
                                          ),
                                          child: Center(
                                            child: ValueListenableBuilder<bool>(
                                              valueListenable: isHindiNotifier,
                                              builder: (_, isHi, __) => Text(
                                                a.shortLabel(isHi),
                                                style: AppTypography.mono(
                                                  size: 10,
                                                  color: selected
                                                      ? contrastInkOn(a.color)
                                                      : AppColors.inkDark,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// FEATURE 1: COMPLETE BOLKE HISAAB (Voice STT + Gemini Extract + Schema Check
//            + Explicit Vendor Confirm + 14-day Filterable Ledger)
// -----------------------------------------------------------------------------

class VendorEntryTab extends StatefulWidget {
  final VendorModel vendor;
  const VendorEntryTab({super.key, required this.vendor});

  @override
  State<VendorEntryTab> createState() => _VendorEntryTabState();
}

class _VendorEntryTabState extends State<VendorEntryTab> {
  final _textCtrl = TextEditingController();
  final stt.SpeechToText _speech = stt.SpeechToText();

  SpeechLanguage _speechLang = SpeechLanguage.hindi;
  bool _speechReady = false;
  bool _isListening = false;
  String _speechStatusNote = '';
  String _originalTranscript = '';

  bool _parsing = false;
  bool _saving = false;
  List<ParsedEntry> _parsed = [];
  List<MenuItemModel> _menu = [];

  List<Map<String, dynamic>> _recentSales = [];
  List<Map<String, dynamic>> _recentExpenses = [];
  String _historyFilter = 'all'; // 'all' | 'sales' | 'expenses'

  static const _samplePhrases = [
    'Aaj 40 misal 2400 mein bike. 5 kg pyaaz 40 rupaye kilo liya.',
    'Sold 25 vada pav for 500 and bought 2 litre oil for 300',
    '30 cutting chai for 450, 2 kg sugar 90',
    'आज 20 समोसा 300 रुपये में बिके, 1 गैस सिलेंडर 950 का लिया',
  ];

  @override
  void initState() {
    super.initState();
    _initSpeech();
    _loadInitialData();
  }

  @override
  void dispose() {
    _speech.stop();
    _textCtrl.dispose();
    for (final p in _parsed) {
      p.dispose();
    }
    super.dispose();
  }

  Future<void> _initSpeech() async {
    try {
      final ok = await _speech.initialize(
        onStatus: (status) {
          if (!mounted) return;
          if (status == 'done' || status == 'notListening') {
            setState(() => _isListening = false);
          }
        },
        onError: (err) {
          if (!mounted) return;
          setState(() {
            _isListening = false;
            _speechStatusNote = err.errorMsg;
          });
        },
      );
      if (mounted) setState(() => _speechReady = ok);
    } catch (_) {
      if (mounted) {
        setState(() {
          _speechReady = false;
          _speechStatusNote = tr(
            'Mic unavailable on this device — type or tap sample phrases.',
            'इस डिवाइस पर माइक उपलब्ध नहीं — नीचे टाइप करें।',
          );
        });
      }
    }
  }

  Future<void> _toggleMic() async {
    if (_isListening) {
      await _speech.stop();
      setState(() => _isListening = false);
      return;
    }

    if (!_speechReady) {
      await _initSpeech();
    }
    if (!_speechReady) {
      if (mounted) {
        showSnack(
          context,
          tr(
            'Microphone permission or speech engine unavailable. Please type your entry.',
            'माइक की अनुमति नहीं मिली। कृपया नीचे लिखकर दर्ज करें।',
          ),
          isError: true,
        );
      }
      return;
    }

    final prefix = _textCtrl.text.trim();
    setState(() {
      _isListening = true;
      _speechStatusNote = '';
    });

    try {
      await _speech.listen(
        listenOptions: stt.SpeechListenOptions(
          listenMode: stt.ListenMode.dictation,
          partialResults: true,
          localeId: _speechLang.localeId,
        ),
        onResult: (result) {
          if (!mounted) return;
          final spoken = result.recognizedWords.trim();
          if (spoken.isEmpty) return;
          final combined = prefix.isEmpty ? spoken : '$prefix. $spoken';
          setState(() {
            _textCtrl.text = combined;
            _textCtrl.selection = TextSelection.fromPosition(
              TextPosition(offset: _textCtrl.text.length),
            );
            _originalTranscript = combined;
            if (result.finalResult) {
              _isListening = false;
            }
          });
        },
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _isListening = false;
          _speechStatusNote = e.toString();
        });
      }
    }
  }

  Future<void> _loadInitialData() async {
    final menu = await MenuService.fetchMenu(widget.vendor.id);
    final s = await EntryService.fetchRecentSales(widget.vendor.id, days: 14);
    final e = await EntryService.fetchRecentExpenses(widget.vendor.id, days: 14);
    if (mounted) {
      setState(() {
        _menu = menu;
        _recentSales = s;
        _recentExpenses = e;
      });
    }
  }

  Future<void> _parseWithGemini() async {
    final text = _textCtrl.text.trim();
    if (text.isEmpty) return;
    if (_isListening) {
      await _speech.stop();
      if (!mounted) return;
      setState(() => _isListening = false);
    }

    if (!GeminiService.isConfigured) {
      if (!mounted) return;
      await showGeminiKeyDialog(context);
      if (!GeminiService.isConfigured) return;
    }

    setState(() {
      _parsing = true;
      _originalTranscript = text;
    });
    try {
      final entries = await GeminiService.parseEntry(
        text,
        menu: _menu,
        languageHint: _speechLang.label,
      );
      if (!mounted) return;
      for (final old in _parsed) {
        old.dispose();
      }
      setState(() => _parsed = entries);
      if (entries.isEmpty) {
        showSnack(
          context,
          tr(
            "Gemini couldn't read a clear item. Edit text or add a row manually.",
            'Gemini स्पष्ट आइटम नहीं पढ़ सका। टेक्स्ट सुधारें या मैन्युअल जोड़ें।',
          ),
          isError: true,
        );
      }
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _parsing = false);
    }
  }

  void _parseOfflineDemo() {
    final text = _textCtrl.text.trim();
    if (text.isEmpty) return;
    for (final old in _parsed) {
      old.dispose();
    }
    setState(() {
      _originalTranscript = text;
      _parsed = KhataSchemaValidator.parseOfflineRuleFallback(
        text,
        menu: _menu,
      );
    });
  }

  void _addBlankRow(String type) {
    setState(() {
      _parsed.add(
        ParsedEntry(
          type: type,
          name: '',
          quantity: '',
          unit: type == 'sale' ? 'plate' : 'kg',
          amount: '',
          originalTranscript: _textCtrl.text.trim(),
        ),
      );
    });
  }

  Future<void> _confirmAndSave() async {
    final hasInvalid = _parsed.any((e) => !e.isBlockingValid);
    if (hasInvalid) {
      showSnack(
        context,
        tr(
          'Please fill item name and a valid ₹ amount before saving.',
          'सेव करने से पहले नाम और सही ₹ राशि भरें।',
        ),
        isError: true,
      );
      return;
    }

    setState(() => _saving = true);
    try {
      await EntryService.saveEntries(
        widget.vendor.id,
        _parsed,
        isSampleData: widget.vendor.isSampleData,
      );
      await _loadInitialData();
      if (mounted) {
        showSnack(
          context,
          tr('Confirmed & saved to Khata ✓', 'पुष्टि हुई और खाते में सेव ✓'),
        );
        setState(() {
          for (final p in _parsed) {
            p.dispose();
          }
          _parsed = [];
          _textCtrl.clear();
          _originalTranscript = '';
        });
      }
    } catch (e) {
      // Retain vendor input on failure so no work is lost.
      if (mounted) {
        showSnack(
          context,
          '${tr("Save failed (input kept):", "सेव विफल (डेटा सुरक्षित है):")} $e',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalIn = _recentSales.fold<num>(
      0,
      (sum, r) => sum + ((r['amount'] as num?) ?? 0),
    );
    final totalOut = _recentExpenses.fold<num>(
      0,
      (sum, r) => sum + ((r['amount'] as num?) ?? 0),
    );

    final combinedHistory = <Map<String, dynamic>>[
      if (_historyFilter == 'all' || _historyFilter == 'sales')
        ..._recentSales.map((s) => {...s, '_kind': 'sale'}),
      if (_historyFilter == 'all' || _historyFilter == 'expenses')
        ..._recentExpenses.map((e) => {...e, '_kind': 'expense'}),
    ]..sort((a, b) =>
        (b['date'] ?? '').toString().compareTo((a['date'] ?? '').toString()));

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        PosterBox(
          color: AppColors.creamCard,
          shadowOffset: 4,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const GeminiSparkle(size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: trText(
                      'BOLKE HISAAB · बोलके हिसाब',
                      'बोलके हिसाब · BOLKE HISAAB',
                      style: AppTypography.posterHeading(size: 16),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.pudina,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      tr('FREE', 'मुफ्त'),
                      style: AppTypography.mono(size: 9.5, color: Colors.white),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const GeminiStatusBanner(),
              const SizedBox(height: 10),

              // Speech Language Selector (Hindi / English / Marathi)
              Wrap(
                spacing: 6,
                children: SpeechLanguage.values.map((lang) {
                  final sel = _speechLang == lang;
                  return ChoiceChip(
                    selected: sel,
                    selectedColor: AppColors.haldi,
                    label: Text('${lang.label} (${lang.shortCode})'),
                    onSelected: (_) => setState(() => _speechLang = lang),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),

              // Big Tactile Voice Microphone Button
              InkWell(
                onTap: _toggleMic,
                borderRadius: BorderRadius.circular(16),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: _isListening ? AppColors.masalaRed : AppColors.inkDark,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.inkDark, width: 2),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_isListening)
                        const PulsingDot(color: AppColors.haldi, size: 12)
                      else
                        const Icon(Icons.mic, color: AppColors.haldi, size: 24),
                      const SizedBox(width: 10),
                      Text(
                        _isListening
                            ? tr(
                                'Listening (${_speechLang.label})… Tap to stop',
                                'सुन रहे हैं (${_speechLang.label})… रोकने के लिए टैप करें',
                              )
                            : tr(
                                'Tap Mic & Speak (${_speechLang.label})',
                                'माइक दबाएं और बोलें (${_speechLang.label})',
                              ),
                        style: AppTypography.posterHeading(
                          size: 14,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_speechStatusNote.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    _speechStatusNote,
                    style: AppTypography.mono(
                        size: 10, color: AppColors.masalaRed),
                  ),
                ),
              const SizedBox(height: 10),

              // Quick sample chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _samplePhrases
                      .map((phrase) => Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ActionChip(
                              backgroundColor: Colors.white,
                              label: Text(phrase,
                                  style: const TextStyle(fontSize: 11)),
                              onPressed: () => setState(() {
                                _textCtrl.text = phrase;
                                _originalTranscript = phrase;
                              }),
                            ),
                          ))
                      .toList(),
                ),
              ),
              const SizedBox(height: 10),

              // Recognized / Typed Transcript Box
              TextField(
                controller: _textCtrl,
                maxLines: 3,
                onChanged: (v) => _originalTranscript = v,
                decoration: InputDecoration(
                  labelText: tr(
                    'Recognized speech / text (editable)',
                    'पहचाना गया बोल / टेक्स्ट (बदल सकते हैं)',
                  ),
                  hintText: tr(
                    'e.g. "Aaj 40 misal 2400 mein bike. 5 kg pyaaz 40 rupaye kilo liya."',
                    'उदा. "आज 40 मिसल बिके। 5 किलो प्याज 40 रुपये किलो लिया।"',
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _parsing ? null : _parseWithGemini,
                      icon: _parsing
                          ? const SizedBox(
                              height: 16,
                              width: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : const GeminiSparkle(size: 16, animate: false),
                      label: trText('Extract with Gemini', 'Gemini से निकालें'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: () => _addBlankRow('sale'),
                    child: trText('+ Row', '+ एंट्री'),
                  ),
                ],
              ),
              if (!GeminiService.isConfigured &&
                  _textCtrl.text.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _parseOfflineDemo,
                  icon: const Icon(Icons.offline_bolt_outlined, size: 16),
                  label: trText(
                    'Try Offline Rule Parser (Not Live Gemini)',
                    'ऑफलाइन नियम पार्सर आज़माएं (लाइव Gemini नहीं)',
                  ),
                ),
              ],
            ],
          ),
        ),

        // Review & Confirm Section (NEVER saves without confirmation)
        if (_parsed.isNotEmpty) ...[
          const SizedBox(height: 14),
          PosterBox(
            color: AppColors.inkDark,
            shadowOffset: 3,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                const GeminiSparkle(size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _parsed.first.usedOfflineFallback
                        ? 'OFFLINE PARSER · REVIEW & CONFIRM BEFORE SAVING'
                        : 'GEMINI EXTRACTED · REVIEW & CONFIRM BEFORE SAVING',
                    style: AppTypography.mono(
                      size: 10,
                      color: AppColors.haldi,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_originalTranscript.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 4),
              child: Text(
                'Transcript preserved: "$_originalTranscript"',
                style: AppTypography.mono(size: 9.5, color: AppColors.chai),
              ),
            ),
          const SizedBox(height: 8),
          ..._parsed.asMap().entries.map((entry) {
            final idx = entry.key;
            final e = entry.value;
            final isSale = e.type == 'sale';
            final warnings = e.validationWarnings;

            return FadeInSlide(
              delay: Duration(milliseconds: 40 * idx),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: PosterBox(
                  shadowOffset: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          InkWell(
                            onTap: () => setState(
                              () => e.type = isSale ? 'expense' : 'sale',
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: isSale
                                    ? AppColors.pudina
                                    : AppColors.masalaRed,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                isSale
                                    ? tr('SALE ⇄', 'बिक्री ⇄')
                                    : tr('EXPENSE ⇄', 'खर्च ⇄'),
                                style: AppTypography.mono(
                                    size: 11, color: Colors.white),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (e.dishId != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.creamCard,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: AppColors.inkDark),
                              ),
                              child: Text(
                                'MENU LINKED ✓',
                                style: AppTypography.mono(
                                    size: 8.5, color: AppColors.pudina),
                              ),
                            ),
                          const Spacer(),
                          IconButton(
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: () => setState(() {
                              _parsed.removeAt(idx).dispose();
                            }),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: TextField(
                              controller: e.nameCtrl,
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                labelText: isSale
                                    ? tr('Dish name *', 'व्यंजन *')
                                    : tr('Item name *', 'सामान *'),
                                isDense: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: e.dateCtrl,
                              decoration: InputDecoration(
                                labelText: tr('Date', 'तारीख'),
                                isDense: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: e.quantityCtrl,
                              keyboardType: TextInputType.number,
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                  labelText: tr('Qty', 'मात्रा'), isDense: true),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: e.unitCtrl,
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                  labelText: tr('Unit', 'इकाई'), isDense: true),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: e.amountCtrl,
                              keyboardType: TextInputType.number,
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                  labelText: tr('Amount ₹ *', 'राशि ₹ *'),
                                  isDense: true),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: e.noteCtrl,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: tr('Notes / Clarification', 'नोट / विवरण'),
                          isDense: true,
                        ),
                      ),
                      if (warnings.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: e.isBlockingValid
                                  ? AppColors.haldi.withValues(alpha: 0.28)
                                  : AppColors.masalaRed.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: e.isBlockingValid
                                    ? AppColors.haldi
                                    : AppColors.masalaRed,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: warnings
                                  .map(
                                    (w) => Text(
                                      '⚠ $w',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          }),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: AppColors.pudina),
            onPressed: _saving ? null : _confirmAndSave,
            icon: _saving
                ? const SizedBox(
                    height: 16,
                    width: 16,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.check),
            label: trText(
              'Confirm ✓ & Save ${_parsed.length} Record(s)',
              'पुष्टि करें ✓ और ${_parsed.length} रिकॉर्ड सेव करें',
            ),
          ),
        ],

        const SizedBox(height: 18),

        // 14-Day Confirmed Ledger History
        PosterBox(
          shadowOffset: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const PixelEmoji(PixelSprite.trophy, size: 18),
                  const SizedBox(width: 6),
                  Expanded(
                    child: trText(
                      'CONFIRMED KHATA HISTORY (14 DAYS)',
                      'पक्का खाता इतिहास (14 दिन)',
                      style: AppTypography.mono(
                          size: 11, color: AppColors.inkDark),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text('IN: ₹$totalIn',
                      style: AppTypography.mono(
                          size: 11, color: AppColors.pudina)),
                  const SizedBox(width: 12),
                  Text('OUT: ₹$totalOut',
                      style: AppTypography.mono(
                          size: 11, color: AppColors.masalaRed)),
                  const Spacer(),
                  Text('NET: ₹${totalIn - totalOut}',
                      style: AppTypography.mono(
                          size: 11, color: AppColors.inkDark)),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                children: [
                  ChoiceChip(
                    selected: _historyFilter == 'all',
                    label: trText('All', 'सभी'),
                    onSelected: (_) => setState(() => _historyFilter = 'all'),
                  ),
                  ChoiceChip(
                    selected: _historyFilter == 'sales',
                    label: trText('Sales', 'बिक्री'),
                    onSelected: (_) => setState(() => _historyFilter = 'sales'),
                  ),
                  ChoiceChip(
                    selected: _historyFilter == 'expenses',
                    label: trText('Expenses', 'खर्च'),
                    onSelected: (_) =>
                        setState(() => _historyFilter = 'expenses'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (combinedHistory.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: trText(
                    'No confirmed entries in the last 14 days yet. Tap the mic above to log your first entry!',
                    'पिछले 14 दिनों में कोई पक्की एंट्री नहीं है। ऊपर माइक दबाकर पहली एंट्री जोड़ें!',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                )
              else
                ...combinedHistory.take(25).map((row) {
                  final isSale = row['_kind'] == 'sale';
                  final title = isSale
                      ? '${row['dish']} × ${row['quantity'] ?? '-'}'
                      : '${row['item']} (${row['quantity'] ?? '-'} ${row['unit'] ?? ''})';
                  final date = (row['date'] ?? '').toString();
                  final isSample = row['is_sample_data'] == true;
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      radius: 13,
                      backgroundColor:
                          isSale ? AppColors.pudina : AppColors.masalaRed,
                      child: Icon(
                        isSale ? Icons.arrow_downward : Icons.arrow_upward,
                        size: 14,
                        color: Colors.white,
                      ),
                    ),
                    title: Text(title,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                      '$date${isSample ? ' · SAMPLE' : ''}',
                      style:
                          AppTypography.mono(size: 9.5, color: AppColors.chai),
                    ),
                    trailing: Text(
                      '${isSale ? '+' : '-'} ₹${row['amount'] ?? 0}',
                      style: AppTypography.mono(
                        size: 12,
                        color: isSale ? AppColors.pudina : AppColors.masalaRed,
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// FEATURE 2: AI BUSINESS ADVISOR (Easy Language + Raju Bhaiya Example)
// -----------------------------------------------------------------------------

class BusinessAdvisorScreen extends StatefulWidget {
  final VendorModel vendor;
  const BusinessAdvisorScreen({super.key, required this.vendor});

  @override
  State<BusinessAdvisorScreen> createState() => _BusinessAdvisorScreenState();
}

class _BusinessAdvisorScreenState extends State<BusinessAdvisorScreen> {
  final _questionCtrl = TextEditingController();
  bool _loadingContext = true;
  bool _asking = false;
  AdvisorMetricsSummary? _metrics;
  List<MenuItemModel> _menu = [];
  AdvisorResponse? _response;

  static const _quickQuestionsEn = [
    'Which dish earns me the most profit?',
    'Where is most of my money going this week?',
    'What should I prepare before tomorrow?',
    'Explain with Raju\'s example how to save daily costs',
  ];

  static const _quickQuestionsHi = [
    'किस डिश में मुझे सबसे ज़्यादा मुनाफा हो रहा है?',
    'इस हफ्ते मेरा सबसे ज़्यादा पैसा कहाँ खर्च हुआ?',
    'कल की दुकान खोलने से पहले क्या तैयारी करूँ?',
    'राजू भैया के उदाहरण से बताओ रोज़ पैसे कैसे बचाएं?',
  ];

  @override
  void initState() {
    super.initState();
    _loadMetrics();
  }

  @override
  void dispose() {
    _questionCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadMetrics() async {
    setState(() => _loadingContext = true);
    final sales = await EntryService.fetchRecentSales(widget.vendor.id, days: 30);
    final expenses =
        await EntryService.fetchRecentExpenses(widget.vendor.id, days: 30);
    final menu = await MenuService.fetchMenu(widget.vendor.id);
    final ratings = await RatingService.fetchForVendor(widget.vendor.id);

    final summary = AdvisorMetricsEngine.compute(
      vendor: widget.vendor,
      salesRows: sales,
      expenseRows: expenses,
      menu: menu,
      ratings: ratings,
    );

    if (mounted) {
      setState(() {
        _menu = menu;
        _metrics = summary;
        _response = AdvisorMetricsEngine.buildOfflineSummary(
          vendor: widget.vendor,
          m: summary,
          isHindi: isHindiNotifier.value,
        );
        _loadingContext = false;
      });
    }
  }

  Future<void> _ask([String? override]) async {
    final q = (override ?? _questionCtrl.text).trim();
    if (q.isEmpty || _metrics == null) return;

    setState(() => _asking = true);
    try {
      final res = await GeminiService.askBusinessAdvisor(
        vendor: widget.vendor,
        metrics: _metrics!,
        menu: _menu,
        question: q,
        isHindi: isHindiNotifier.value,
      );
      if (mounted) {
        setState(() => _response = res);
      }
    } finally {
      if (mounted) setState(() => _asking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: trText('AI Business Advisor', 'AI व्यापार सलाहकार'),
        actions: const [LangToggleButton(), SizedBox(width: 12)],
      ),
      body: StreetFoodSketchBackground(
        child: ValueListenableBuilder<bool>(
          valueListenable: demoPremiumUnlockedNotifier,
          builder: (context, isPremiumDemo, _) {
            if (!isPremiumDemo) {
              return _PremiumLockedCard(
                titleEn: 'AI Business Advisor · ₹99/month (Test)',
                titleHi: 'AI व्यापार सलाहकार · ₹99/माह (टेस्ट)',
                descriptionEn:
                    'Ask questions in simple Hindi or English grounded in your own sales & expenses, with easy Raju Bhaiya examples.',
                descriptionHi:
                    'अपने असली बिक्री-खर्च पर आधारित सरल सलाह और राजू भैया के आसान उदाहरण पाएं।',
                onUnlockDemo: () => demoPremiumUnlockedNotifier.value = true,
              );
            }

            if (_loadingContext) {
              return const Center(child: CircularProgressIndicator());
            }

            final m = _metrics!;
            final res = _response;
            final quick =
                isHindiNotifier.value ? _quickQuestionsHi : _quickQuestionsEn;

            return ListView(
              padding: const EdgeInsets.all(14),
              children: [
                // Demo Entitlement & AI Status Header
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.haldi,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.inkDark),
                      ),
                      child: Text(
                        'DEMO PREMIUM · ₹99/MO TEST',
                        style: AppTypography.mono(
                            size: 9, color: AppColors.inkDark),
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () =>
                          demoPremiumUnlockedNotifier.value = false,
                      child: trText('Test Free Lock', 'फ्री लॉक टेस्ट करें'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const GeminiStatusBanner(),
                const SizedBox(height: 12),

                // Deterministic Metrics Strip (Strict Vendor Isolation)
                PosterBox(
                  color: AppColors.inkDark,
                  shadowOffset: 4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'YOUR VERIFIED 30-DAY SNAPSHOT (${widget.vendor.name.toUpperCase()})',
                        style: AppTypography.mono(
                            size: 9.5, color: AppColors.haldi),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _CalcStat(
                            label: 'SALES',
                            value: '₹${m.totalSalesAmount}',
                            color: AppColors.pudina,
                          ),
                          _CalcStat(
                            label: 'EXPENSES',
                            value: '₹${m.totalExpensesAmount}',
                            color: AppColors.masalaRed,
                          ),
                          _CalcStat(
                            label: 'GROSS CASH',
                            value: '₹${m.grossCashFlow}',
                            color: AppColors.creamLight,
                          ),
                        ],
                      ),
                      if (m.hasSampleData)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            '⚠ Includes labelled SAMPLE DATA',
                            style: AppTypography.mono(
                                size: 9, color: AppColors.haldi),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Ask Question Box + Quick Chips
                PosterBox(
                  color: AppColors.creamCard,
                  shadowOffset: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      trText(
                        'ASK IN SIMPLE HINDI OR ENGLISH',
                        'आसान हिंदी या अंग्रेज़ी में पूछें',
                        style: AppTypography.mono(
                            size: 10.5, color: AppColors.masalaRed),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: quick
                            .map((q) => ActionChip(
                                  backgroundColor: Colors.white,
                                  label: Text(q,
                                      style: const TextStyle(fontSize: 11.5)),
                                  onPressed: _asking
                                      ? null
                                      : () {
                                          _questionCtrl.text = q;
                                          _ask(q);
                                        },
                                ))
                            .toList(),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _questionCtrl,
                              onSubmitted: (_) => _ask(),
                              decoration: InputDecoration(
                                hintText: tr(
                                  'Ask anything about your shop…',
                                  'अपनी दुकान के बारे में कुछ भी पूछें…',
                                ),
                                isDense: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            onPressed: _asking ? null : () => _ask(),
                            child: _asking
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2, color: Colors.white),
                                  )
                                : const Icon(Icons.send, size: 18),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                if (res != null) ...[
                  // 1. Headline + Live/Offline badge
                  PosterBox(
                    shadowOffset: 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: res.isLiveGemini
                                    ? AppColors.pudina
                                    : AppColors.chai,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                res.isLiveGemini
                                    ? 'LIVE GEMINI ADVISOR'
                                    : 'OFFLINE DETERMINISTIC SUMMARY',
                                style: AppTypography.mono(
                                    size: 9, color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          res.headline,
                          style: AppTypography.posterHeading(size: 17),
                        ),
                        const SizedBox(height: 12),

                        // Measured Facts
                        trText(
                          '📊 MEASURED FACTS (FROM YOUR RECORDS)',
                          '📊 आपके असली आंकड़े',
                          style: AppTypography.mono(
                              size: 10.5, color: AppColors.neelBlue),
                        ),
                        const SizedBox(height: 6),
                        ...res.measuredFacts.map(
                          (f) => Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('• ',
                                    style:
                                        TextStyle(fontWeight: FontWeight.bold)),
                                Expanded(child: Text(f)),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Practical Steps
                        trText(
                          '✅ EASY STEPS FOR YOU',
                          '✅ आसान सुझाव',
                          style: AppTypography.mono(
                              size: 10.5, color: AppColors.pudina),
                        ),
                        const SizedBox(height: 6),
                        ...res.practicalSteps.asMap().entries.map(
                          (entry) => Padding(
                            padding: const EdgeInsets.only(bottom: 5),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${entry.key + 1}. ',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.pudina,
                                  ),
                                ),
                                Expanded(child: Text(entry.value)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // 2. Relatable Raju Bhaiya Example Card
                  PosterBox(
                    color: const Color(0xFFFFF3CC),
                    shadowOffset: 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const PixelEmoji(PixelSprite.thela, size: 24),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                res.rajuExampleTitle,
                                style: AppTypography.posterHeading(
                                  size: 15,
                                  color: AppColors.inkDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          res.rajuExampleStory,
                          style: const TextStyle(
                            fontSize: 13.5,
                            height: 1.4,
                            color: AppColors.inkDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          tr(
                            'Note: Raju Bhaiya is an illustrative story example — not your shop data.',
                            'नोट: राजू भैया केवल समझाने के लिए एक उदाहरण कहानी है।',
                          ),
                          style: AppTypography.mono(
                              size: 9.5, color: const Color(0xFF5C4E3C)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    res.dataFreshnessNote,
                    style:
                        AppTypography.mono(size: 10, color: AppColors.chai),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// FEATURE 3: TOMORROW'S DEMAND PREDICTOR (Statistical Baseline + Gemini Explain)
// -----------------------------------------------------------------------------

class DemandPredictorScreen extends StatefulWidget {
  final VendorModel vendor;
  const DemandPredictorScreen({super.key, required this.vendor});

  @override
  State<DemandPredictorScreen> createState() => _DemandPredictorScreenState();
}

class _DemandPredictorScreenState extends State<DemandPredictorScreen> {
  bool _loading = true;
  bool _useDemoSampleHistory = false;
  DemandForecastSummary? _summary;
  List<Map<String, dynamic>> _realSales = [];
  List<MenuItemModel> _menu = [];

  @override
  void initState() {
    super.initState();
    _compute();
  }

  Future<void> _compute({bool? toggleDemo}) async {
    if (toggleDemo != null) _useDemoSampleHistory = toggleDemo;
    setState(() => _loading = true);

    if (_realSales.isEmpty && _menu.isEmpty) {
      _realSales = await EntryService.fetchRecentSales(widget.vendor.id, days: 60);
      _menu = await MenuService.fetchMenu(widget.vendor.id);
    }

    final inputSales = _useDemoSampleHistory
        ? DemandPredictorEngine.buildLabelledSampleHistory(menu: _menu)
        : _realSales;

    final baseline = DemandPredictorEngine.computeForecast(
      confirmedSales: inputSales,
      vendorIsSample: widget.vendor.isSampleData || _useDemoSampleHistory,
    );

    final withExplanation = await GeminiService.explainDemandForecast(
      vendor: widget.vendor,
      forecast: baseline,
      isHindi: isHindiNotifier.value,
    );

    if (mounted) {
      setState(() {
        _summary = withExplanation;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: trText("Tomorrow's Demand Predictor", 'कल की मांग का अनुमान'),
        actions: const [LangToggleButton(), SizedBox(width: 12)],
      ),
      body: StreetFoodSketchBackground(
        child: ValueListenableBuilder<bool>(
          valueListenable: demoPremiumUnlockedNotifier,
          builder: (context, isPremiumDemo, _) {
            if (!isPremiumDemo) {
              return _PremiumLockedCard(
                titleEn: "Tomorrow's Demand Predictor · ₹99/month (Test)",
                titleHi: 'कल की मांग का अनुमान · ₹99/माह (टेस्ट)',
                descriptionEn:
                    'See how many plates to prepare tomorrow based on your confirmed weekday sales history.',
                descriptionHi:
                    'अपने पिछले पक्के बिक्री रिकॉर्ड के आधार पर जानें कल कितनी प्लेट तैयार करनी हैं।',
                onUnlockDemo: () => demoPremiumUnlockedNotifier.value = true,
              );
            }

            if (_loading) {
              return const Center(child: CircularProgressIndicator());
            }

            final s = _summary!;
            final tomorrowName = weekdayName(
              s.targetWeekday,
              isHindi: isHindiNotifier.value,
            );

            return ListView(
              padding: const EdgeInsets.all(14),
              children: [
                // Top Meta Header
                PosterBox(
                  color: AppColors.inkDark,
                  shadowOffset: 4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.calendar_today,
                              color: AppColors.haldi, size: 16),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'TOMORROW · ${tomorrowName.toUpperCase()} · ${s.forecastDate}',
                              style: AppTypography.mono(
                                  size: 11, color: AppColors.haldi),
                            ),
                          ),
                          if (s.isSampleData)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.masalaRed,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'SAMPLE DATA',
                                style: AppTypography.mono(
                                    size: 8.5, color: Colors.white),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Model: ${s.modelVersion}  ·  ${s.totalReportedDays} reported day(s)',
                        style: AppTypography.mono(
                            size: 9.5, color: Colors.white70),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        tr(
                          'Missing dates are NOT assumed to be 0 sales. Forecasts use confirmed records only and do not promise 100% accuracy.',
                          'जिन दिनों डेटा नहीं भरा गया उन्हें 0 बिक्री नहीं माना गया है। यह केवल अनुमान है, 100% गारंटी नहीं।',
                        ),
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Demo Sample History Toggle (for new vendors with sparse records)
                PosterBox(
                  color: AppColors.creamCard,
                  shadowOffset: 3,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      const PixelEmoji(PixelSprite.sparkle, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: trText(
                          _useDemoSampleHistory
                              ? 'Showing labelled 21-day DEMO sample history'
                              : 'Using your real confirmed sales (${_realSales.length} rows)',
                          _useDemoSampleHistory
                              ? 'लेबल किया हुआ 21-दिन का DEMO नमूना डेटा दिख रहा है'
                              : 'आपकी असली पक्की बिक्री (${_realSales.length} रिकॉर्ड)',
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ),
                      Switch(
                        value: _useDemoSampleHistory,
                        activeTrackColor: AppColors.masalaRed,
                        onChanged: (v) => _compute(toggleDemo: v),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Low-Data Warning
                if (s.dishes.isEmpty ||
                    s.overallConfidence == ForecastConfidence.low)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: PosterBox(
                      color: const Color(0xFFFFF3CC),
                      shadowOffset: 3,
                      child: Row(
                        children: [
                          const Icon(Icons.warning_amber_rounded,
                              color: AppColors.inkDark),
                          const SizedBox(width: 8),
                          Expanded(
                            child: trText(
                              s.dishes.isEmpty
                                  ? 'No confirmed sales history yet. Record sales in Bolke Hisaab or toggle the labelled Demo Sample History above to preview!'
                                  : 'Low-data warning: fewer than 2 comparable ${weekdayName(s.targetWeekday)} records. Use as a rough guide only.',
                              s.dishes.isEmpty
                                  ? 'अभी कोई पक्का बिक्री इतिहास नहीं है। बोलके हिसाब में बिक्री जोड़ें या ऊपर DEMO नमूना चालू करके देखें!'
                                  : 'कम डेटा चेतावनी: तुलना के लिए 2 से कम ${weekdayName(s.targetWeekday, isHindi: true)} रिकॉर्ड हैं।',
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // Gemini / Deterministic Plain-Language Prep Summary
                if (s.geminiExplanation != null &&
                    s.geminiExplanation!.isNotEmpty) ...[
                  PosterBox(
                    shadowOffset: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const GeminiSparkle(size: 16),
                            const SizedBox(width: 6),
                            Text(
                              s.isLiveGeminiExplanation
                                  ? 'GEMINI EXPLANATION (NUMBERS FROM BASELINE)'
                                  : 'STATISTICAL PREP SUMMARY',
                              style: AppTypography.mono(
                                  size: 9.5, color: AppColors.neelBlue),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          s.geminiExplanation!,
                          style: const TextStyle(
                              fontSize: 13.5, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                // Per-Dish Forecast Cards
                ...s.dishes.asMap().entries.map((entry) {
                  final d = entry.value;
                  return FadeInSlide(
                    delay: Duration(milliseconds: 40 * entry.key),
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: PosterBox(
                        shadowOffset: 4,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                PixelEmoji(
                                  PixelSpriteX.guessForDish(d.dishName),
                                  size: 28,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        d.dishName,
                                        style: AppTypography.posterHeading(
                                            size: 16),
                                      ),
                                      Text(
                                        'Range: ${d.rangeLow}–${d.rangeHigh} plates',
                                        style: AppTypography.mono(
                                            size: 10.5, color: AppColors.chai),
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      '${d.predictedQuantity}',
                                      style: AppTypography.posterHeading(
                                        size: 26,
                                        color: AppColors.masalaRed,
                                      ),
                                    ),
                                    Text(
                                      tr('PLATES', 'प्लेट'),
                                      style: AppTypography.mono(
                                          size: 9, color: AppColors.chai),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 7, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: d.confidence.color,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: ValueListenableBuilder<bool>(
                                    valueListenable: isHindiNotifier,
                                    builder: (_, isHi, __) => Text(
                                      d.confidence.label(isHi),
                                      style: AppTypography.mono(
                                        size: 9,
                                        color: contrastInkOn(d.confidence.color),
                                      ),
                                    ),
                                  ),
                                ),
                                if (d.lastSameWeekdayQty != null)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 7, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: AppColors.creamCard,
                                      borderRadius: BorderRadius.circular(6),
                                      border:
                                          Border.all(color: AppColors.inkDark),
                                    ),
                                    child: Text(
                                      'Last ${weekdayName(s.targetWeekday)}: ${d.lastSameWeekdayQty}',
                                      style: AppTypography.mono(size: 9),
                                    ),
                                  ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 7, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: AppColors.creamCard,
                                    borderRadius: BorderRadius.circular(6),
                                    border:
                                        Border.all(color: AppColors.inkDark),
                                  ),
                                  child: Text(
                                    'Overall avg: ${d.overallReportedAvg.toStringAsFixed(1)}',
                                    style: AppTypography.mono(size: 9),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              d.explanationNote,
                              style: AppTypography.mono(
                                  size: 9.5, color: AppColors.chai),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PremiumLockedCard extends StatelessWidget {
  final String titleEn;
  final String titleHi;
  final String descriptionEn;
  final String descriptionHi;
  final VoidCallback onUnlockDemo;

  const _PremiumLockedCard({
    required this.titleEn,
    required this.titleHi,
    required this.descriptionEn,
    required this.descriptionHi,
    required this.onUnlockDemo,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: PosterBox(
          color: AppColors.creamCard,
          shadowOffset: 5,
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, size: 40, color: AppColors.masalaRed),
              const SizedBox(height: 10),
              trText(titleEn, titleHi,
                  textAlign: TextAlign.center,
                  style: AppTypography.posterHeading(size: 18)),
              const SizedBox(height: 8),
              trText(descriptionEn, descriptionHi,
                  textAlign: TextAlign.center),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: onUnlockDemo,
                icon: const Icon(Icons.verified_outlined),
                label: trText(
                  'Enable Demo Premium Access',
                  'डेमो प्रीमियम चालू करें',
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Demo toggle only — production checks run server-side.',
                style: AppTypography.mono(size: 9.5, color: AppColors.chai),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// --- Vendor: Pro 360° Card Studio Tab ----------------------------------------

class VendorCardStudioTab extends StatefulWidget {
  final VendorModel vendor;
  final ValueChanged<VendorModel> onSaved;
  const VendorCardStudioTab({
    super.key,
    required this.vendor,
    required this.onSaved,
  });

  @override
  State<VendorCardStudioTab> createState() => _VendorCardStudioTabState();
}

class _VendorCardStudioTabState extends State<VendorCardStudioTab> {
  late final TextEditingController _taglineCtrl;
  late final TextEditingController _stampCtrl;
  late final TextEditingController _timingsCtrl;
  late final TextEditingController _storyCtrl;
  late final TextEditingController _hygieneCtrl;
  late String _accentHex;
  late VendorCardConfig _config;
  late List<HeroItem> _heroItems;
  bool _saving = false;
  final GlobalKey<_VendorDigitalCard3DState> _cardKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _taglineCtrl = TextEditingController(text: widget.vendor.tagline);
    _accentHex = widget.vendor.accentHex;
    _config = widget.vendor.cardConfig;
    _heroItems = List.of(widget.vendor.heroItems);
    _stampCtrl = TextEditingController(text: _config.stampText);
    _timingsCtrl = TextEditingController(text: _config.timings);
    _storyCtrl = TextEditingController(text: _config.story);
    _hygieneCtrl = TextEditingController(text: _config.hygieneNote);
  }

  @override
  void dispose() {
    _taglineCtrl.dispose();
    _stampCtrl.dispose();
    _timingsCtrl.dispose();
    _storyCtrl.dispose();
    _hygieneCtrl.dispose();
    super.dispose();
  }

  VendorModel get _previewVendor => widget.vendor.copyWith(
        tagline: _taglineCtrl.text,
        accentHex: _accentHex,
        heroItems: _heroItems,
        cardConfig: _config.copyWith(
          stampText: _stampCtrl.text.trim().isEmpty
              ? 'FRESH DAILY'
              : _stampCtrl.text.trim(),
          timings: _timingsCtrl.text.trim(),
          story: _storyCtrl.text.trim(),
          hygieneNote: _hygieneCtrl.text.trim(),
        ),
      );

  Future<void> _addOrEditHero({int? editIndex}) async {
    final existing = editIndex != null ? _heroItems[editIndex] : null;
    String emoji = existing?.emoji ?? kHeroEmojiChoices.first;
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final subtitleCtrl = TextEditingController(text: existing?.subtitle ?? '');

    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              trText(
                'Hero highlight (Pixel + Emoji)',
                'हीरो हाइलाइट (पिक्सेल + इमोजी)',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: kHeroEmojiChoices.map((e) {
                  final selected = e == emoji;
                  final isPx = e.startsWith('px:');
                  return InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => setSheetState(() => emoji = e),
                    child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.masalaRed.withValues(alpha: 0.18)
                            : AppColors.creamCard,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: selected
                              ? AppColors.masalaRed
                              : AppColors.inkDark.withValues(alpha: 0.35),
                          width: selected ? 2 : 1,
                        ),
                      ),
                      child: isPx
                          ? PixelEmoji(
                              PixelSpriteX.fromId(e.replaceFirst('px:', '')),
                              size: 22,
                            )
                          : Text(e, style: const TextStyle(fontSize: 20)),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: titleCtrl,
                maxLength: 26,
                onChanged: (_) => setSheetState(() {}),
                decoration: InputDecoration(
                  labelText: tr('Short title', 'छोटा शीर्षक'),
                  hintText: tr('e.g. "Famous Misal"', 'उदा. "फेमस मिसल"'),
                ),
              ),
              TextField(
                controller: subtitleCtrl,
                maxLength: 38,
                decoration: InputDecoration(
                  labelText: tr('Subtitle (optional)', 'सबटाइटल (वैकल्पिक)'),
                  hintText: tr(
                      'e.g. "Spiciest in the lane"', 'उदा. "गली का सबसे तीखा"'),
                ),
              ),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: titleCtrl.text.trim().isEmpty
                    ? null
                    : () => Navigator.pop(context, true),
                child: trText('Save highlight', 'हाइलाइट सेव करें'),
              ),
            ],
          ),
        ),
      ),
    );

    if (result == true && titleCtrl.text.trim().isNotEmpty) {
      final item = HeroItem(
        emoji: emoji,
        title: titleCtrl.text.trim(),
        subtitle: subtitleCtrl.text.trim(),
      );
      setState(() {
        if (editIndex != null) {
          _heroItems[editIndex] = item;
        } else if (_heroItems.length < 4) {
          _heroItems.add(item);
        }
      });
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final updated = _previewVendor;
      await VendorService.updateCard(
        vendorId: widget.vendor.id,
        tagline: updated.tagline.trim(),
        accentHex: updated.accentHex,
        heroItems: updated.heroItems,
        cardConfig: updated.cardConfig,
      );
      widget.onSaved(updated);
      if (mounted) {
        showSnack(context, tr('360° Card saved live!', '360° कार्ड सेव हो गया!'));
      }
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Row(
          children: [
            const PixelEmoji(PixelSprite.sparkle, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: trText('360° CARD STUDIO', '360° कार्ड स्टूडियो',
                  style: AppTypography.posterHeading(size: 18)),
            ),
            TextButton.icon(
              onPressed: () => _cardKey.currentState?.spin360(),
              icon: const Icon(Icons.threesixty),
              label: const Text('360° Spin'),
            ),
            IconButton(
              tooltip: 'Flip Front / Back',
              icon: const Icon(Icons.flip),
              onPressed: () => _cardKey.currentState?.flip(),
            ),
          ],
        ),
        trText(
          'Drag card 360° to preview Front & Back — customers interact with it just like a real card!',
          'कार्ड को 360° घुमाकर आगे और पीछे दोनों तरफ देखें — ग्राहक इसे असली कार्ड की तरह घुमा सकते हैं!',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        VendorDigitalCard3D(
          key: _cardKey,
          vendor: _previewVendor,
          distanceKm: 0.35,
        ),
        const SizedBox(height: 18),
        PosterBox(
          shadowOffset: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              trText('1 · POSTER COLOUR PALETTE', '1 · पोस्टर रंग चुनें',
                  style:
                      AppTypography.mono(size: 11, color: AppColors.masalaRed)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: AppColors.accentPresets.map((p) {
                  final selected = p.hex == _accentHex;
                  return InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => setState(() {
                      _accentHex = p.hex;
                      _config = _config.copyWith(secondaryHex: p.secondaryHex);
                    }),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                colorFromHex(p.hex),
                                colorFromHex(p.secondaryHex),
                              ],
                            ),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: selected
                                  ? AppColors.inkDark
                                  : Colors.black26,
                              width: selected ? 3 : 1.2,
                            ),
                          ),
                          child: selected
                              ? Icon(Icons.check,
                                  color: contrastInkOn(colorFromHex(p.hex)),
                                  size: 20)
                              : null,
                        ),
                        const SizedBox(height: 4),
                        Text(tr(p.labelEn, p.labelHi),
                            style: const TextStyle(fontSize: 10.5)),
                      ],
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              trText('PATTERN TEXTURE', 'कार्ड पैटर्न',
                  style: AppTypography.mono(size: 10, color: AppColors.chai)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: CardPatternStyle.values.map((pat) {
                  return ChoiceChip(
                    selected: _config.pattern == pat,
                    label: ValueListenableBuilder<bool>(
                      valueListenable: isHindiNotifier,
                      builder: (_, isHi, __) => Text(pat.label(isHi)),
                    ),
                    onSelected: (_) =>
                        setState(() => _config = _config.copyWith(pattern: pat)),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              trText('FRAME STYLE', 'बॉर्डर स्टाइल',
                  style: AppTypography.mono(size: 10, color: AppColors.chai)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: CardFrameStyle.values.map((fr) {
                  return ChoiceChip(
                    selected: _config.frameStyle == fr,
                    label: ValueListenableBuilder<bool>(
                      valueListenable: isHindiNotifier,
                      builder: (_, isHi, __) => Text(fr.label(isHi)),
                    ),
                    onSelected: (_) => setState(
                        () => _config = _config.copyWith(frameStyle: fr)),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        PosterBox(
          shadowOffset: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              trText('2 · PIXEL MASCOT, STAMP & BACK DETAILS',
                  '2 · पिक्सेल शुभंकर और बैक जानकारी',
                  style:
                      AppTypography.mono(size: 11, color: AppColors.masalaRed)),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: PixelSprite.values.map((s) {
                    final sel = _config.mascot == s;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => setState(
                            () => _config = _config.copyWith(mascot: s)),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: sel ? AppColors.haldi : AppColors.creamCard,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.inkDark,
                              width: sel ? 2.2 : 1,
                            ),
                          ),
                          child: PixelEmoji(s, size: 26),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _taglineCtrl,
                maxLength: 60,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: tr('Front Tagline', 'टैगलाइन'),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _stampCtrl,
                      maxLength: 16,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: tr('Corner Stamp', 'कॉर्नर स्टैम्प'),
                        hintText: 'SINCE 2014',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _timingsCtrl,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: tr('Timings (Back)', 'समय (पीछे)'),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _storyCtrl,
                maxLines: 2,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: tr('Stall Story (Back face)', 'ठेले की कहानी'),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _hygieneCtrl,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: tr('Hygiene / Freshness Note', 'स्वच्छता नोट'),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Text(tr('Spice Meter:', 'तीखापन:'),
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  Expanded(
                    child: Slider(
                      value: _config.spiceLevel.toDouble(),
                      min: 1,
                      max: 5,
                      divisions: 4,
                      activeColor: AppColors.masalaRed,
                      onChanged: (v) => setState(() =>
                          _config = _config.copyWith(spiceLevel: v.round())),
                    ),
                  ),
                  Row(
                    children: List.generate(
                      _config.spiceLevel,
                      (_) => const Padding(
                        padding: EdgeInsets.only(left: 2),
                        child: PixelEmoji(PixelSprite.chili, size: 15),
                      ),
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 10,
                children: [
                  FilterChip(
                    selected: _config.acceptsUpi,
                    label: const Text('UPI Accepted'),
                    onSelected: (v) => setState(
                        () => _config = _config.copyWith(acceptsUpi: v)),
                  ),
                  FilterChip(
                    selected: _config.acceptsCash,
                    label: const Text('Cash Accepted'),
                    onSelected: (v) => setState(
                        () => _config = _config.copyWith(acceptsCash: v)),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        PosterBox(
          shadowOffset: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  trText('3 · HERO HIGHLIGHTS (UP TO 4)',
                      '3 · हीरो हाइलाइट्स (अधिकतम 4)',
                      style: AppTypography.mono(
                          size: 11, color: AppColors.masalaRed)),
                  Text('${_heroItems.length}/4',
                      style: AppTypography.mono(size: 11)),
                ],
              ),
              const SizedBox(height: 8),
              ..._heroItems.asMap().entries.map((entry) {
                final i = entry.key;
                final h = entry.value;
                return Card(
                  child: ListTile(
                    leading: h.isPixelSprite
                        ? PixelEmoji(h.pixelSprite, size: 26)
                        : Text(h.emoji, style: const TextStyle(fontSize: 22)),
                    title: Text(h.title,
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: h.subtitle.isEmpty ? null : Text(h.subtitle),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => _addOrEditHero(editIndex: i),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () =>
                              setState(() => _heroItems.removeAt(i)),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              if (_heroItems.length < 4)
                OutlinedButton.icon(
                  onPressed: () => _addOrEditHero(),
                  icon: const Icon(Icons.add),
                  label: trText('Add highlight', 'हाइलाइट जोड़ें'),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _saving ? null : _save,
          icon: _saving
              ? const SizedBox(
                  height: 16,
                  width: 16,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
              : const Icon(Icons.save_outlined),
          label: trText('Publish 360° Card', '360° कार्ड प्रकाशित करें'),
        ),
      ],
    );
  }
}

// --- Vendor: Inbox Tab -------------------------------------------------------

class VendorInboxTab extends StatefulWidget {
  final VendorModel vendor;
  const VendorInboxTab({super.key, required this.vendor});

  @override
  State<VendorInboxTab> createState() => _VendorInboxTabState();
}

class _VendorInboxTabState extends State<VendorInboxTab> {
  late final Stream<List<Map<String, dynamic>>> _stream;
  bool _pendingOnly = false;

  @override
  void initState() {
    super.initState();
    _stream = QuestionService.inboxStream(widget.vendor.id);
  }

  Future<void> _replyDialog(QuestionModel q) async {
    final replyCtrl = TextEditingController(text: q.reply ?? '');
    bool drafting = false;

    const quickReplies = [
      'Yes, fresh & hot right now!',
      'Hurry, almost sold out!',
      'Closed now, see you tomorrow!',
    ];

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: trText('Reply to customer', 'ग्राहक को जवाब दें'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PosterBox(
                  color: AppColors.creamCard,
                  shadowOffset: 2,
                  padding: const EdgeInsets.all(10),
                  child: Text(q.text,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: quickReplies
                      .map((r) => ActionChip(
                            label: Text(r, style: const TextStyle(fontSize: 11)),
                            onPressed: () =>
                                setDialogState(() => replyCtrl.text = r),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: drafting
                      ? null
                      : () async {
                          setDialogState(() => drafting = true);
                          final menu =
                              await MenuService.fetchMenu(widget.vendor.id);
                          final draft = await GeminiService.draftVendorReply(
                            vendor: widget.vendor,
                            menu: menu,
                            customerQuestion: q.text,
                          );
                          setDialogState(() {
                            replyCtrl.text = draft;
                            drafting = false;
                          });
                        },
                  icon: drafting
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const GeminiSparkle(size: 14, animate: false),
                  label: trText('Draft with Gemini', 'Gemini से ड्राफ्ट करें'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: replyCtrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: tr('Your reply', 'आपका जवाब'),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: trText('Cancel', 'रद्द करें'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: trText('Send', 'भेजें'),
            ),
          ],
        ),
      ),
    );
    if (result == true && replyCtrl.text.trim().isNotEmpty) {
      try {
        await QuestionService.reply(
          question: q,
          vendorName: widget.vendor.name,
          replyText: replyCtrl.text.trim(),
        );
      } catch (e) {
        if (mounted) showSnack(context, e.toString(), isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
          child: Row(
            children: [
              FilterChip(
                selected: !_pendingOnly,
                label: trText('All Questions', 'सभी प्रश्न'),
                onSelected: (_) => setState(() => _pendingOnly = false),
              ),
              const SizedBox(width: 8),
              FilterChip(
                selected: _pendingOnly,
                label: trText('Pending Only', 'केवल लंबित'),
                onSelected: (_) => setState(() => _pendingOnly = true),
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<List<Map<String, dynamic>>>(
            stream: _stream,
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final all = snapshot.data!
                  .map((m) => QuestionModel.fromMap(m))
                  .toList();
              final questions =
                  _pendingOnly ? all.where((q) => q.isPending).toList() : all;

              if (questions.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const PixelEmoji(PixelSprite.heart, size: 36),
                      const SizedBox(height: 8),
                      trText('No questions yet.', 'अभी तक कोई प्रश्न नहीं।'),
                    ],
                  ),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: questions.length,
                itemBuilder: (context, i) {
                  final q = questions[i];
                  return FadeInSlide(
                    delay: Duration(milliseconds: 35 * i),
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: PosterBox(
                        shadowOffset: 3,
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: PixelEmoji(
                            q.isPending
                                ? PixelSprite.sparkle
                                : PixelSprite.star,
                            size: 26,
                          ),
                          title: Text(q.text,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800)),
                          subtitle: q.reply == null
                              ? trText('Tap to reply (Pending)',
                                  'जवाब देने के लिए टैप करें (लंबित)')
                              : Text('${tr("Reply", "जवाब")}: ${q.reply}'),
                          trailing: Icon(
                            q.isPending ? Icons.schedule : Icons.check_circle,
                            color: q.isPending
                                ? AppColors.haldi
                                : AppColors.pudina,
                          ),
                          onTap: () => _replyDialog(q),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// 360° PHYSICAL-FEEL ANIMATED VENDOR DIGITAL CARD
// -----------------------------------------------------------------------------

class VendorDigitalCard3D extends StatefulWidget {
  final VendorModel vendor;
  final double? distanceKm;
  final bool compact;
  final VoidCallback? onTapCard;

  const VendorDigitalCard3D({
    super.key,
    required this.vendor,
    required this.distanceKm,
    this.compact = false,
    this.onTapCard,
  });

  @override
  State<VendorDigitalCard3D> createState() => _VendorDigitalCard3DState();
}

class _VendorDigitalCard3DState extends State<VendorDigitalCard3D>
    with TickerProviderStateMixin {
  double _angleY = 0.0;
  double _angleX = 0.0;
  int _heroIndex = 0;
  Timer? _heroTimer;

  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );
  double _animStartY = 0;
  double _animEndY = 0;
  double _animStartX = 0;
  double _animEndX = 0;

  @override
  void initState() {
    super.initState();
    _anim.addListener(() {
      final t = Curves.easeOutBack.transform(_anim.value.clamp(0.0, 1.0));
      setState(() {
        _angleY = _animStartY + (_animEndY - _animStartY) * t;
        _angleX = _animStartX + (_animEndX - _animStartX) * t;
      });
    });
    _startAutoRotate();
  }

  void _startAutoRotate() {
    _heroTimer?.cancel();
    if (widget.vendor.heroItems.length > 1) {
      _heroTimer = Timer.periodic(const Duration(seconds: 3), (_) {
        if (!mounted) return;
        setState(() {
          _heroIndex = (_heroIndex + 1) % widget.vendor.heroItems.length;
        });
      });
    }
  }

  @override
  void didUpdateWidget(covariant VendorDigitalCard3D oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.vendor.heroItems.length != widget.vendor.heroItems.length) {
      _heroIndex = 0;
      _startAutoRotate();
    }
  }

  @override
  void dispose() {
    _heroTimer?.cancel();
    _anim.dispose();
    super.dispose();
  }

  void flip() {
    final normalized = (_angleY % (math.pi * 2));
    final isShowingBack = math.cos(normalized) < 0;
    final target = isShowingBack
        ? _angleY - (normalized - math.pi * 2)
        : _angleY + (math.pi - normalized);
    _animateTo(target, 0);
  }

  void spin360() {
    _animateTo(_angleY + math.pi * 2, 0);
  }

  void _animateTo(double targetY, double targetX) {
    _animStartY = _angleY;
    _animEndY = targetY;
    _animStartX = _angleX;
    _animEndX = targetX;
    _anim.forward(from: 0);
  }

  void _onPanUpdate(DragUpdateDetails d) {
    if (_anim.isAnimating) _anim.stop();
    setState(() {
      _angleY += d.delta.dx * 0.014;
      _angleX = (_angleX - d.delta.dy * 0.008).clamp(-0.32, 0.32);
    });
  }

  void _onPanEnd(DragEndDetails d) {
    final vx = d.velocity.pixelsPerSecond.dx;
    if (vx.abs() > 220) {
      final extra = (vx * 0.0018).clamp(-math.pi * 2, math.pi * 2);
      final rawTarget = _angleY + extra;
      final snapped = (rawTarget / math.pi).round() * math.pi;
      _animateTo(snapped, 0);
    } else {
      _animateTo(_angleY, 0);
    }
  }

  bool get _isBackVisible => math.cos(_angleY) < 0;

  @override
  Widget build(BuildContext context) {
    final v = widget.vendor;
    final cfg = v.cardConfig;
    final accent = v.accentColor;
    final secondary = v.secondaryColor;
    final inkOnCard = contrastInkOn(accent);
    final shimmerPos = math.sin(_angleY) * 0.8 + 0.5;

    final matrix = Matrix4.identity()
      ..setEntry(3, 2, 0.0014)
      ..rotateX(_angleX)
      ..rotateY(_angleY);

    return GestureDetector(
      onPanUpdate: _onPanUpdate,
      onPanEnd: _onPanEnd,
      onDoubleTap: flip,
      onTap: widget.onTapCard,
      child: Transform(
        alignment: Alignment.center,
        transform: matrix,
        child: _isBackVisible
            ? Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()..rotateY(math.pi),
                child: _buildCardBack(v, cfg, accent, secondary, shimmerPos),
              )
            : _buildCardFront(
                v, cfg, accent, secondary, inkOnCard, shimmerPos),
      ),
    );
  }

  BoxDecoration _cardShellDecoration(
    VendorCardConfig cfg,
    Color accent,
    Color secondary,
  ) {
    final borderColor = switch (cfg.frameStyle) {
      CardFrameStyle.goldFoil => AppColors.haldi,
      CardFrameStyle.brutalist => AppColors.inkDark,
      CardFrameStyle.ticket => AppColors.creamLight,
      CardFrameStyle.clean => Colors.white24,
    };
    final borderWidth = switch (cfg.frameStyle) {
      CardFrameStyle.brutalist => 2.4,
      CardFrameStyle.goldFoil => 2.6,
      CardFrameStyle.ticket => 2.0,
      CardFrameStyle.clean => 1.0,
    };

    return BoxDecoration(
      borderRadius: BorderRadius.circular(22),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [accent, secondary],
      ),
      border: Border.all(color: borderColor, width: borderWidth),
      boxShadow: [
        if (cfg.frameStyle == CardFrameStyle.brutalist)
          const BoxShadow(
            color: AppColors.inkDark,
            offset: Offset(6, 6),
            blurRadius: 0,
          )
        else
          BoxShadow(
            color: accent.withValues(alpha: 0.36),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
      ],
    );
  }

  Widget _buildCardFront(
    VendorModel v,
    VendorCardConfig cfg,
    Color accent,
    Color secondary,
    Color inkOnCard,
    double shimmerPos,
  ) {
    final hasHero = v.heroItems.isNotEmpty;
    return Container(
      decoration: _cardShellDecoration(cfg, accent, secondary),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _CardPatternPainter(
                style: cfg.pattern,
                color: inkOnCard.withValues(alpha: 0.08),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment(-1.5 + shimmerPos * 2, -1),
                    end: Alignment(-0.3 + shimmerPos * 2, 1),
                    colors: [
                      Colors.transparent,
                      Colors.white.withValues(alpha: 0.16),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(widget.compact ? 15 : 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.haldi,
                        borderRadius: BorderRadius.circular(6),
                        border:
                            Border.all(color: AppColors.inkDark, width: 1.2),
                      ),
                      child: Text(
                        cfg.stampText.toUpperCase(),
                        style: AppTypography.mono(
                          size: 9,
                          color: AppColors.inkDark,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    if (widget.distanceKm != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.black26,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          formatDistance(widget.distanceKm),
                          style: AppTypography.mono(
                              size: 9, color: Colors.white),
                        ),
                      ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: v.isOpen
                            ? AppColors.pudina
                            : Colors.black.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white54, width: 1),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          PulsingDot(
                            color: v.isOpen ? Colors.white : Colors.white54,
                            size: 7,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            v.isOpen ? tr('OPEN', 'खुला') : tr('CLOSED', 'बंद'),
                            style: AppTypography.mono(
                                size: 9, color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    InkWell(
                      onTap: flip,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.black26,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(Icons.threesixty,
                            size: 16, color: inkOnCard),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.creamLight,
                        borderRadius: BorderRadius.circular(14),
                        border:
                            Border.all(color: AppColors.inkDark, width: 1.8),
                      ),
                      child: PixelEmoji(cfg.mascot,
                          size: widget.compact ? 30 : 36),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            v.name.isEmpty
                                ? tr('Unnamed stall', 'अनाम दुकान')
                                : v.name,
                            style: AppTypography.posterHeading(
                              size: widget.compact ? 19 : 23,
                              color: inkOnCard,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (v.tagline.trim().isNotEmpty)
                            Text(
                              v.tagline,
                              style: TextStyle(
                                color: inkOnCard.withValues(alpha: 0.9),
                                fontStyle: FontStyle.italic,
                                fontSize: widget.compact ? 12 : 13,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text(
                      v.category.toUpperCase(),
                      style: AppTypography.mono(
                        size: 10,
                        color: inkOnCard.withValues(alpha: 0.8),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ...List.generate(
                      cfg.spiceLevel,
                      (_) => const Padding(
                        padding: EdgeInsets.only(right: 2),
                        child: PixelEmoji(PixelSprite.chili, size: 12),
                      ),
                    ),
                    const Spacer(),
                    if (cfg.acceptsUpi)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.creamLight,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text('UPI ✓',
                            style: AppTypography.mono(
                                size: 8.5, color: AppColors.inkDark)),
                      ),
                  ],
                ),
                SizedBox(height: widget.compact ? 10 : 14),
                if (hasHero)
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 420),
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: SlideTransition(
                        position: Tween<Offset>(
                                begin: const Offset(0.12, 0), end: Offset.zero)
                            .animate(anim),
                        child: child,
                      ),
                    ),
                    child: Container(
                      key: ValueKey(_heroIndex),
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.24),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.25)),
                      ),
                      child: Row(
                        children: [
                          v.heroItems[_heroIndex].isPixelSprite
                              ? PixelEmoji(
                                  v.heroItems[_heroIndex].pixelSprite,
                                  size: 26)
                              : Text(v.heroItems[_heroIndex].emoji,
                                  style: const TextStyle(fontSize: 24)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  v.heroItems[_heroIndex].title,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (v.heroItems[_heroIndex]
                                    .subtitle
                                    .isNotEmpty)
                                  Text(
                                    v.heroItems[_heroIndex].subtitle,
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.85),
                                      fontSize: 11,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                              ],
                            ),
                          ),
                          if (v.heroItems.length > 1)
                            Row(
                              children:
                                  List.generate(v.heroItems.length, (i) {
                                return Container(
                                  margin:
                                      const EdgeInsets.symmetric(horizontal: 2),
                                  width: i == _heroIndex ? 14 : 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(
                                        alpha: i == _heroIndex ? 0.95 : 0.4),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                );
                              }),
                            ),
                        ],
                      ),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const PixelEmoji(PixelSprite.sparkle, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            tr('Drag 360° ↻ to inspect stall story & timings',
                                'कहानी और समय देखने के लिए 360° घुमाएं ↻'),
                            style: TextStyle(
                                color: inkOnCard.withValues(alpha: 0.9),
                                fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardBack(
    VendorModel v,
    VendorCardConfig cfg,
    Color accent,
    Color secondary,
    double shimmerPos,
  ) {
    return Container(
      decoration: _cardShellDecoration(cfg, AppColors.inkDark, secondary),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment(-1.5 + shimmerPos * 2, -1),
                    end: Alignment(-0.3 + shimmerPos * 2, 1),
                    colors: [
                      Colors.transparent,
                      AppColors.haldi.withValues(alpha: 0.12),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(widget.compact ? 15 : 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: accent,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'KHANA KHABAR PASS',
                        style:
                            AppTypography.mono(size: 9, color: Colors.white),
                      ),
                    ),
                    const Spacer(),
                    const GeminiSparkle(size: 15, animate: false),
                    const SizedBox(width: 6),
                    InkWell(
                      onTap: flip,
                      child: const Icon(Icons.flip,
                          size: 18, color: AppColors.haldi),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  cfg.story,
                  style: const TextStyle(
                    color: AppColors.creamLight,
                    fontSize: 12.5,
                    height: 1.35,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(Icons.schedule,
                        size: 14, color: AppColors.haldi),
                    const SizedBox(width: 6),
                    Text(cfg.timings,
                        style: AppTypography.mono(
                            size: 11, color: AppColors.haldi)),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.verified_outlined,
                        size: 14, color: AppColors.pudina),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        cfg.hygieneNote,
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 11.5),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        v.address,
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 11),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 44,
                      height: 44,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppColors.creamLight,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child:
                          CustomPaint(painter: _MiniQrPainter(v.id.hashCode)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CardPatternPainter extends CustomPainter {
  final CardPatternStyle style;
  final Color color;
  _CardPatternPainter({required this.style, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (style == CardPatternStyle.solid) return;
    final p = Paint()
      ..color = color
      ..strokeWidth = 2;

    switch (style) {
      case CardPatternStyle.stripes:
        for (double x = -size.height; x < size.width + size.height; x += 18) {
          canvas.drawLine(
              Offset(x, 0), Offset(x + size.height * 0.6, size.height), p);
        }
        break;
      case CardPatternStyle.dots:
        for (double y = 12; y < size.height; y += 18) {
          for (double x = 12; x < size.width; x += 18) {
            canvas.drawCircle(Offset(x, y), 2.5, p);
          }
        }
        break;
      case CardPatternStyle.checks:
        const step = 22.0;
        for (double y = 0; y < size.height; y += step) {
          for (double x = 0; x < size.width; x += step) {
            if (((x ~/ step) + (y ~/ step)) % 2 == 0) {
              canvas.drawRect(Rect.fromLTWH(x, y, step, step), p);
            }
          }
        }
        break;
      case CardPatternStyle.grid:
        for (double x = 0; x < size.width; x += 20) {
          canvas.drawLine(
              Offset(x, 0), Offset(x, size.height), p..strokeWidth = 1);
        }
        for (double y = 0; y < size.height; y += 20) {
          canvas.drawLine(
              Offset(0, y), Offset(size.width, y), p..strokeWidth = 1);
        }
        break;
      case CardPatternStyle.solid:
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _CardPatternPainter old) =>
      old.style != style || old.color != color;
}

class _MiniQrPainter extends CustomPainter {
  final int seed;
  _MiniQrPainter(this.seed);

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = AppColors.inkDark;
    const grid = 6;
    final cell = size.width / grid;
    for (var r = 0; r < grid; r++) {
      for (var c = 0; c < grid; c++) {
        final corner = (r < 2 && c < 2) ||
            (r < 2 && c >= grid - 2) ||
            (r >= grid - 2 && c < 2);
        final bit = ((seed >> ((r * grid + c) % 24)) & 1) == 1;
        if (corner || bit) {
          canvas.drawRect(
              Rect.fromLTWH(c * cell, r * cell, cell - 0.5, cell - 0.5), p);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MiniQrPainter old) => old.seed != seed;
}

// -----------------------------------------------------------------------------
// CUSTOMER SHELL & DISCOVERY FEED
// -----------------------------------------------------------------------------

class CustomerShell extends StatelessWidget {
  const CustomerShell({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 12,
        title: Row(
          children: [
            const KhanaKhabarMark(size: 30),
            const SizedBox(width: 8),
            Expanded(
              child: trText('Nearby Thelas', 'आस-पास के ठेले'),
            ),
          ],
        ),
        actions: [
          if (demoModeRoleNotifier.value != null)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ActionChip(
                backgroundColor: AppColors.haldi,
                label: Text(
                  tr('Vendor Demo', 'विक्रेता डेमो'),
                  style: AppTypography.mono(size: 9, color: AppColors.inkDark),
                ),
                onPressed: () => demoModeRoleNotifier.value = 'vendor',
              ),
            ),
          const LangToggleButton(),
          const NotificationBellButton(),
          const SettingsIconButton(),
          const SizedBox(width: 4),
        ],
      ),
      body: const StreetFoodSketchBackground(child: NearbyVendorsTab()),
    );
  }
}

class NearbyVendorsTab extends StatefulWidget {
  const NearbyVendorsTab({super.key});

  @override
  State<NearbyVendorsTab> createState() => _NearbyVendorsTabState();
}

class _NearbyVendorsTabState extends State<NearbyVendorsTab> {
  Position? _position;
  bool _locating = true;
  String _search = '';
  String _categoryFilter = 'all';
  bool _openOnly = false;
  bool _favoritesOnly = false;
  final Set<String> _favoriteIds = {};
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tryLocate();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _tryLocate() async {
    final pos = await LocationService.requestAndGetPosition();
    if (mounted) {
      setState(() {
        _position = pos;
        _locating = false;
      });
    }
  }

  List<VendorModel> _sortAndFilter(List<VendorModel> vendors) {
    final query = _search.trim().toLowerCase();
    var filtered = vendors.where((v) {
      if (_openOnly && !v.isOpen) return false;
      if (_favoritesOnly && !_favoriteIds.contains(v.id)) return false;
      if (_categoryFilter != 'all' &&
          v.category.toLowerCase() != _categoryFilter) {
        return false;
      }
      if (query.isEmpty) return true;
      return v.name.toLowerCase().contains(query) ||
          v.category.toLowerCase().contains(query) ||
          v.address.toLowerCase().contains(query) ||
          v.tagline.toLowerCase().contains(query);
    }).toList();

    double? distanceFor(VendorModel v) {
      if (_position == null || !v.hasLocation) return null;
      return LocationService.distanceKm(
        _position!.latitude,
        _position!.longitude,
        v.latitude!,
        v.longitude!,
      );
    }

    filtered.sort((a, b) {
      if (a.isOpen != b.isOpen) return a.isOpen ? -1 : 1;
      final da = distanceFor(a);
      final db = distanceFor(b);
      if (da == null && db == null) return 0;
      if (da == null) return 1;
      if (db == null) return -1;
      return da.compareTo(db);
    });
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    const categories = [
      ('all', 'All', 'सभी', PixelSprite.thela),
      ('chaat', 'Chaat', 'चाट', PixelSprite.misal),
      ('tea', 'Chai', 'चाय', PixelSprite.chai),
      ('snacks', 'Snacks', 'नाश्ता', PixelSprite.samosa),
      ('thali', 'Thali', 'थाली', PixelSprite.vadapav),
    ];

    return Column(
      children: [
        const PptMarqueeTicker(
          backgroundColor: AppColors.inkDark,
          textColor: AppColors.haldi,
          text:
              '02 · CUSTOMER DISCOVERY  ✦  OPEN STALLS FIRST  ✦  LIVE AVAILABILITY  ✦  DRAG CARDS 360°  ✦  GEMINI LIVE MENU Q&A  ✦  ',
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _search = v),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _search.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() => _search = '');
                      },
                    ),
              hintText: tr('Search stall, dish type or area…',
                  'नाम, श्रेणी या इलाके से खोजें…'),
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            children: [
              FilterChip(
                selected: _openOnly,
                selectedColor: AppColors.pudina.withValues(alpha: 0.25),
                avatar: PulsingDot(
                  color: _openOnly ? AppColors.pudina : AppColors.chai,
                  size: 8,
                ),
                label: trText('Open Now', 'अभी खुला'),
                onSelected: (v) => setState(() => _openOnly = v),
              ),
              const SizedBox(width: 6),
              FilterChip(
                selected: _favoritesOnly,
                avatar: const PixelEmoji(PixelSprite.heart, size: 15),
                label: trText('Saved', 'पसंदीदा'),
                onSelected: (v) => setState(() => _favoritesOnly = v),
              ),
              const SizedBox(width: 6),
              ...categories.map((c) {
                final sel = _categoryFilter == c.$1;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    selected: sel,
                    selectedColor: AppColors.haldi,
                    avatar: PixelEmoji(c.$4, size: 15),
                    label: trText(c.$2, c.$3),
                    onSelected: (_) => setState(() => _categoryFilter = c.$1),
                  ),
                );
              }),
            ],
          ),
        ),
        if (!_locating && _position == null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
            child: PosterBox(
              color: AppColors.haldi.withValues(alpha: 0.3),
              shadowOffset: 2,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                children: [
                  const Icon(Icons.location_off_outlined, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: trText(
                      'Turn on location to sort nearest stalls first',
                      'नज़दीकी ठेले पहले देखने के लिए लोकेशन चालू करें',
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      setState(() => _locating = true);
                      await _tryLocate();
                    },
                    child: trText('Enable', 'चालू करें'),
                  ),
                ],
              ),
            ),
          ),
        Expanded(
          child: StreamBuilder<List<Map<String, dynamic>>>(
            stream: VendorService.vendorsStream(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final vendors =
                  snapshot.data!.map((m) => VendorModel.fromMap(m)).toList();
              final sorted = _sortAndFilter(vendors);
              final openCount = vendors.where((v) => v.isOpen).length;

              if (sorted.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const PixelEmoji(PixelSprite.thela, size: 46),
                      const SizedBox(height: 10),
                      trText('No matching stalls found.',
                          'कोई मेल खाने वाली दुकान नहीं मिली।'),
                    ],
                  ),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 20),
                itemCount: sorted.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10, left: 2),
                      child: Row(
                        children: [
                          const PixelEmoji(PixelSprite.fire, size: 16),
                          const SizedBox(width: 6),
                          Text(
                            '${sorted.length} ${tr("STALLS", "ठेले")} · $openCount ${tr("OPEN NOW", "अभी खुले")}',
                            style: AppTypography.mono(
                                size: 11, color: AppColors.masalaRed),
                          ),
                          const Spacer(),
                          Text(
                            tr('DRAG ANY CARD 360° ↻', 'कार्ड 360° घुमाएं ↻'),
                            style: AppTypography.mono(
                                size: 9.5, color: AppColors.chai),
                          ),
                        ],
                      ),
                    );
                  }

                  final i = index - 1;
                  final v = sorted[i];
                  final distance = (_position != null && v.hasLocation)
                      ? LocationService.distanceKm(
                          _position!.latitude,
                          _position!.longitude,
                          v.latitude!,
                          v.longitude!,
                        )
                      : null;
                  final isFav = _favoriteIds.contains(v.id);

                  return FadeInSlide(
                    delay: Duration(milliseconds: 30 * i),
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Column(
                        children: [
                          VendorDigitalCard3D(
                            vendor: v,
                            distanceKm: distance,
                            compact: true,
                            onTapCard: () => Navigator.of(context).push(
                              fadeSlideRoute(VendorDetailScreen(
                                vendor: v,
                                distanceKm: distance,
                              )),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(
                                top: 6, left: 6, right: 6),
                            child: Row(
                              children: [
                                InkWell(
                                  onTap: () => setState(() {
                                    isFav
                                        ? _favoriteIds.remove(v.id)
                                        : _favoriteIds.add(v.id);
                                  }),
                                  child: Row(
                                    children: [
                                      Icon(
                                        isFav
                                            ? Icons.favorite
                                            : Icons.favorite_border,
                                        size: 18,
                                        color: isFav
                                            ? AppColors.masalaRed
                                            : AppColors.chai,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        isFav
                                            ? tr('Saved', 'सेव्ड')
                                            : tr('Save', 'सेव'),
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                                const Spacer(),
                                TextButton.icon(
                                  onPressed: () => Navigator.of(context).push(
                                    fadeSlideRoute(VendorDetailScreen(
                                      vendor: v,
                                      distanceKm: distance,
                                    )),
                                  ),
                                  icon: const Icon(Icons.restaurant_menu,
                                      size: 16),
                                  label: trText('Menu & Gemini Q&A →',
                                      'मेन्यू और Gemini सवाल →'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// VENDOR DETAIL SCREEN (Customer View + Grounded Gemini Assistant + Reviews)
// -----------------------------------------------------------------------------

class VendorDetailScreen extends StatefulWidget {
  final VendorModel vendor;
  final double? distanceKm;
  const VendorDetailScreen({super.key, required this.vendor, this.distanceKm});

  @override
  State<VendorDetailScreen> createState() => _VendorDetailScreenState();
}

class _VendorDetailScreenState extends State<VendorDetailScreen> {
  List<RatingModel> _ratings = [];
  bool _loadingRatings = true;

  @override
  void initState() {
    super.initState();
    _loadRatings();
  }

  Future<void> _loadRatings() async {
    setState(() => _loadingRatings = true);
    final ratings = await RatingService.fetchForVendor(widget.vendor.id);
    if (mounted) {
      setState(() {
        _ratings = ratings;
        _loadingRatings = false;
      });
    }
  }

  Future<void> _openAssistant(List<MenuItemModel> menu,
      {String? initialQuestion}) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => _AssistantSheet(
        vendor: widget.vendor,
        menu: menu,
        initialQuestion: initialQuestion,
      ),
    );
  }

  Future<void> _rateDialog() async {
    int stars = 5;
    final commentCtrl = TextEditingController();
    const quickTags = ['Fresh & Hot', 'Super Spicy', 'Great Value', 'Clean'];
    await showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (sbCtx, setDialogState) => AlertDialog(
          title: trText("Rate today's visit", 'आज की विज़िट को रेट करें'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) {
                  final filled = i < stars;
                  return IconButton(
                    icon: filled
                        ? const PixelEmoji(PixelSprite.star, size: 26)
                        : Icon(Icons.star_border,
                            color: AppColors.chai.withValues(alpha: 0.6),
                            size: 28),
                    onPressed: () => setDialogState(() => stars = i + 1),
                  );
                }),
              ),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: quickTags
                    .map((t) => ActionChip(
                          label: Text(t, style: const TextStyle(fontSize: 11)),
                          onPressed: () {
                            final cur = commentCtrl.text.trim();
                            setDialogState(() {
                              commentCtrl.text = cur.isEmpty ? t : '$cur · $t';
                            });
                          },
                        ))
                    .toList(),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: commentCtrl,
                decoration: InputDecoration(
                  labelText: tr('Comment (optional)', 'टिप्पणी (वैकल्पिक)'),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: trText('Cancel', 'रद्द करें'),
            ),
            FilledButton(
              onPressed: () async {
                Navigator.pop(dialogCtx);
                final customerId = supabase.auth.currentUser?.id ??
                    (demoModeRoleNotifier.value != null ? 'demo-cust' : null);
                if (customerId == null) return;
                final error = await RatingService.submit(
                  vendorId: widget.vendor.id,
                  customerId: customerId,
                  stars: stars,
                  comment: commentCtrl.text.trim().isEmpty
                      ? null
                      : commentCtrl.text.trim(),
                );
                if (!mounted) return;
                if (error != null) {
                  showSnack(context, error, isError: true);
                } else {
                  showSnack(context,
                      tr('Thanks for rating!', 'रेटिंग के लिए धन्यवाद!'));
                  _loadRatings();
                }
              },
              child: trText('Submit', 'सबमिट करें'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = todayDateString();
    final todayRatings = _ratings.where((r) => r.date == today).toList();
    double? overallAvg;
    if (_ratings.isNotEmpty) {
      overallAvg =
          _ratings.map((r) => r.stars).reduce((a, b) => a + b) / _ratings.length;
    }
    double? todayAvg;
    if (todayRatings.isNotEmpty) {
      todayAvg = todayRatings.map((r) => r.stars).reduce((a, b) => a + b) /
          todayRatings.length;
    }
    final commentedRatings =
        _ratings.where((r) => (r.comment ?? '').trim().isNotEmpty).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.vendor.name),
        actions: const [LangToggleButton(), SizedBox(width: 12)],
      ),
      body: StreetFoodSketchBackground(
        child: StreamBuilder<List<Map<String, dynamic>>>(
          stream: MenuService.menuStream(widget.vendor.id),
          builder: (context, snapshot) {
            final menu = (snapshot.data ?? [])
                .map((m) => MenuItemModel.fromMap(m))
                .toList();

            return ListView(
              padding: const EdgeInsets.all(14),
              children: [
                VendorDigitalCard3D(
                  vendor: widget.vendor,
                  distanceKm: widget.distanceKm,
                ),
                const SizedBox(height: 6),
                Center(
                  child: Text(
                    tr('↻ Drag card 360° or double-tap to flip for story & timings',
                        '↻ कहानी और समय देखने के लिए कार्ड 360° घुमाएं या डबल-टैप करें'),
                    style: AppTypography.mono(size: 10, color: AppColors.chai),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 12),
                PosterBox(
                  shadowOffset: 3,
                  child: Row(
                    children: [
                      const Icon(Icons.location_on,
                          color: AppColors.masalaRed),
                      const SizedBox(width: 8),
                      Expanded(child: Text(widget.vendor.address)),
                      TextButton.icon(
                        onPressed: () => openMaps(widget.vendor.address),
                        icon: const Icon(Icons.directions),
                        label: trText('Maps', 'दिशा'),
                      ),
                    ],
                  ),
                ),
                if (widget.vendor.isSampleData)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      tr('(Sample data — seeded demo stall)',
                          '(नमूना डेटा — डेमो ठेला)'),
                      style:
                          AppTypography.mono(size: 10, color: AppColors.chai),
                    ),
                  ),
                const SizedBox(height: 10),
                PosterBox(
                  color: AppColors.creamCard,
                  shadowOffset: 3,
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _RatingColumn(
                            titleEn: "TODAY'S RATING",
                            titleHi: 'आज की रेटिंग',
                            avg: todayAvg,
                            count: todayRatings.length,
                          ),
                          Container(
                              width: 1.5,
                              height: 46,
                              color: AppColors.inkDark.withValues(alpha: 0.2)),
                          _RatingColumn(
                            titleEn: 'OVERALL',
                            titleHi: 'कुल',
                            avg: overallAvg,
                            count: _ratings.length,
                          ),
                        ],
                      ),
                      if (!_loadingRatings && _ratings.length < 5) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.haldi,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.inkDark),
                          ),
                          child: trText(
                            'Limited feedback (< 5 ratings) — sample size shown honestly',
                            'सीमित प्रतिक्रिया (5 से कम रेटिंग)',
                            style: AppTypography.mono(
                                size: 9.5, color: AppColors.inkDark),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const PixelEmoji(PixelSprite.misal, size: 22),
                    const SizedBox(width: 8),
                    trText(
                      'LIVE MENU · लाइव मेन्यू',
                      'लाइव मेन्यू · LIVE MENU',
                      style: AppTypography.posterHeading(size: 17),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (menu.isEmpty)
                  PosterBox(
                    shadowOffset: 2,
                    child: trText(
                      'No menu published yet.',
                      'अभी तक कोई मेन्यू प्रकाशित नहीं हुआ।',
                    ),
                  )
                else
                  ...menu.asMap().entries.map(
                    (entry) {
                      final item = entry.value;
                      final soldOut =
                          item.availability == MenuAvailability.soldOut;
                      return FadeInSlide(
                        delay: Duration(milliseconds: 35 * entry.key),
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: PosterBox(
                            shadowOffset: 3,
                            color: soldOut ? Colors.grey.shade200 : null,
                            child: Row(
                              children: [
                                PixelEmoji(
                                    PixelSpriteX.guessForDish(item.name),
                                    size: 28),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.name,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15,
                                          decoration: soldOut
                                              ? TextDecoration.lineThrough
                                              : null,
                                        ),
                                      ),
                                      Text(
                                        '₹${item.price} · ${tr("updated", "अपडेट")} ${formatTimeAgo(item.updatedAt)}',
                                        style: AppTypography.mono(
                                            size: 10, color: AppColors.chai),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: item.availability.color,
                                    borderRadius: BorderRadius.circular(8),
                                    border:
                                        Border.all(color: AppColors.inkDark),
                                  ),
                                  child: ValueListenableBuilder<bool>(
                                    valueListenable: isHindiNotifier,
                                    builder: (_, isHi, __) => Text(
                                      item.availability.label(isHi),
                                      style: AppTypography.mono(
                                        size: 9.5,
                                        color: contrastInkOn(
                                            item.availability.color),
                                      ),
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: tr('Ask Gemini about this dish',
                                      'इस डिश के बारे में पूछें'),
                                  icon: const GeminiSparkle(
                                      size: 18, animate: false),
                                  onPressed: () => _openAssistant(
                                    menu,
                                    initialQuestion:
                                        'Is ${item.name} available right now and what is the price?',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                if (commentedRatings.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  trText('RECENT REVIEWS', 'हाल की समीक्षाएं',
                      style: AppTypography.mono(
                          size: 11, color: AppColors.masalaRed)),
                  const SizedBox(height: 6),
                  ...commentedRatings.take(3).map(
                        (r) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: PosterBox(
                            shadowOffset: 2,
                            padding: const EdgeInsets.all(10),
                            child: Row(
                              children: [
                                Text('${r.stars}★',
                                    style: AppTypography.mono(
                                        size: 13, color: AppColors.haldi)),
                                const SizedBox(width: 10),
                                Expanded(child: Text(r.comment!)),
                                Text(r.date,
                                    style: AppTypography.mono(
                                        size: 9, color: AppColors.chai)),
                              ],
                            ),
                          ),
                        ),
                      ),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _openAssistant(menu),
                        icon: const GeminiSparkle(size: 16, animate: false),
                        label: trText('Ask Gemini', 'Gemini से पूछें'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _rateDialog,
                        icon: const PixelEmoji(PixelSprite.star, size: 16),
                        label: trText('Rate today', 'आज रेट करें'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _RatingColumn extends StatelessWidget {
  final String titleEn;
  final String titleHi;
  final double? avg;
  final int count;

  const _RatingColumn({
    required this.titleEn,
    required this.titleHi,
    required this.avg,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        trText(titleEn, titleHi,
            style: AppTypography.mono(size: 10, color: AppColors.chai)),
        const SizedBox(height: 2),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              avg == null ? '—' : avg!.toStringAsFixed(1),
              style: AppTypography.posterHeading(size: 24),
            ),
            if (avg != null) ...[
              const SizedBox(width: 4),
              const PixelEmoji(PixelSprite.star, size: 18),
            ],
          ],
        ),
        Text(
          tr('$count ratings', '$count रेटिंग'),
          style: AppTypography.mono(size: 10, color: AppColors.chai),
        ),
      ],
    );
  }
}

// --- Multi-Turn Grounded Customer Assistant Bottom Sheet ----------------------

class _ChatBubble {
  final bool isUser;
  final String text;
  final bool foundInMenu;
  final bool usedFallback;
  final String? sourceQuestion;
  bool forwarded = false;

  _ChatBubble({
    required this.isUser,
    required this.text,
    this.foundInMenu = true,
    this.usedFallback = false,
    this.sourceQuestion,
  });
}

class _AssistantSheet extends StatefulWidget {
  final VendorModel vendor;
  final List<MenuItemModel> menu;
  final String? initialQuestion;

  const _AssistantSheet({
    required this.vendor,
    required this.menu,
    this.initialQuestion,
  });

  @override
  State<_AssistantSheet> createState() => _AssistantSheetState();
}

class _AssistantSheetState extends State<_AssistantSheet> {
  final _questionCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final List<_ChatBubble> _messages = [];
  bool _loading = false;

  static const _quickPrompts = [
    'Are you open right now?',
    'What is available on the menu?',
    'Kya misal available hai?',
    'What is the cheapest item?',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialQuestion != null &&
        widget.initialQuestion!.trim().isNotEmpty) {
      _questionCtrl.text = widget.initialQuestion!;
      WidgetsBinding.instance.addPostFrameCallback((_) => _ask());
    }
  }

  @override
  void dispose() {
    _questionCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _ask([String? overrideText]) async {
    final question = (overrideText ?? _questionCtrl.text).trim();
    if (question.isEmpty || _loading) return;

    _questionCtrl.clear();
    setState(() {
      _loading = true;
      _messages.add(_ChatBubble(isUser: true, text: question));
    });
    _scrollToBottom();

    try {
      final reply = await GeminiService.askAssistant(
        vendor: widget.vendor,
        menu: widget.menu,
        question: question,
      );
      if (!mounted) return;
      setState(() {
        _messages.add(_ChatBubble(
          isUser: false,
          text: reply.answer,
          foundInMenu: reply.foundInMenu,
          usedFallback: reply.usedFallback,
          sourceQuestion: question,
        ));
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _messages.add(_ChatBubble(
          isUser: false,
          text: tr(
            'Could not reach assistant right now. You can send this question straight to the vendor.',
            'सहायक से अभी संपर्क नहीं हो पाया। आप यह प्रश्न सीधे विक्रेता को भेज सकते हैं।',
          ),
          foundInMenu: false,
          sourceQuestion: question,
        ));
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
        _scrollToBottom();
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _forwardToVendor(_ChatBubble bubble) async {
    final customerId = supabase.auth.currentUser?.id ??
        (demoModeRoleNotifier.value != null ? 'demo-cust' : null);
    if (customerId == null || bubble.sourceQuestion == null) return;
    try {
      await QuestionService.ask(
        vendor: widget.vendor,
        customerId: customerId,
        text: bubble.sourceQuestion!,
      );
      if (mounted) {
        setState(() => bubble.forwarded = true);
      }
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 14, 16, bottomInset + 16),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.68,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const GeminiSparkle(size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: trText(
                      'Ask Gemini · ${widget.vendor.name}',
                      'Gemini से पूछें · ${widget.vendor.name}',
                      style: AppTypography.posterHeading(size: 16),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              Text(
                tr(
                  'Grounded strictly in the vendor\'s live menu & stall info.',
                  'केवल विक्रेता के लाइव मेन्यू और जानकारी पर आधारित।',
                ),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _quickPrompts
                      .map((p) => Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ActionChip(
                              backgroundColor: AppColors.creamCard,
                              label: Text(p,
                                  style: const TextStyle(fontSize: 11)),
                              onPressed: _loading ? null : () => _ask(p),
                            ),
                          ))
                      .toList(),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: _messages.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const PixelEmoji(PixelSprite.sparkle, size: 36),
                            const SizedBox(height: 8),
                            trText(
                              'Ask about prices, spice, timings or availability!',
                              'कीमत, उपलब्धता या समय के बारे में पूछें!',
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollCtrl,
                        itemCount: _messages.length + (_loading ? 1 : 0),
                        itemBuilder: (context, i) {
                          if (_loading && i == _messages.length) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                children: [
                                  const GeminiSparkle(size: 18),
                                  const SizedBox(width: 8),
                                  trText(
                                    'Checking live menu…',
                                    'लाइव मेन्यू देख रहे हैं…',
                                    style: AppTypography.mono(
                                        size: 11, color: AppColors.chai),
                                  ),
                                ],
                              ),
                            );
                          }
                          final m = _messages[i];
                          return Align(
                            alignment: m.isUser
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              constraints: BoxConstraints(
                                  maxWidth:
                                      MediaQuery.of(context).size.width * 0.78),
                              child: PosterBox(
                                shadowOffset: 2,
                                color: m.isUser
                                    ? AppColors.masalaRed
                                    : AppColors.creamCard,
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      m.text,
                                      style: TextStyle(
                                        color: m.isUser
                                            ? Colors.white
                                            : AppColors.inkDark,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    if (!m.isUser) ...[
                                      const SizedBox(height: 5),
                                      Text(
                                        m.usedFallback
                                            ? '(From published menu · offline mode)'
                                            : '(From the vendor\'s published information)',
                                        style: AppTypography.mono(
                                            size: 9, color: AppColors.chai),
                                      ),
                                      if (!m.foundInMenu && !m.forwarded)
                                        Padding(
                                          padding:
                                              const EdgeInsets.only(top: 8),
                                          child: OutlinedButton.icon(
                                            onPressed: () =>
                                                _forwardToVendor(m),
                                            icon: const Icon(
                                                Icons.forward_to_inbox,
                                                size: 16),
                                            label: trText(
                                              'Send to vendor',
                                              'विक्रेता को भेजें',
                                            ),
                                          ),
                                        ),
                                      if (m.forwarded)
                                        Padding(
                                          padding:
                                              const EdgeInsets.only(top: 6),
                                          child: Text(
                                            tr('Sent to vendor inbox ✓',
                                                'विक्रेता को भेज दिया गया ✓'),
                                            style: const TextStyle(
                                              color: AppColors.pudina,
                                              fontWeight: FontWeight.w800,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _questionCtrl,
                      onSubmitted: (_) => _ask(),
                      decoration: InputDecoration(
                        hintText: tr(
                          'e.g. "Is misal available right now?"',
                          'उदा. "क्या अभी मिसल उपलब्ध है?"',
                        ),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _loading ? null : () => _ask(),
                    child: _loading
                        ? const SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.send, size: 18),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
