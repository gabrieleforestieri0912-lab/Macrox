import os

base = "/c/Users/Utente/Documenti/Progetti/App/macrox_app/lib"

def write_file(path, content):
    full = os.path.join(base, path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    with open(full, 'w', encoding='utf-8') as f:
        f.write(content)
    print(f"Written: {path}")

# 1. supabase_client.dart - fix deprecated anonKey
write_file("services/supabase_client.dart", '''import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  static const String url = 'https://wkvpxtyptegtnkqzydyd.supabase.co';
  static const String anonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6IndrdnB4dHlwdGVndG5rcXp5ZHlkIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODA5MDMzNjMsImV4cCI6MjA5NjQ3OTM2M30._Xmf42QJXIsC2e77VSyTaal6nn-29TCOy8rsu1SuGvg';

  static SupabaseClient get client => Supabase.instance.client;

  static Future<void> initialize() async {
    await Supabase.initialize(
      url: url,
      anonKey: anonKey,
    );
  }
}
''')

# 2. auth_service.dart - fix toIso8601String() on wrong type
write_file("services/auth_service.dart", '''import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user.dart';

class AuthService {
  final SupabaseClient _client;

  AuthService(this._client);

  Future<AppUser> register(String name, String email, String password) async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      data: {'name': name},
    );
    final user = response.user;
    if (user == null) {
      throw Exception('Errore durante la registrazione');
    }
    try {
      await _client.from('profiles').insert({
        'id': user.id,
        'name': name,
        'is_guest': false,
      });
    } catch (e) {}
    return AppUser(
      id: user.id,
      name: name,
      email: email.toLowerCase(),
      createdAt: user.createdAt.toIso8601String(),
      isGuest: false,
    );
  }

  Future<AppUser> login(String email, String password) async {
    final response = await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
    final user = response.user;
    if (user == null) {
      throw Exception('Email o password non corretti');
    }
    String userName = 'Utente';
    try {
      final profile = await _client
          .from('profiles')
          .select('name')
          .eq('id', user.id)
          .single();
      userName = profile['name'] ?? 'Utente';
    } catch (_) {}
    return AppUser(
      id: user.id,
      name: userName,
      email: user.email?.toLowerCase() ?? '',
      createdAt: user.createdAt.toIso8601String(),
      isGuest: false,
    );
  }

  Future<void> logout() async {
    await _client.auth.signOut();
  }

  Future<AppUser?> getCurrentUser() async {
    final response = await _client.auth.getUser();
    final user = response.user;
    if (user == null) return null;
    String userName = 'Utente';
    bool isGuest = false;
    try {
      final profile = await _client
          .from('profiles')
          .select('name, is_guest')
          .eq('id', user.id)
          .single();
      userName = profile['name'] ?? 'Utente';
      isGuest = profile['is_guest'] ?? false;
    } catch (_) {}
    return AppUser(
      id: user.id,
      name: userName,
      email: user.email?.toLowerCase() ?? '',
      createdAt: user.createdAt.toIso8601String(),
      isGuest: isGuest,
    );
  }

  Future<bool> isLoggedIn() async {
    final user = await getCurrentUser();
    return user != null;
  }

  Future<AppUser> loginAsGuest() async {
    final response = await _client.auth.signInAnonymously();
    final user = response.user;
    if (user == null) {
      throw Exception("Errore durante l'accesso come ospite");
    }
    try {
      await _client.from('profiles').insert({
        'id': user.id,
        'name': 'Ospite',
        'is_guest': true,
      });
    } catch (e) {}
    return AppUser(
      id: user.id,
      name: 'Ospite',
      email: 'guest@local',
      createdAt: user.createdAt.toIso8601String(),
      isGuest: true,
    );
  }
}
''')

# 3. daily_log_service.dart - fix foreignTable parameter and corrupted end
write_file("services/daily_log_service.dart", '''import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/food_item.dart';

const List<String> mealKeys = ['Colazione', 'Pranzo', 'Cena', 'Snack'];

class DailyLogService {
  final SupabaseClient _client;
  DailyLogService(this._client);

  String? _userId;
  final Map<String, Map<String, List<FoodItem>>> _mealsByDate = {};
  final List<double> _weightHistory = [];
  final List<String> _weightDates = [];
  List<double> _weeklyCalories = [0, 0, 0, 0, 0, 0, 0];
  double _calorieGoal = 2000;
  bool _loaded = false;

  double get calorieGoal => _calorieGoal;
  set calorieGoal(double val) {
    _calorieGoal = val;
    if (_userId != null) {
      _client.from('profiles').update({'calorie_goal': val}).eq('id', _userId!);
    }
  }
  bool get isLoaded => _loaded;

  String _getDateKey([DateTime? date]) {
    final d = date ?? DateTime.now();
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  int _getWeekdayIndex() {
    final today = DateTime.now().weekday;
    return today == DateTime.sunday ? 6 : today - 1;
  }

  Map<String, List<FoodItem>> _emptyMeals() {
    return {'Colazione': [], 'Pranzo': [], 'Cena': [], 'Snack': []};
  }

  Future<void> loadUserData(String userId) async {
    _userId = userId;
    _mealsByDate.clear();
    _weightHistory.clear();
    _weightDates.clear();
    try {
      final profile = await _client
          .from('profiles')
          .select('calorie_goal')
          .eq('id', userId)
          .single();
      _calorieGoal = (profile['calorie_goal'] ?? 2000).toDouble();
    } catch (_) {}
    await _loadTodayMeals();
    await _loadWeeklyCalories();
    await _loadWeightHistory();
    _loaded = true;
  }

  void clearData() {
    _userId = null;
    _mealsByDate.clear();
    _weightHistory.clear();
    _weightDates.clear();
    _weeklyCalories = [0, 0, 0, 0, 0, 0, 0];
    _calorieGoal = 2000;
    _loaded = false;
  }

  Future<void> _loadTodayMeals() async {
    final todayKey = _getDateKey();
    _mealsByDate[todayKey] = _emptyMeals();
    if (_userId == null) return;
    try {
      final meals = await _client
          .from('daily_meals')
          .select(''id, meal_type, food_entries ( id, name, calories, protein, carbs, fat, quantity, unit )'') 
          .eq('user_id', _userId!)
          .eq('date', todayKey);
      for (final meal in meals) {
        final mealType = meal['meal_type'] as String;
        final entries = (meal['food_entries'] as List?) ?? [];
        _mealsByDate[todayKey]![mealType] = entries.map((fe) {
          return FoodItem(
            name: fe['name'] ?? '',
            calories: (fe['calories'] ?? 0).toDouble(),
            protein: (fe['protein'] ?? 0).toDouble(),
            carbs: (fe['carbs'] ?? 0).toDouble(),
            fat: (fe['fat'] ?? 0).toDouble(),
            quantity: (fe['quantity'] ?? 100).toDouble(),
            unit: fe['unit'] ?? 'g',
          );
        }).toList();
      }
    } catch (_) {}
  }

  Future<void> _loadWeeklyCalories() async {
    _weeklyCalories = [0, 0, 0, 0, 0, 0, 0];
    if (_userId == null) return;
    final today = DateTime.now();
    final sevenDaysAgo = today.subtract(const Duration(days: 6));
    final startKey = _getDateKey(sevenDaysAgo);
    final endKey = _getDateKey(today);
    try {
      final meals = await _client
          .from('daily_meals')
          .select('date, meal_type, food_entries ( calories )')
          .eq('user_id', _userId!)
          .gte('date', startKey)
          .lte('date', endKey);
      for (final meal in meals) {
        final entries = (meal['food_entries'] as List?) ?? [];
        double dayCalories = 0;
        for (final fe in entries) {
          dayCalories += (fe['calories'] ?? 0).toDouble();
        }
        for (int i = 0; i < 7; i++) {
          final d = sevenDaysAgo.add(Duration(days: i));
    
