import 'package:flutter/material.dart';

class P {
  static const bg = Color(0xFFF7F6F2),
      bgWarm = Color(0xFFF2EFE6),
      paper = Colors.white,
      ink = Color(0xFF2D342F),
      muted = Color(0xFF657168),
      line = Color(0xFFE1E5DE),
      green = Color(0xFF4E6A57),
      greenDeep = Color(0xFF395040),
      soft = Color(0xFFE9EFE6),
      greenBorder = Color(0xFFC4D3BE),
      fruit = Color(0xFF66844E),
      clay = Color(0xFF955748),
      claySoft = Color(0xFFF5EAE5),
      clayBorder = Color(0xFFE2C3B7),
      root = Color(0xFF76624C),
      rootSoft = Color(0xFFF1ECE5),
      rootBorder = Color(0xFFD9CDBD),
      gold = Color(0xFF80632F),
      goldSoft = Color(0xFFF5EEDC),
      goldGlow = Color(0xFFD5B66F),
      goldBorder = Color(0xFFE1CFA7),
      vineStem = Color(0xFF9FB29A);
  static const controlBorder = Color(0xFF7D897D);
  static const radius = 8.0;
  static const radiusSm = 6.0;
  static bool useBundledFonts = true;
  static TextStyle display(
    double size, {
    FontWeight weight = FontWeight.w600,
    Color color = ink,
  }) {
    final base = TextStyle(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: 1.12,
      letterSpacing: -.35,
    );
    return base.copyWith(
      fontFamily: useBundledFonts ? 'CormorantGaramond' : 'serif',
    );
  }

  static ThemeData theme() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: useBundledFonts ? 'Inter' : null,
      colorScheme: ColorScheme.fromSeed(
        seedColor: green,
        primary: green,
        surface: paper,
      ),
      scaffoldBackgroundColor: bg,
    );
    final text = base.textTheme;
    return base.copyWith(
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: _SoftPageTransition(),
          TargetPlatform.windows: _SoftPageTransition(),
          TargetPlatform.iOS: _SoftPageTransition(),
        },
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: bg,
        modalBackgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusSm),
        ),
        side: const BorderSide(color: line),
        backgroundColor: paper,
      ),
      textTheme: text
          .apply(bodyColor: ink, displayColor: ink)
          .copyWith(
            bodyMedium: text.bodyMedium?.copyWith(
              fontSize: 13.5,
              height: 1.5,
              color: ink,
            ),
            bodySmall: text.bodySmall?.copyWith(
              fontSize: 11.5,
              height: 1.42,
              color: muted,
            ),
            titleMedium: text.titleMedium?.copyWith(
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: ink,
            ),
          ),
      dividerTheme: const DividerThemeData(color: line, thickness: 1),
      appBarTheme: const AppBarTheme(
        backgroundColor: bg,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: paper,
        indicatorColor: soft,
        height: 64,
        labelTextStyle: WidgetStateProperty.all(
          TextStyle(
            fontFamily: useBundledFonts ? 'Inter' : null,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: green,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 46),
          textStyle: TextStyle(
            fontFamily: useBundledFonts ? 'Inter' : null,
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: green,
          minimumSize: const Size(0, 46),
          textStyle: TextStyle(
            fontFamily: useBundledFonts ? 'Inter' : null,
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
          ),
          side: const BorderSide(color: controlBorder),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: paper,
        contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
        labelStyle: const TextStyle(fontSize: 13, color: muted),
        hintStyle: const TextStyle(fontSize: 13, color: muted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: const BorderSide(color: controlBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: const BorderSide(color: controlBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: const BorderSide(color: green, width: 1.5),
        ),
      ),
    );
  }
}

class _SoftPageTransition extends PageTransitionsBuilder {
  const _SoftPageTransition();
  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(.045, 0),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}
