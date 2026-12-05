import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PowerUpInventoryNotifier extends ChangeNotifier {
  static const String _bombsKey = 'power_up_bombs_v1';
  static const String _undosKey = 'power_up_undos_v1';

  int _bombs = 0;
  int _undos = 0;

  int get bombs => _bombs;
  int get undos => _undos;

  PowerUpInventoryNotifier() {
    _loadInventory();
  }

  Future<void> _loadInventory() async {
    final prefs = await SharedPreferences.getInstance();
    _bombs = prefs.getInt(_bombsKey) ?? 0;
    _undos = prefs.getInt(_undosKey) ?? 0;
    notifyListeners();
  }

  Future<void> _saveInventory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_bombsKey, _bombs);
    await prefs.setInt(_undosKey, _undos);
  }

  Future<void> addBombs(int amount) async {
    if (amount <= 0) return;
    _bombs += amount;
    await _saveInventory();
    notifyListeners();
  }

  Future<void> addUndos(int amount) async {
    if (amount <= 0) return;
    _undos += amount;
    await _saveInventory();
    notifyListeners();
  }

  Future<bool> spendBomb() async {
    if (_bombs <= 0) return false;
    _bombs--;
    await _saveInventory();
    notifyListeners();
    return true;
  }

  Future<bool> spendUndo() async {
    if (_undos <= 0) return false;
    _undos--;
    await _saveInventory();
    notifyListeners();
    return true;
  }
}
