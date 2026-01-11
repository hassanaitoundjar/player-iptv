import '../exports/app_exports.dart';

class AppTheme {
  // App Colors (Netflix Style)
  static const Color primaryPurple = Color(0xFFE50914); // Netflix Red
  static const Color secondaryOrange = Color(0xFFB20710); // Netflix Dark Red
  static const Color accentPink = Color(0xFFE50914); // Red Accent
  static const Color backgroundPurple =
      Color(0xFF141414); // Netflix Black (Background)
  static const Color backgroundBlack = Color(0xFF000000); // Pure Black
  static const Color surfaceDark =
      Color(0xFF1F1F1F); // Netflix Dark Grey (Surface)
  static const Color favoriteRed = Color(0xFFE50914); // Favorites color

  // Legacy Colors (keeping for compatibility - updated to OPUS colors)
  static const Color primaryColor = primaryPurple;
  static const Color secondaryColor = secondaryOrange;
  static const Color accentColor = accentPink;
  static const Color backgroundColor = backgroundPurple;
  static const Color surfaceColor = surfaceDark;
  static const Color cardColor = surfaceDark;
  static const Color textPrimaryColor = Color(0xFFFFFFFF);
  static const Color textSecondaryColor = Color(0xFFB0B0B0);
  static const Color errorColor = Color(0xFFFF4757);
  static const Color successColor = Color(0xFF3BDE7C);
  static const Color warningColor = Color(0xFFFFA502);

  // Backward compatibility aliases (OPUS colors)
  static const Color primaryGreen = primaryPurple; // Netflix Red
  static const Color backgroundDark =
      backgroundPurple; // Dark purple background

  // Gradients (OPUS Style)
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF8E060C), primaryPurple], // Darker Red to Red
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient accentGradient = LinearGradient(
    colors: [Color(0xFFE50914), Color(0xFFB20710)], // Red to Dark Red
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient darkGradient = LinearGradient(
    colors: [backgroundPurple, backgroundBlack],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  // Background gradient for screens
  static const LinearGradient backgroundGradient = LinearGradient(
    colors: [backgroundPurple, backgroundBlack],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Theme Data
  static ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: backgroundBlack, // Pure black for scaffold
    primaryColor: primaryColor,
    colorScheme: const ColorScheme.dark(
      primary: primaryPurple,
      secondary: secondaryOrange,
      tertiary: accentPink,
      surface: surfaceColor,
      error: errorColor,
      onPrimary: textPrimaryColor,
      onSecondary: textPrimaryColor,
      onSurface: textPrimaryColor,
      onError: textPrimaryColor,
    ),

    // App Bar Theme
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
      iconTheme: const IconThemeData(color: textPrimaryColor),
      titleTextStyle: GoogleFonts.poppins(
        color: textPrimaryColor,
        fontSize: 20,
        fontWeight: FontWeight.w600,
      ),
    ),

    // Card Theme
    cardTheme: CardThemeData(
      color: cardColor,
      elevation: 4,
      shadowColor: Colors.black45,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    ),

    // Text Theme
    textTheme: TextTheme(
      displayLarge: GoogleFonts.poppins(
        fontSize: 32,
        fontWeight: FontWeight.bold,
        color: textPrimaryColor,
      ),
      displayMedium: GoogleFonts.poppins(
        fontSize: 28,
        fontWeight: FontWeight.bold,
        color: textPrimaryColor,
      ),
      displaySmall: GoogleFonts.poppins(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        color: textPrimaryColor,
      ),
      headlineMedium: GoogleFonts.poppins(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: textPrimaryColor,
      ),
      headlineSmall: GoogleFonts.poppins(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: textPrimaryColor,
      ),
      titleLarge: GoogleFonts.poppins(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: textPrimaryColor,
      ),
      bodyLarge: GoogleFonts.poppins(
        fontSize: 16,
        fontWeight: FontWeight.normal,
        color: textPrimaryColor,
      ),
      bodyMedium: GoogleFonts.poppins(
        fontSize: 14,
        fontWeight: FontWeight.normal,
        color: textPrimaryColor,
      ),
      bodySmall: GoogleFonts.poppins(
        fontSize: 12,
        fontWeight: FontWeight.normal,
        color: textSecondaryColor,
      ),
    ),

    // Input Decoration Theme
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surfaceColor,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: primaryColor, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide:
            BorderSide(color: textSecondaryColor.withValues(alpha: 0.3)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: primaryColor, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: errorColor),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      hintStyle: GoogleFonts.poppins(
        color: textSecondaryColor,
        fontSize: 14,
      ),
    ),

    // Elevated Button Theme
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryColor,
        foregroundColor: textPrimaryColor,
        elevation: 4,
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        textStyle: GoogleFonts.poppins(
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),

    // Icon Theme
    iconTheme: const IconThemeData(
      color: textPrimaryColor,
      size: 24,
    ),

    // Bottom Navigation Bar Theme
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: surfaceColor,
      selectedItemColor: primaryColor,
      unselectedItemColor: textSecondaryColor,
      selectedLabelStyle: GoogleFonts.poppins(
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
      unselectedLabelStyle: GoogleFonts.poppins(
        fontSize: 12,
        fontWeight: FontWeight.normal,
      ),
      type: BottomNavigationBarType.fixed,
      elevation: 8,
    ),
  );
}
