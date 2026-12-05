// Plik: lib/notifiers/player_points_notifier.dart - POPRAWIONY
// (Bez większych zmian, kod był już dobry)

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PlayerPointsNotifier extends ChangeNotifier {
  int _points = 0;
  static const String _pointsKey = 'globalPlayerPoints_v1'; // Klucz może pozostać lub być wersjonowany

  int get points => _points;

  PlayerPointsNotifier() {
    _loadPoints();
  }

  Future<void> _loadPoints() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      _points = prefs.getInt(_pointsKey) ?? 0;
    } catch (e) {
      if (kDebugMode) print("PlayerPointsNotifier: Błąd wczytywania punktów: $e");
      _points = 0; // W razie błędu, zacznij od zera
    }
    notifyListeners();
  }

  Future<void> _savePoints() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_pointsKey, _points);
    } catch (e) {
      if (kDebugMode) print("PlayerPointsNotifier: Błąd zapisywania punktów: $e");
    }
  }

  void addPoints(int amount) {
    if (amount <= 0) return; // Nie dodawaj zerowych lub ujemnych punktów
    _points += amount;
    _savePoints();
    notifyListeners();
  }

  // Używaj ostrożnie - bezpośrednie ustawianie punktów może być potrzebne np. dla narzędzi deweloperskich
  void setPoints(int amount) {
    _points = amount >= 0 ? amount : 0; // Zapobiegaj ujemnym punktom
    _savePoints();
    notifyListeners();
  }

  // Opcjonalnie: metoda do odejmowania punktów, jeśli będzie sklep
  bool spendPoints(int amount) {
    if (amount <= 0) return false;
    if (_points >= amount) {
      _points -= amount;
      _savePoints();
      notifyListeners();
      return true;
    }
    return false; // Niewystarczająca liczba punktów
  }
}
