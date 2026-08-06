import 'package:supabase_flutter/supabase_flutter.dart';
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
    return {
      'Colazione': [],
      'Pranzo': [],
      'Cena': [],
      'Snack': [],
    };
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
          .select('id, meal_type, food_entries ( id, name, calories, protein, carbs, fat, quantity, unit )')
          .eq('user_id', _userId!)
          .eq('date', todayKey)
          .order('food_entries(created_at)', ascending: true);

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
          if (_getDateKey(d) == meal['date']) {
            _weeklyCalories[i] += dayCalories;
          }
        }
      }
    } catch (_) {}
  }

  Future<void> _loadWeightHistory() async {
    if (_userId == null) return;

    try {
      final data = await _client
          .from('weight_entries')
          .select('weight, created_at')
          .eq('user_id', _userId!)
          .order('created_at', ascending: true);

      for (final d in data) {
        _weightHistory.add((d['weight'] as num).toDouble());
        _weightDates.add(d['created_at'] as String);
      }
    } catch (_) {}
  }

  Future<String?> _ensureMealRow(String date, String mealType) async {
    if (_userId == null) return null;

    try {
      final existing = await _client
          .from('daily_meals')
          .select('id')
          .eq('user_id', _userId!)
          .eq('date', date)
          .eq('meal_type', mealType)
          .maybeSingle();

      if (existing != null) return existing['id'] as String;

      final inserted = await _client
          .from('daily_meals')
          .insert({'user_id': _userId!, 'date': date, 'meal_type': mealType})
          .select('id')
          .single();
      return inserted['id'] as String;
    } catch (_) {
      return null;
    }
  }

  Map<String, List<FoodItem>> get mealFoods {
    final key = _getDateKey();
    _mealsByDate.putIfAbsent(key, () => _emptyMeals());
    return _mealsByDate[key]!;
  }

  double get totalCalories {
    return mealFoods.values
        .expand((list) => list)
        .fold(0.0, (sum, f) => sum + f.calories);
  }

  double get totalProtein {
    return mealFoods.values
        .expand((list) => list)
        .fold(0.0, (sum, f) => sum + f.protein);
  }

  double get totalCarbs {
    return mealFoods.values
        .expand((list) => list)
        .fold(0.0, (sum, f) => sum + f.carbs);
  }

  double get totalFat {
    return mealFoods.values
        .expand((list) => list)
        .fold(0.0, (sum, f) => sum + f.fat);
  }

  double mealCalories(String meal) {
    return (mealFoods[meal] ?? []).fold(0.0, (s, f) => s + f.calories);
  }

  String mealDescription(String meal) {
    return (mealFoods[meal] ?? []).map((f) => f.name).join(', ');
  }

  Future<void> addFoods(String mealType, List<FoodItem> foods) async {
    final meals = mealFoods;
    meals[mealType] = [...(meals[mealType] ?? []), ...foods];
    _recalcToday();

    final dateKey = _getDateKey();
    final mealId = await _ensureMealRow(dateKey, mealType);
    if (mealId == null) return;

    final entries = foods.map((f) => {
      'meal_id': mealId,
      'name': f.name,
      'calories': f.calories,
      'protein': f.protein,
      'carbs': f.carbs,
      'fat': f.fat,
      'quantity': f.quantity,
      'unit': f.unit,
    }).toList();

    await _client.from('food_entries').insert(entries);
  }

  Future<void> removeFood(String mealType, int index) async {
    final list = mealFoods[mealType];
    if (list == null || index < 0 || index >= list.length) return;

    list.removeAt(index);
    _recalcToday();

    if (_userId == null) return;

    final dateKey = _getDateKey();
    try {
      final meal = await _client
          .from('daily_meals')
          .select('id')
          .eq('user_id', _userId!)
          .eq('date', dateKey)
          .eq('meal_type', mealType)
          .maybeSingle();

      if (meal == null) return;

      final entries = await _client
          .from('food_entries')
          .select('id, name, calories, protein, carbs, fat, quantity, unit')
          .eq('meal_id', meal['id'])
          .order('created_at');

      if (index >= entries.length) return;
      await _client.from('food_entries').delete().eq('id', entries[index]['id']);
    } catch (_) {}
  }

  void _recalcToday() {
    _weeklyCalories[_getWeekdayIndex()] = totalCalories;
  }

  List<double> get weeklyCaloriesData => _weeklyCalories;

  double get weeklyAverage {
    final nonZero = _weeklyCalories.where((c) => c > 0).toList();
    if (nonZero.isEmpty) return 0;
    return nonZero.reduce((a, b) => a + b) / nonZero.length;
  }

  List<double> get weightHistoryData => _weightHistory;

  List<String> get weightDatesData => _weightDates;

  double? get currentWeight {
    return _weightHistory.isNotEmpty ? _weightHistory.last : null;
  }

  Future<void> addWeight(double kg) async {
    _weightHistory.add(kg);
    _weightDates.add(DateTime.now().toIso8601String());
    if (_userId == null) return;

    try {
      await _client.from('weight_entries').insert({
        'user_id': _userId!,
        'weight': kg,
      });
    } catch (_) {}
  }

  String get dailySummary {
    final consumed = totalCalories;
    final remaining = _calorieGoal - consumed;
    final progress = consumed / _calorieGoal;

    if (consumed == 0) {
      return 'Non hai ancora registrato nulla oggi. Inizia aggiungendo il tuo primo pasto!';
    }

    String summary = '';

    if (remaining > 0) {
      summary += 'Sei sotto di ${remaining.toInt()} kcal. ';
      if (progress < 0.5) {
        summary += 'Hai ancora spazio per un bel pasto!';
      } else {
        summary += 'Stai andando bene, quasi al target.';
      }
    } else {
      summary += 'Hai superato il tuo obiettivo di ${(-remaining).toInt()} kcal. ';
      summary += 'Domani prova a bilanciare di più.';
    }

    if (totalProtein < 50) {
      summary += '\nProteine basse: considera yogurt, uova o legumi.';
    }
    if (totalCarbs > 300) {
      summary += '\nCarboidrati alti: prova a sostituire con verdure.';
    }

    return summary;
  }
}
