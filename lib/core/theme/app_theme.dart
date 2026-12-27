import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const Color bgTop = Color(0xFF07111A);
  static const Color bgMid = Color(0xFF0C1E26);
  static const Color bgBottom = Color(0xFF060D14);

  static const Color neonGreen = Color(0xFF00E676);
  static const Color crimson = Color(0xFFFF3D5A);
  static const Color gold = Color(0xFFFFD54F);
  static const Color cyan = Color(0xFF00E5FF);

  static const List<Color> playerPalette = [
    Color(0xFF00E676), // Electric Dartboard Green
    Color(0xFF00E5FF), // Neon Cyan
    Color(0xFFFF3D5A), // Crimson Red
    Color(0xFFFFD54F), // Championship Gold
    Color(0xFFB388FF), // Royal Violet
    Color(0xFFFF9100), // Vibrant Amber
  ];
}

class AppTheme {
  static ThemeData get darkGlassTheme {
    final base = ThemeData.dark();
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.bgBottom,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.neonGreen,
        secondary: AppColors.cyan,
        surface: Color(0x1AFFFFFF),
      ),
      textTheme: base.textTheme.apply(
        fontFamily: GoogleFonts.outfit().fontFamily,
        bodyColor: Colors.white,
        displayColor: Colors.white,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.bgMid,
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 13.5,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: AppColors.neonGreen.withValues(alpha: 0.45)),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

class GlassBackground extends StatelessWidget {
  final Widget child;
  final Color? accentGlow;

  const GlassBackground({super.key, required this.child, this.accentGlow});

  @override
  Widget build(BuildContext context) {
    final glow = accentGlow ?? AppColors.neonGreen;
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.bgTop, AppColors.bgMid, AppColors.bgBottom],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -90,
            left: -60,
            child: _GlowOrb(color: glow.withValues(alpha: 0.18), size: 280),
          ),
          Positioned(
            bottom: -100,
            right: -70,
            child: _GlowOrb(
              color: AppColors.cyan.withValues(alpha: 0.14),
              size: 300,
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  final Color color;
  final double size;

  const _GlowOrb({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: color, blurRadius: 110, spreadRadius: 45)],
      ),
    );
  }
}

class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? borderColor;
  final VoidCallback? onTap;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 22,
    this.borderColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final card = ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(
              color: borderColor ?? Colors.white.withValues(alpha: 0.14),
              width: 1.2,
            ),
          ),
          child: child,
        ),
      ),
    );

    if (onTap != null) {
      return GestureDetector(onTap: onTap, child: card);
    }
    return card;
  }
}
