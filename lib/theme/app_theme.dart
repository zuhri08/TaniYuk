import 'package:flutter/material.dart';

/// Palet TaniYuk: hijau hutan yang dalam, krem hangat, dan satu aksen
/// hijau muda (lime) yang dipakai hemat untuk hal yang "hidup".
class AppColors {
  AppColors._();

  static const Color forest = Color(0xFF0F261E);
  static const Color forestMid = Color(0xFF132E25);
  static const Color moss = Color(0xFF2C5E4A);
  static const Color mint = Color(0xFF89D7B7);
  static const Color lime = Color(0xFFB6F36B);
  static const Color cream = Color(0xFFFFF4E1);
  static const Color sun = Color(0xFFF5B83D);
  static const Color ink = Color(0xFF1F2937);
}

class AppShadows {
  AppShadows._();

  /// Bayangan kartu: lembut, bernuansa hijau (bukan abu-abu generik).
  static List<BoxShadow> get card => [
        BoxShadow(
          color: AppColors.forest.withValues(alpha: 0.09),
          blurRadius: 22,
          offset: const Offset(0, 10),
        ),
        BoxShadow(
          color: AppColors.forest.withValues(alpha: 0.05),
          blurRadius: 4,
          offset: const Offset(0, 1),
        ),
      ];
}

/// Transisi antar halaman: memudar sambil bergeser sedikit dari kanan.
class SoftPageTransitions extends PageTransitionsBuilder {
  const SoftPageTransitions();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.06, 0),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}

class AppTheme {
  AppTheme._();

  static ThemeData light() {
    final shape14 = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );

    return ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.forestMid,
        primary: AppColors.forestMid,
        secondary: AppColors.moss,
      ),
      scaffoldBackgroundColor: AppColors.cream,
      useMaterial3: true,
      fontFamily: 'Roboto',
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          for (final p in TargetPlatform.values) p: const SoftPageTransitions(),
        },
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.moss,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.moss,
        selectedItemColor: Colors.white,
        unselectedItemColor: AppColors.mint,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 1.5,
        shadowColor: AppColors.forest.withValues(alpha: 0.25),
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(20)),
          side: BorderSide(
            color: AppColors.moss.withValues(alpha: 0.10),
            width: 1,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.moss, width: 0.3),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: AppColors.moss.withValues(alpha: 0.25),
            width: 1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.moss, width: 1.8),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(shape: shape14),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(shape: shape14),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(shape: shape14),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.forestMid,
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 14),
        shape: shape14,
        dismissDirection: DismissDirection.horizontal,
      ),
    );
  }
}
