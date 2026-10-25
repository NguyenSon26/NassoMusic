import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppGradients {
  // Signature Cyan -> Blue -> Purple Gradient (matching app logo)
  static const LinearGradient primary = LinearGradient(
    colors: [
      AppColors.brightCyan,
      AppColors.primaryBlue,
      AppColors.accentPurple,
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient bluePurple = LinearGradient(
    colors: [
      AppColors.primaryBlue,
      AppColors.deepPurple,
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient violetPink = LinearGradient(
    colors: [
      AppColors.accentPurple,
      Color(0xFFEC4899),
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cyanBlue = LinearGradient(
    colors: [
      AppColors.brightCyan,
      AppColors.primaryBlue,
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Background ambient gradient
  static const LinearGradient ambientBackground = LinearGradient(
    colors: [
      Color(0xFF0D1224),
      Color(0xFF0B0E17),
      Color(0xFF100F26),
    ],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  // Player overlay gradient
  static const LinearGradient playerOverlay = LinearGradient(
    colors: [
      Colors.transparent,
      Color(0xCC0B0E17),
      Color(0xFF0B0E17),
    ],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  // Card glass gradient
  static const LinearGradient glassCard = LinearGradient(
    colors: [
      Color(0x2638BDF8),
      Color(0x0D818CF8),
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
