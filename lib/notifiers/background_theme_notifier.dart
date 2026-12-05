import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String backgroundThemeKey = 'selectedBackgroundTheme_v1';

class BackgroundThemeOption {
  final String id;
  final String name;
  final Color startColor;
  final Color endColor;

  const BackgroundThemeOption({
    required this.id,
    required this.name,
    required this.startColor,
    required this.endColor,
  });
}

class BackgroundThemeNotifier extends ChangeNotifier {
  // Tutaj zmieniasz testowe kolory tla.
  // Format: Color(0xFF + kod HEX bez #), np. #F1F5F9 -> Color(0xFFF1F5F9).
  static const List<BackgroundThemeOption> options = [
    BackgroundThemeOption(
      id: 'classic',
      name: 'Klasyczne',
      startColor: Color(0xFFF1F5F9),
      endColor: Color(0xFFCBD5E1),
    ),
    BackgroundThemeOption(
      id: 'night',
      name: 'Nocne',
      startColor: Color(0xFF111827),
      endColor: Color(0xFF374151),
    ),
    BackgroundThemeOption(
      id: 'mint',
      name: 'Mieta',
      startColor: Color(0xFFE0F2F1),
      endColor: Color(0xFF80CBC4),
    ),
    BackgroundThemeOption(
      id: 'gold',
      name: 'Zlote',
      startColor: Color(0xFFFFF7D6),
      endColor: Color(0xFFF7B801),
    ),
  ];

  String _selectedId = options.first.id;

  BackgroundThemeNotifier() {
    _loadSelectedBackground();
  }

  BackgroundThemeOption get selectedOption {
    return options.firstWhere(
      (option) => option.id == _selectedId,
      orElse: () => options.first,
    );
  }

  LinearGradient get backgroundGradient {
    final option = selectedOption;
    return LinearGradient(
      colors: [option.startColor, option.endColor],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    );
  }

  Color get scaffoldColor => selectedOption.startColor;

  bool isSelected(String id) => id == _selectedId;

  Future<void> selectBackground(String id) async {
    if (_selectedId == id) return;
    _selectedId = id;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(backgroundThemeKey, id);
  }

  Future<void> _loadSelectedBackground() async {
    final prefs = await SharedPreferences.getInstance();
    final savedId = prefs.getString(backgroundThemeKey);
    if (savedId == null) return;

    final exists = options.any((option) => option.id == savedId);
    if (!exists) return;

    _selectedId = savedId;
    notifyListeners();
  }
}
