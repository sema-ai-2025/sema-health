import 'package:flutter/material.dart';

/// Sema design tokens — Apple/Airbnb/Uber DNA.
/// Neutral-first palette, considered greens for the brand,
/// coffee for accent. Tight, restrained, premium.
class SemaColors {
  SemaColors._();

  // Surfaces — true neutrals, almost imperceptibly warm
  static const bg = Color(0xFFFFFFFF);
  static const panel = Color(0xFFF7F6F2);
  static const card = Color(0xFFF1EEE6);
  static const cardSoft = Color(0xFFFAF8F4);

  // Bubbles
  static const sentBubble = Color(0xFFDCE2D2);

  // Brand greens
  static const forest = Color(0xFF2A4A3D);
  static const forestDeep = Color(0xFF1A2F26);
  static const forestSoft = Color(0xFF3F6053);
  static const olive = Color(0xFF7A8F6E);
  static const oliveSoft = Color(0xFFC8D2BC);

  // Coffee accent
  static const coffee = Color(0xFF5C3A2E);
  static const coffeeSoft = Color(0xFFE8DDD3);

  // Status
  static const online = Color(0xFF4FA86E);
  static const danger = Color(0xFFC8553D);
  static const star = Color(0xFFE0B43A);

  // Text — true black for that Apple/Airbnb premium feel
  static const ink = Color(0xFF111111);
  static const inkMid = Color(0xFF555555);
  static const inkMuted = Color(0xFF8A8A8A);
  static const inkSoft = Color(0xFFB8B8B8);

  // Lines
  static const hairline = Color(0xFFE8E5DD);
  static const hairlineSoft = Color(0xFFF0EDE6);
}

class SemaSpacing {
  SemaSpacing._();
  static const double xs = 4;
  static const double s = 8;
  static const double m = 12;
  static const double l = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double huge = 40;
}

class SemaRadii {
  SemaRadii._();
  static const double s = 12;
  static const double m = 16;
  static const double l = 22;
  static const double xl = 28;
  static const double pill = 999;
}
