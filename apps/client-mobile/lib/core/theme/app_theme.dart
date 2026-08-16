import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_colors.dart';
import 'app_typography.dart';

/// Rayons de bordure — constantes uniformes dans tout le projet.
abstract final class AppRadius {
  static const double xs  = 8;
  static const double sm  = 12;
  static const double md  = 16;   // boutons
  static const double lg  = 20;   // cartes produit
  static const double xl  = 24;   // avatars, bottom sheets
  static const double full = 999; // pills

  static BorderRadius get xsAll  => BorderRadius.circular(xs);
  static BorderRadius get smAll  => BorderRadius.circular(sm);
  static BorderRadius get mdAll  => BorderRadius.circular(md);
  static BorderRadius get lgAll  => BorderRadius.circular(lg);
  static BorderRadius get xlAll  => BorderRadius.circular(xl);
  static BorderRadius get pill   => BorderRadius.circular(full);
}

/// Espacements — grille 8dp.
abstract final class AppSpacing {
  static const double xs  = 4;
  static const double sm  = 8;
  static const double md  = 16;
  static const double lg  = 24;
  static const double xl  = 32;
  static const double xxl = 48;
}

/// Durées d'animation standard.
abstract final class AppDuration {
  static const Duration fast   = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 250);
  static const Duration slow   = Duration(milliseconds: 400);
}

abstract final class AppTheme {

  /// Thème Sombre
  static ThemeData get dark {
    final colorScheme = ColorScheme(
      brightness:       Brightness.dark,
      primary:          AppColors.primary,
      onPrimary:        Colors.black,
      primaryContainer: AppColors.primary.withOpacity(0.12),
      onPrimaryContainer: AppColors.primaryLight,
      secondary:        AppColors.secondary,
      onSecondary:      Colors.white,
      secondaryContainer: AppColors.secondary.withOpacity(0.12),
      onSecondaryContainer: AppColors.secondaryLight,
      tertiary:         AppColors.accent,
      onTertiary:       Colors.white,
      error:            AppColors.error,
      onError:          Colors.white,
      surface:          AppColors.darkSurface,
      onSurface:        AppColors.darkTextPrimary,
      surfaceContainerLowest:  AppColors.darkBackground,
      surfaceContainerLow:     AppColors.darkSurface,
      surfaceContainer:        AppColors.darkSurfaceElevated,
      surfaceContainerHigh:    AppColors.darkSurfaceHigh,
      onSurfaceVariant: AppColors.darkTextSecondary,
      outline:          AppColors.darkBorder,
      outlineVariant:   AppColors.darkBorderStrong,
      scrim:            AppColors.scrim,
    );

    return _buildTheme(colorScheme, Brightness.dark);
  }

  /// Thème Lumineux
  static ThemeData get light {
    final colorScheme = ColorScheme(
      brightness:       Brightness.light,
      primary:          AppColors.primary,
      onPrimary:        Colors.black,
      primaryContainer: AppColors.primary.withOpacity(0.10),
      onPrimaryContainer: AppColors.primaryDark,
      secondary:        AppColors.secondary,
      onSecondary:      Colors.white,
      secondaryContainer: AppColors.secondary.withOpacity(0.10),
      onSecondaryContainer: AppColors.secondaryDark,
      tertiary:         AppColors.accent,
      onTertiary:       Colors.white,
      error:            AppColors.error,
      onError:          Colors.white,
      surface:          AppColors.lightSurface,
      onSurface:        AppColors.lightTextPrimary,
      surfaceContainerLowest:  AppColors.lightBackground,
      surfaceContainerLow:     AppColors.lightSurface,
      surfaceContainer:        AppColors.lightSurfaceElevated,
      surfaceContainerHigh:    AppColors.lightSurfaceHigh,
      onSurfaceVariant: AppColors.lightTextSecondary,
      outline:          AppColors.lightBorder,
      outlineVariant:   AppColors.lightBorderStrong,
      scrim:            AppColors.scrim,
    );

    return _buildTheme(colorScheme, Brightness.light);
  }

  /// Builders
  static ThemeData _buildTheme(ColorScheme cs, Brightness brightness) {
    final isDark = brightness == Brightness.dark;

    return ThemeData(
      useMaterial3:   true,
      colorScheme:    cs,
      brightness:     brightness,
      scaffoldBackgroundColor: cs.surfaceContainerLowest,
      textTheme: AppTypography.textTheme.apply(
        bodyColor:    cs.onSurface,
        displayColor: cs.onSurface,
      ),

      // ── AppBar ─────────────────────────────────────────────────
      appBarTheme: AppBarTheme(
        backgroundColor:    cs.surfaceContainerLowest,
        foregroundColor:    cs.onSurface,
        elevation:          0,
        scrolledUnderElevation: 0,
        centerTitle:        false,
        titleTextStyle:     AppTypography.headingSmall.copyWith(color: cs.onSurface),
        systemOverlayStyle: isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        iconTheme:          IconThemeData(color: cs.onSurface, size: 22),
      ),

      // ── FilledButton (bouton primaire) ──────────────────────────
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor:    cs.primary,
          foregroundColor:    cs.onPrimary,
          textStyle:          AppTypography.button,
          minimumSize:        const Size(double.infinity, 54),
          shape:              RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          elevation:          0,
          animationDuration:  AppDuration.fast,
        ),
      ),

      // ── OutlinedButton (bouton secondaire) ─────────────────────
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor:    cs.primary,
          side:               BorderSide(color: cs.primary, width: 1.5),
          textStyle:          AppTypography.button,
          minimumSize:        const Size(double.infinity, 54),
          shape:              RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          elevation:          0,
        ),
      ),

      // ── TextButton ─────────────────────────────────────────────
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor:    cs.primary,
          textStyle:          AppTypography.labelLarge,
          shape:              RoundedRectangleBorder(borderRadius: AppRadius.smAll),
        ),
      ),

      // ── InputDecoration (champs de saisie) ─────────────────────
      inputDecorationTheme: InputDecorationTheme(
        filled:             true,
        fillColor:          cs.surfaceContainer,
        border:             OutlineInputBorder(
          borderRadius:     AppRadius.smAll,
          borderSide:       BorderSide(color: cs.outline, width: 1.5),
        ),
        enabledBorder:      OutlineInputBorder(
          borderRadius:     AppRadius.smAll,
          borderSide:       BorderSide(color: cs.outline, width: 1.5),
        ),
        focusedBorder:      OutlineInputBorder(
          borderRadius:     AppRadius.smAll,
          borderSide:       BorderSide(color: cs.primary, width: 1.5),
        ),
        errorBorder:        OutlineInputBorder(
          borderRadius:     AppRadius.smAll,
          borderSide:       BorderSide(color: cs.error, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius:     AppRadius.smAll,
          borderSide:       BorderSide(color: cs.error, width: 1.5),
        ),
        contentPadding:     const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        hintStyle:          AppTypography.bodyMedium.copyWith(color: cs.onSurfaceVariant),
        labelStyle:         AppTypography.labelMedium.copyWith(color: cs.onSurfaceVariant),
        errorStyle:         AppTypography.caption.copyWith(color: cs.error),
      ),

      // ── Card ───────────────────────────────────────────────────
      cardTheme: CardTheme(
        color:        cs.surfaceContainer,
        elevation:    0,
        shape:        RoundedRectangleBorder(
          borderRadius: AppRadius.lgAll,
          side:         BorderSide(color: cs.outline, width: 1),
        ),
        margin:       EdgeInsets.zero,
      ),

      // ── BottomNavigationBar ────────────────────────────────────
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor:     cs.surfaceContainerLow,
        selectedItemColor:   cs.primary,
        unselectedItemColor: cs.onSurfaceVariant,
        type:                BottomNavigationBarType.fixed,
        elevation:           0,
        selectedLabelStyle:  AppTypography.labelSmall,
        unselectedLabelStyle:AppTypography.labelSmall,
        showUnselectedLabels: true,
      ),

      // ── BottomSheet ────────────────────────────────────────────
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor:    cs.surfaceContainer,
        shape:              const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
        ),
        dragHandleColor:    cs.onSurfaceVariant.withOpacity(0.4),
        dragHandleSize:     const Size(36, 4),
        showDragHandle:     true,
      ),

      // ── Divider ────────────────────────────────────────────────
      dividerTheme: DividerThemeData(
        color:     cs.outline,
        thickness: 1,
        space:     0,
      ),

      // ── Chip ───────────────────────────────────────────────────
      chipTheme: ChipThemeData(
        backgroundColor:    cs.primaryContainer,
        labelStyle:         AppTypography.labelSmall.copyWith(color: cs.primary),
        side:               BorderSide.none,
        shape:              RoundedRectangleBorder(borderRadius: AppRadius.pill),
        padding:            const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      ),

      // ── SnackBar ───────────────────────────────────────────────
      snackBarTheme: SnackBarThemeData(
        backgroundColor:    cs.surfaceContainerHigh,
        contentTextStyle:   AppTypography.bodySmall.copyWith(color: cs.onSurface),
        actionTextColor:    cs.primary,
        behavior:           SnackBarBehavior.floating,
        shape:              RoundedRectangleBorder(borderRadius: AppRadius.smAll),
        elevation:          0,
      ),

      // ── PageTransitions ────────────────────────────────────────
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS:     CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}