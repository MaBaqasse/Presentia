import 'package:flutter/material.dart';

import 'package:presentia/core/theme/app_colors.dart';
import 'package:presentia/core/widgets/design.dart';

class AppTheme {
  AppTheme._();

  static const double radius = 18;

  /// Thème clair ou sombre selon le choix de l'utilisateur.
  static ThemeData get courant {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: C.violet,
      brightness: C.sombre ? Brightness.dark : Brightness.light,
      primary: AppColors.primary,
      onPrimary: C.sombre ? const Color(0xFF1D1636) : Colors.white,
      secondaryContainer: C.lav,
      onSecondaryContainer: C.violetNuit,
      error: AppColors.absent,
      errorContainer: C.lav,
      onErrorContainer: C.violetNuit,
      surface: C.carte,
      onSurface: C.texte,
    );

    RoundedRectangleBorder forme(double r) =>
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(r));

    OutlineInputBorder border(Color color, [double width = 1.5]) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    const texteBouton = TextStyle(fontSize: 16, fontWeight: FontWeight.w800);

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.background,
      // Les écrans glissent de côté en apparaissant.
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          for (final p in TargetPlatform.values) p: const _Glissement(),
        },
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF6D28D9),
          foregroundColor: Colors.white,
          minimumSize: const Size(64, 50),
          elevation: 4,
          shadowColor: C.violetFonce.withValues(alpha: 0.4),
          shape: forme(16),
          textStyle: texteBouton,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: C.violetFonce,
          backgroundColor: C.lav,
          side: BorderSide.none,
          minimumSize: const Size(64, 48),
          shape: forme(16),
          textStyle: texteBouton,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: C.violetFonce,
          shape: forme(14),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: const Color(0xFF6D28D9),
        foregroundColor: Colors.white,
        shape: forme(18),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: C.carte,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        hintStyle: const TextStyle(color: Color(0xFF9D92BC)),
        labelStyle: TextStyle(color: C.doux),
        prefixIconColor: C.violetFonce,
        suffixIconColor: C.violetFonce,
        border: border(C.trait),
        enabledBorder: border(C.trait),
        disabledBorder: border(C.trait),
        focusedBorder: border(C.violet, 2),
        errorBorder: border(AppColors.absent),
        focusedErrorBorder: border(AppColors.absent, 2),
      ),
      cardTheme: CardThemeData(
        color: C.carte,
        surfaceTintColor: Colors.transparent,
        elevation: 3,
        shadowColor: C.violetFonce.withValues(alpha: 0.18),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: C.trait),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: C.carte,
        surfaceTintColor: Colors.transparent,
        shape: forme(26),
        titleTextStyle: TextStyle(
            color: C.texte, fontSize: 20, fontWeight: FontWeight.w800),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: C.carte,
        surfaceTintColor: Colors.transparent,
        shape: forme(18),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: C.lav,
        side: BorderSide.none,
        shape: forme(22),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackColor: WidgetStateProperty.resolveWith((etats) =>
            etats.contains(WidgetState.selected)
                ? C.violet
                : C.trait),
        trackOutlineColor:
            const WidgetStatePropertyAll(Colors.transparent),
        thumbIcon: WidgetStateProperty.resolveWith((etats) =>
            etats.contains(WidgetState.selected)
                ? const Icon(Icons.check, color: C.violet)
                : Icon(Icons.close, color: C.doux)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: C.violet,
        linearTrackColor: C.lav,
      ),
      dividerTheme: DividerThemeData(color: C.trait),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF3B1478),
        contentTextStyle: const TextStyle(
            color: Colors.white, fontWeight: FontWeight.w600),
        shape: forme(16),
      ),
    );
  }
}

/// Entrée d'écran : glissement de 34 points et fondu.
class _Glissement extends PageTransitionsBuilder {
  const _Glissement();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final courbe = CurvedAnimation(
        parent: animation, curve: const Cubic(0.22, 0.9, 0.28, 1));
    return AnimatedBuilder(
      animation: courbe,
      child: child,
      builder: (context, enfant) => Opacity(
        opacity: courbe.value.clamp(0.0, 1.0).toDouble(),
        child: Transform.translate(
          offset: Offset(34 * (1 - courbe.value), 0),
          child: enfant,
        ),
      ),
    );
  }
}
