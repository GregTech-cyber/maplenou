import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Système typographique de Maplenou.
///
/// Deux familles :
///  - Plus Jakarta Sans → tout le texte UI (titres, corps, labels)
///  - DM Mono           → UNIQUEMENT les prix et quantités numériques
abstract final class AppTypography {

  // ── Famille principale : Plus Jakarta Sans ───────────────────────
  static TextStyle get _base => GoogleFonts.plusJakartaSans();

  // Display
  static TextStyle get displayLarge => _base.copyWith(
    fontSize: 32, fontWeight: FontWeight.w700, letterSpacing: -0.5, height: 1.15,
  );
  static TextStyle get displayMedium => _base.copyWith(
    fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -0.3, height: 1.2,
  );
  static TextStyle get displaySmall => _base.copyWith(
    fontSize: 22, fontWeight: FontWeight.w600, letterSpacing: -0.2, height: 1.25,
  );

  // Headings
  static TextStyle get headingLarge => _base.copyWith(
    fontSize: 20, fontWeight: FontWeight.w600, letterSpacing: -0.1, height: 1.3,
  );
  static TextStyle get headingMedium => _base.copyWith(
    fontSize: 18, fontWeight: FontWeight.w600, height: 1.35,
  );
  static TextStyle get headingSmall => _base.copyWith(
    fontSize: 16, fontWeight: FontWeight.w600, height: 1.4,
  );

  // Body
  static TextStyle get bodyLarge => _base.copyWith(
    fontSize: 16, fontWeight: FontWeight.w400, height: 1.6,
  );
  static TextStyle get bodyMedium => _base.copyWith(
    fontSize: 14, fontWeight: FontWeight.w400, height: 1.55,
  );
  static TextStyle get bodySmall => _base.copyWith(
    fontSize: 12, fontWeight: FontWeight.w400, height: 1.5,
  );

  // Labels
  static TextStyle get labelLarge => _base.copyWith(
    fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: 0.01, height: 1.4,
  );
  static TextStyle get labelMedium => _base.copyWith(
    fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.02, height: 1.35,
  );
  static TextStyle get labelSmall => _base.copyWith(
    fontSize: 10, fontWeight: FontWeight.w600, letterSpacing: 0.04, height: 1.3,
  );

  // Button
  static TextStyle get button => _base.copyWith(
    fontSize: 15, fontWeight: FontWeight.w600, letterSpacing: 0.01, height: 1,
  );

  // Caption
  static TextStyle get caption => _base.copyWith(
    fontSize: 11, fontWeight: FontWeight.w400, letterSpacing: 0.02, height: 1.4,
  );

  // ── Famille numérique : DM Mono ──────────────────────────────────
  // Réservé aux prix, quantités, références commande.
  static TextStyle get priceLarge => GoogleFonts.dmMono(
    fontSize: 24, fontWeight: FontWeight.w600, letterSpacing: -0.2, height: 1,
  );
  static TextStyle get priceMedium => GoogleFonts.dmMono(
    fontSize: 18, fontWeight: FontWeight.w500, letterSpacing: -0.1, height: 1,
  );
  static TextStyle get priceSmall => GoogleFonts.dmMono(
    fontSize: 14, fontWeight: FontWeight.w500, height: 1,
  );
  static TextStyle get reference => GoogleFonts.dmMono(
    fontSize: 12, fontWeight: FontWeight.w400, letterSpacing: 0.04, height: 1,
  );

  // ── TextTheme Flutter complet ────────────────────────────────────
  static TextTheme get textTheme => TextTheme(
    displayLarge:  displayLarge,
    displayMedium: displayMedium,
    displaySmall:  displaySmall,
    headlineLarge: headingLarge,
    headlineMedium:headingMedium,
    headlineSmall: headingSmall,
    titleLarge:    headingSmall,
    titleMedium:   labelLarge,
    titleSmall:    labelMedium,
    bodyLarge:     bodyLarge,
    bodyMedium:    bodyMedium,
    bodySmall:     bodySmall,
    labelLarge:    button,
    labelMedium:   labelMedium,
    labelSmall:    labelSmall,
  );
}