import 'package:flutter/material.dart';

/// Source de vérité unique pour toutes les couleurs de Maplenou.
/// Aucune valeur hex ne doit apparaître ailleurs dans le code —
/// toujours référencer via AppColors.
abstract final class AppColors {

  // ── Couleurs de marque ───────────────────────────────────────────
  /// Or Akan — couleur primaire (prix, CTAs, éléments de valeur)
  static const Color primary       = Color(0xFFF59E0B);
  static const Color primaryDark   = Color(0xFFD97706);
  static const Color primaryLight  = Color(0xFFFBBF24);

  /// Teal Atlantique — couleur secondaire (confirmations, navigation)
  static const Color secondary      = Color(0xFF0D9488);
  static const Color secondaryDark  = Color(0xFF0F766E);
  static const Color secondaryLight = Color(0xFF14B8A6);

  /// Corail — accent (promos, alertes légères)
  static const Color accent      = Color(0xFFF97316);
  static const Color accentLight = Color(0xFFFB923C);

  // ── Sémantiques ─────────────────────────────────────────────────
  static const Color success = Color(0xFF22C55E);
  static const Color error   = Color(0xFFEF4444);
  static const Color warning = Color(0xFFF59E0B);
  static const Color info    = Color(0xFF3B82F6);

  // ── Mode sombre ─────────────────────────────────────────────────
  static const Color darkBackground     = Color(0xFF08090E);
  static const Color darkSurface        = Color(0xFF0F1119);
  static const Color darkSurfaceElevated= Color(0xFF171A26);
  static const Color darkSurfaceHigh    = Color(0xFF1E2130);
  static const Color darkBorder         = Color(0x14FFFFFF); // rgba(255,255,255, 0.08)
  static const Color darkBorderStrong   = Color(0x26FFFFFF); // rgba(255,255,255, 0.15)

  static const Color darkTextPrimary    = Color(0xFFF8FAFC);
  static const Color darkTextSecondary  = Color(0xFF94A3B8);
  static const Color darkTextTertiary   = Color(0xFF475569);

  // ── Mode lumineux ────────────────────────────────────────────────
  static const Color lightBackground      = Color(0xFFF8F7F4);
  static const Color lightSurface         = Color(0xFFFFFFFF);
  static const Color lightSurfaceElevated = Color(0xFFF1F0ED);
  static const Color lightSurfaceHigh     = Color(0xFFE8E6E1);
  static const Color lightBorder          = Color(0x14000000); // rgba(0,0,0, 0.08)
  static const Color lightBorderStrong    = Color(0x26000000); // rgba(0,0,0, 0.15)

  static const Color lightTextPrimary    = Color(0xFF0F172A);
  static const Color lightTextSecondary  = Color(0xFF64748B);
  static const Color lightTextTertiary   = Color(0xFF94A3B8);

  // ── Overlays ─────────────────────────────────────────────────────
  static const Color scrim       = Color(0x99000000); // 60% noir
  static const Color shimmerBase = Color(0x1AFFFFFF);

  // ── Utilitaire : état d'un statut ────────────────────────────────
  static Color statusColor(String status) {
    return switch (status.toUpperCase()) {
      'ACTIVE' || 'DELIVERED' || 'COMPLETED' => success,
      'PENDING'                              => warning,
      'PAID' || 'SHIPPED'                    => info,
      'CANCELLED' || 'FAILED'                => error,
      'DRAFT' || 'CLOSED'                    => const Color(0xFF64748B),
      _                                      => const Color(0xFF64748B),
    };
  }
}