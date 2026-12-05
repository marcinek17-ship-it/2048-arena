import 'package:shared_preferences/shared_preferences.dart';

class DailySpinStatus {
  final bool freeSpinUsed;
  final bool adSpinUsed;

  const DailySpinStatus({
    required this.freeSpinUsed,
    required this.adSpinUsed,
  });

  bool get allUsed => freeSpinUsed && adSpinUsed;
}

class DailySpinTracker {
  static const String _dateKey = 'daily_reward_spin_date_v1';
  static const String _freeUsedKey = 'daily_reward_spin_free_used_v1';
  static const String _adUsedKey = 'daily_reward_spin_ad_used_v1';

  Future<DailySpinStatus> load({DateTime? now}) async {
    final prefs = await SharedPreferences.getInstance();
    final today = _dateToken(now ?? DateTime.now());
    if (prefs.getString(_dateKey) != today) {
      await prefs.setString(_dateKey, today);
      await prefs.setBool(_freeUsedKey, false);
      await prefs.setBool(_adUsedKey, false);
      return const DailySpinStatus(freeSpinUsed: false, adSpinUsed: false);
    }

    return DailySpinStatus(
      freeSpinUsed: prefs.getBool(_freeUsedKey) ?? false,
      adSpinUsed: prefs.getBool(_adUsedKey) ?? false,
    );
  }

  Future<DailySpinStatus> useFreeSpin({DateTime? now}) async {
    final current = await load(now: now);
    if (current.freeSpinUsed) return current;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_freeUsedKey, true);
    return DailySpinStatus(
      freeSpinUsed: true,
      adSpinUsed: current.adSpinUsed,
    );
  }

  Future<DailySpinStatus> useAdSpin({DateTime? now}) async {
    final current = await load(now: now);
    if (current.adSpinUsed) return current;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_adUsedKey, true);
    return DailySpinStatus(
      freeSpinUsed: current.freeSpinUsed,
      adSpinUsed: true,
    );
  }

  static String _dateToken(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
}
