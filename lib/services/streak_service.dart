import 'package:supabase_flutter/supabase_flutter.dart';

class StreakService {
  final SupabaseClient _client;

  StreakService(this._client);

  int _currentStreak = 0;
  int _bestStreak = 0;
  bool _hasLoggedToday = false;

  int get currentStreakValue => _currentStreak;
  int get bestStreakValue => _bestStreak;
  bool get hasLoggedToday => _hasLoggedToday;

  void clearData() {
    _currentStreak = 0;
    _bestStreak = 0;
    _hasLoggedToday = false;
  }

  Future<void> loadStreaks(String userId) async {
    try {
      final data = await _client
          .from('daily_meals')
          .select('date')
          .eq('user_id', userId)
          .order('date', ascending: false);

      if (data.isEmpty) {
        _currentStreak = 0;
        _bestStreak = 0;
        _hasLoggedToday = false;
        return;
      }

      final dates = data.map((d) => d['date'] as String).toSet().toList()..sort((a, b) => b.compareTo(a));

      final todayKey = _dateKeyStr(DateTime.now());
      _hasLoggedToday = dates.isNotEmpty && dates.first == todayKey;

      int current = 0;
      final today = DateTime.now();
      for (int i = 0; i < dates.length; i++) {
        final expected = today.subtract(Duration(days: i));
        final expectedKey = _dateKeyStr(expected);

        if (dates[i] == expectedKey) {
          current++;
        } else {
          break;
        }
      }

      _currentStreak = current;
      _bestStreak = _calculateBestStreak(dates);
    } catch (_) {
      _currentStreak = 0;
      _bestStreak = 0;
      _hasLoggedToday = false;
    }
  }

  String _dateKeyStr(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  int _calculateBestStreak(List<String> dates) {
    if (dates.isEmpty) return 0;

    final sorted = [...dates]..sort();
    int best = 1;
    int current = 1;

    for (int i = 1; i < sorted.length; i++) {
      final prev = DateTime.parse(sorted[i - 1]);
      final curr = DateTime.parse(sorted[i]);
      final diff = curr.difference(prev).inDays;

      if (diff == 1) {
        current++;
        best = best > current ? best : current;
      } else {
        current = 1;
      }
    }

    return best;
  }

  void markDayLogged() {
    _hasLoggedToday = true;
    _currentStreak++;
    if (_currentStreak > _bestStreak) {
      _bestStreak = _currentStreak;
    }
  }
}
