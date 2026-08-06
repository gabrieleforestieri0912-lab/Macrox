import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/food_item.dart';
import '../services/daily_log_service.dart';
import '../services/streak_service.dart';
import '../services/supabase_client.dart';
import 'auth_provider.dart';

final dailyLogServiceProvider = Provider<DailyLogService>((ref) {
  return DailyLogService(SupabaseConfig.client);
});

final streakServiceProvider = Provider<StreakService>((ref) {
  return StreakService(SupabaseConfig.client);
});

final dailyLogProvider = StateNotifierProvider<DailyLogNotifier, DailyLogState>((ref) {
  final logService = ref.read(dailyLogServiceProvider);
  final streakService = ref.read(streakServiceProvider);
  return DailyLogNotifier(logService, streakService, ref);
});

class DailyLogState {
  final bool isLoading;
  final double totalCalories;
  final double totalProtein;
  final double totalCarbs;
  final double totalFat;
  final double calorieGoal;
  final List<double> weeklyCalories;
  final double weeklyAverage;
  final List<double> weightHistory;
  final List<String> weightDates;
  final double? currentWeight;
  final String dailySummary;
  final Map<String, List<FoodItem>> mealFoods;
  final int currentStreak;
  final int bestStreak;
  final String? error;

  const DailyLogState({
    this.isLoading = true,
    this.totalCalories = 0,
    this.totalProtein = 0,
    this.totalCarbs = 0,
    this.totalFat = 0,
    this.calorieGoal = 2000,
    this.weeklyCalories = const [0, 0, 0, 0, 0, 0, 0],
    this.weeklyAverage = 0,
    this.weightHistory = const [],
    this.weightDates = const [],
    this.currentWeight,
    this.dailySummary = '',
    this.mealFoods = const {},
    this.currentStreak = 0,
    this.bestStreak = 0,
    this.error,
  });

  DailyLogState copyWith({
    bool? isLoading,
    double? totalCalories,
    double? totalProtein,
    double? totalCarbs,
    double? totalFat,
    double? calorieGoal,
    List<double>? weeklyCalories,
    double? weeklyAverage,
    List<double>? weightHistory,
    List<String>? weightDates,
    double? currentWeight,
    String? dailySummary,
    Map<String, List<FoodItem>>? mealFoods,
    int? currentStreak,
    int? bestStreak,
    String? error,
  }) {
    return DailyLogState(
      isLoading: isLoading ?? this.isLoading,
      totalCalories: totalCalories ?? this.totalCalories,
      totalProtein: totalProtein ?? this.totalProtein,
      totalCarbs: totalCarbs ?? this.totalCarbs,
      totalFat: totalFat ?? this.totalFat,
      calorieGoal: calorieGoal ?? this.calorieGoal,
      weeklyCalories: weeklyCalories ?? this.weeklyCalories,
      weeklyAverage: weeklyAverage ?? this.weeklyAverage,
      weightHistory: weightHistory ?? this.weightHistory,
      weightDates: weightDates ?? this.weightDates,
      currentWeight: currentWeight ?? this.currentWeight,
      dailySummary: dailySummary ?? this.dailySummary,
      mealFoods: mealFoods ?? this.mealFoods,
      currentStreak: currentStreak ?? this.currentStreak,
      bestStreak: bestStreak ?? this.bestStreak,
      error: error,
    );
  }
}

class DailyLogNotifier extends StateNotifier<DailyLogState> {
  final DailyLogService _log;
  final StreakService _streak;
  final Ref _ref;

  DailyLogNotifier(this._log, this._streak, this._ref)
      : super(const DailyLogState());

  void loadData() {
    final userId = _ref.read(authStateProvider).user?.id;
    if (userId == null) return;

    _log.loadUserData(userId).then((_) {
      return _streak.loadStreaks(userId);
    }).then((_) {
      _refreshState();
    }).catchError((_) {
      // Fallback: show whatever data we have instead of a stuck spinner.
      _refreshState();
    });
  }

  void _refreshState() {
    state = DailyLogState(
      isLoading: false,
      totalCalories: _log.totalCalories,
      totalProtein: _log.totalProtein,
      totalCarbs: _log.totalCarbs,
      totalFat: _log.totalFat,
      calorieGoal: _log.calorieGoal,
      weeklyCalories: _log.weeklyCaloriesData,
      weeklyAverage: _log.weeklyAverage,
      weightHistory: _log.weightHistoryData,
      weightDates: _log.weightDatesData,
      currentWeight: _log.currentWeight,
      dailySummary: _log.dailySummary,
      mealFoods: Map.from(_log.mealFoods),
      currentStreak: _streak.currentStreakValue,
      bestStreak: _streak.bestStreakValue,
    );
  }

  Future<void> addFoods(String mealType, List<FoodItem> foods) async {
    await _log.addFoods(mealType, foods);
    _streak.markDayLogged();
    _refreshState();
  }

  Future<void> removeFood(String mealType, int index) async {
    await _log.removeFood(mealType, index);
    _refreshState();
  }

  Future<void> addWeight(double kg) async {
    await _log.addWeight(kg);
    _refreshState();
  }

  void updateGoal(double goal) {
    _log.calorieGoal = goal;
    _refreshState();
  }

  double mealCalories(String meal) => _log.mealCalories(meal);
  String mealDescription(String meal) => _log.mealDescription(meal);
}
