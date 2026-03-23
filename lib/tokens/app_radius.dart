// ─────────────────────────────────────────────────────────────────────────────
// AppRadius  ·  Design Token — Border Radius
// Figma Variables: Radius / *
// ─────────────────────────────────────────────────────────────────────────────
import 'package:flutter/material.dart';

abstract final class AppRadius {
  static const Radius sm   = Radius.circular(8);
  static const Radius md   = Radius.circular(12);
  static const Radius lg   = Radius.circular(16);
  static const Radius xl   = Radius.circular(20);
  static const Radius xxl  = Radius.circular(28);
  static const Radius full = Radius.circular(9999);

  // BorderRadius shortcuts
  static const BorderRadius bSm   = BorderRadius.all(sm);
  static const BorderRadius bMd   = BorderRadius.all(md);
  static const BorderRadius bLg   = BorderRadius.all(lg);
  static const BorderRadius bXl   = BorderRadius.all(xl);
  static const BorderRadius bXxl  = BorderRadius.all(xxl);
  static const BorderRadius bFull = BorderRadius.all(full);
}
