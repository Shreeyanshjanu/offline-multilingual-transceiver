import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Typography system balancing Space Grotesk, Plus Jakarta Sans, and JetBrains Mono.
abstract final class AppTypography {
  // Display & Headers (Space Grotesk)
  static const TextStyle displayLg = TextStyle(
    fontFamily: 'SpaceGrotesk',
    fontSize: 32,
    height: 1.2,
    letterSpacing: -0.02,
    fontWeight: FontWeight.w700,
    color: AppColors.onSurface,
  );

  static const TextStyle headlineLg = TextStyle(
    fontFamily: 'SpaceGrotesk',
    fontSize: 24,
    height: 1.3,
    letterSpacing: -0.01,
    fontWeight: FontWeight.w700,
    color: AppColors.onSurface,
  );

  static const TextStyle headlineMd = TextStyle(
    fontFamily: 'SpaceGrotesk',
    fontSize: 18,
    height: 1.35,
    fontWeight: FontWeight.w600,
    color: AppColors.onSurface,
  );

  static const TextStyle headlineSm = TextStyle(
    fontFamily: 'SpaceGrotesk',
    fontSize: 15,
    height: 1.4,
    fontWeight: FontWeight.w600,
    color: AppColors.onSurface,
  );

  static const TextStyle labelCaps = TextStyle(
    fontFamily: 'SpaceGrotesk',
    fontSize: 11,
    height: 1.2,
    letterSpacing: 0.08,
    fontWeight: FontWeight.w700,
    color: AppColors.onSurface,
  );

  // Body Prose (Plus Jakarta Sans)
  static const TextStyle bodyLg = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 16,
    height: 1.5,
    fontWeight: FontWeight.w500,
    color: AppColors.onSurface,
  );

  static const TextStyle bodyMd = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 14,
    height: 1.45,
    fontWeight: FontWeight.w400,
    color: AppColors.onSurface,
  );

  static const TextStyle bodySm = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 12,
    height: 1.4,
    fontWeight: FontWeight.w400,
    color: AppColors.onSurfaceVariant,
  );

  // Monospace Telemetry (JetBrains Mono)
  static const TextStyle telemetryLg = TextStyle(
    fontFamily: 'JetBrainsMono',
    fontSize: 15,
    height: 1.3,
    letterSpacing: 0.03,
    fontWeight: FontWeight.w600,
    color: AppColors.secondary,
  );

  static const TextStyle telemetryMd = TextStyle(
    fontFamily: 'JetBrainsMono',
    fontSize: 13,
    height: 1.3,
    letterSpacing: 0.02,
    fontWeight: FontWeight.w500,
    color: AppColors.onSurface,
  );

  static const TextStyle telemetrySm = TextStyle(
    fontFamily: 'JetBrainsMono',
    fontSize: 11,
    height: 1.2,
    letterSpacing: 0.05,
    fontWeight: FontWeight.w500,
    color: AppColors.onSurfaceVariant,
  );
}
