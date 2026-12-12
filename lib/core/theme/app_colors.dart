import 'package:flutter/material.dart';

/// Palet warna terpusat untuk Light Mode (Corporate Slate) dan Dark Mode.
abstract final class AppColors {
  // ─── LIGHT PALETTE (Corporate Slate) ───
  static const Color lightBackground = Color(0xFFF3F4F6);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceVariant = Color(0xFFF1F5F9);
  static const Color lightOutline = Color(0xFFE2E8F0);
  static const Color lightTextPrimary = Color(0xFF1E293B);
  static const Color lightTextSecondary = Color(0xFF64748B);
  static const Color lightPrimary = Color(0xFF202938);
  static const Color lightOnPrimary = Color(0xFFFFFFFF);
  static const Color lightPrimaryContainer = Color(0xFFE2E8F0);
  static const Color lightOnPrimaryContainer = Color(0xFF202938);
  static const Color lightPrimaryAccent = Color(0xFF2563EB);
  static const Color lightPrimaryAccentContainer = Color(0xFFEFF6FF);
  static const Color lightOnAccent = Color(0xFFFFFFFF);

  static const Color lightSuccess = Color(0xFF059669);
  static const Color lightSuccessContainer = Color(0xFFECFDF5);
  static const Color lightOnSuccess = Color(0xFFFFFFFF);

  static const Color lightWarning = Color(0xFFD97706);
  static const Color lightWarningContainer = Color(0xFFFEF3C7);
  static const Color lightOnWarning = Color(0xFFFFFFFF);

  static const Color lightInfo = Color(0xFF7C3AED);
  static const Color lightInfoContainer = Color(0xFFF5F3FF);
  static const Color lightOnInfo = Color(0xFFFFFFFF);

  static const Color lightDanger = Color(0xFFDC2626);
  static const Color lightDangerContainer = Color(0xFFFEF2F2);
  static const Color lightOnDanger = Color(0xFFFFFFFF);

  static const Color lightTableHeader = Color(0xFFE2E8F0);
  static const Color lightTableStripe = Color(0xFFF8FAFC);
  static const Color lightDocumentPaper = Color(0xFFFFFFFF);
  static const Color lightDocumentInk = Color(0xFF0F172A);
  static const Color lightScrim = Color(0xFF0F172A);

  // Brand & Architectural Depth Tokens (Landing & Login Visual Identity)
  static const Color lightBrandRed = Color(0xFFC4121A);
  static const Color lightBrandBlue = Color(0xFF09239C);
  static const Color lightGlassSurface = Color(0xCCFFFFFF);
  static const Color lightGlassBorder = Color(0xD9E2E8F0);
  static const Color lightShadow = Color(0x100F1626);

  // ─── DARK PALETTE (Official Spec) ───
  static const Color darkBackground = Color(0xFF0B1220);
  static const Color darkSurface = Color(0xFF161F32);
  static const Color darkSurfaceVariant = Color(0xFF1F2A42);
  static const Color darkOutline = Color(0xFF2A3754);
  static const Color darkTextPrimary = Color(0xFFEAF0FA);
  static const Color darkTextSecondary = Color(0xFF9AA7C0);
  static const Color darkPrimary = Color(0xFF38BDF8);
  static const Color darkOnPrimary = Color(0xFF0B1220);
  static const Color darkPrimaryContainer = Color(0xFF122B43);
  static const Color darkOnPrimaryContainer = Color(0xFFEAF0FA);

  static const Color darkSuccess = Color(0xFF34D399);
  static const Color darkSuccessContainer = Color(0xFF12332F);
  static const Color darkOnSuccess = Color(0xFF0B1220);

  static const Color darkWarning = Color(0xFFFBBF24);
  static const Color darkWarningContainer = Color(0xFF3A2F14);
  static const Color darkOnWarning = Color(0xFF0B1220);

  static const Color darkInfo = Color(0xFFA78BFA);
  static const Color darkInfoContainer = Color(0xFF2B2250);
  static const Color darkOnInfo = Color(0xFF0B1220);

  static const Color darkDanger = Color(0xFFFB7185);
  static const Color darkDangerContainer = Color(0xFF3B1A26);
  static const Color darkOnDanger = Color(0xFF0B1220);

  static const Color darkTableHeader = Color(0xFF1F2A42);
  static const Color darkTableStripe = Color(0xFF1A2438);
  static const Color darkDocumentPaper = Color(0xFFF8FAFC);
  static const Color darkDocumentInk = Color(0xFF0F172A);
  static const Color darkScrim = Color(0xFF000000);

  // Brand & Architectural Depth Tokens (Dark Mode)
  static const Color darkBrandRed = Color(0xFFF87171);
  static const Color darkBrandBlue = Color(0xFF6085FF);
  static const Color darkGlassSurface = Color(0xCC161F32);
  static const Color darkGlassBorder = Color(0xD92A3754);
  static const Color darkShadow = Color(0x40000000);
}
