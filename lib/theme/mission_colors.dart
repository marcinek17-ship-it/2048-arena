import 'package:flutter/material.dart';

class MissionColorStyle {
  final Color accent;
  final Color background;

  const MissionColorStyle({
    required this.accent,
    required this.background,
  });
}

class MissionColors {
  MissionColors._();

  // Zmieniaj kody 0xFFRRGGBB ponizej, aby testowac kolory misji.
  static const daily = MissionColorStyle(
    accent: Color(0xFFE91E63),
    background: Color(0xFFFCE4EC),
  );
  static const dailyEasy = MissionColorStyle(
    accent: Color(0xFF2E7D32),
    background: Color(0xFFE8F5E9),
  );
  static const dailyMedium = MissionColorStyle(
    accent: Color(0xFFEF6C00),
    background: Color(0xFFFFF3E0),
  );
  static const dailyHard = MissionColorStyle(
    accent: Color(0xFFC62828),
    background: Color(0xFFFFEBEE),
  );
  static const dailyFixed = MissionColorStyle(
    accent: Color(0xFF1565C0),
    background: Color(0xFFE3F2FD),
  );
  static const score = MissionColorStyle(
    accent: Color(0xFF7E57C2),
    background: Color(0xFFEDE7F6),
  );
  static const generalAction = MissionColorStyle(
    accent: Color(0xFF00A896),
    background: Color(0xFFE0F2F1),
  );
  static const easy3x3 = MissionColorStyle(
    accent: Color(0xFFF9A825),
    background: Color(0xFFFFF8E1),
  );
  static const medium3x3 = MissionColorStyle(
    accent: Color(0xFFEF6C00),
    background: Color(0xFFFFF3E0),
  );
  static const hard3x3 = MissionColorStyle(
    accent: Color(0xFFC62828),
    background: Color(0xFFFFEBEE),
  );
  static const tile4x4 = MissionColorStyle(
    accent: Color(0xFF43A047),
    background: Color(0xFFE8F5E9),
  );
  static const tile5x5 = MissionColorStyle(
    accent: Color(0xFF1E88E5),
    background: Color(0xFFE3F2FD),
  );
}
