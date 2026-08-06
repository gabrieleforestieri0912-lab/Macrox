import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../theme/colors.dart';
import '../providers/daily_log_provider.dart';
import '../widgets/calorie_circle.dart';
import 'progress_screen.dart';
import 'stats_screen.dart';
import 'profile_screen.dart';
import 'ai_chat_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _currentTab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(dailyLogProvider.notifier).loadData();
    });
  }

  String _formattedDate() {
    final now = DateTime.now();
    const months = [
      'Gennaio', 'Febbraio', 'Marzo', 'Aprile', 'Maggio', 'Giugno',
      'Luglio', 'Agosto', 'Settembre', 'Ottobre', 'Novembre', 'Dicembre',
    ];
    const days = [
      'Lunedì', 'Martedì', 'Mercoledì', 'Giovedì', 'Venerdì', 'Sabato', 'Domenica',
    ];
    final dayIdx = now.weekday; // DateTime: Monday=1 ... Sunday=7
    return '${days[dayIdx - 1]}, ${now.day} ${months[now.month - 1]}';
  }

  void _openAiChat([String? preset]) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => AiChatScreen(presetMessage: preset)),
    );
  }

  Widget _buildHomeContent() {
    final logState = ref.watch(dailyLogProvider);
    final streak = logState.currentStreak;
    final best = logState.bestStreak;

    const suggestions = [
      {'name': '☕ Caffè', 'cal': '30 kcal'},
      {'name': '🥚 2 uova', 'cal': '160 kcal'},
      {'name': '🍞 Pane tostato', 'cal': '130 kcal'},
      {'name': '🍌 Banana', 'cal': '90 kcal'},
    ];

    const meals = [
      {'icon': '☀️', 'name': 'Colazione'},
      {'icon': '🍽', 'name': 'Pranzo'},
      {'icon': '🌙', 'name': 'Cena'},
      {'icon': '🍪', 'name': 'Snack'},
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
      children: [
        // Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Oggi',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.textPrimary, letterSpacing: -0.5),
                ),
                const SizedBox(height: 4),
                Text(
                  _formattedDate(),
                  style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
                ),
              ],
            ),
            if (streak > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.orange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.orange.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Text('🔥', style: TextStyle(fontSize: 18)),
                    const SizedBox(width: 6),
                    Text(
                      '$streak',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.orange),
                    ),
                  ],
                ),
              )
            else
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.blue,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Center(
                  child: Text('✦', style: TextStyle(fontSize: 20, color: AppColors.white)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 24),

        // Calorie circle
        CalorieCircle(
          consumed: logState.totalCalories,
          goal: logState.calorieGoal,
          protein: logState.totalProtein,
          carbs: logState.totalCarbs,
          fat: logState.totalFat,
        ),
        const SizedBox(height: 8),

        // Quick actions
        const Text(
          'Aggiunta rapida',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 46,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: suggestions.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              return GestureDetector(
                onTap: () => _openAiChat(suggestions[i]['name']),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: AppColors.blue.withValues(alpha: 0.15)),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 6)],
                  ),
                  child: Row(
                    children: [
                      Text(
                        suggestions[i]['name']!,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        suggestions[i]['cal']!,
                        style: const TextStyle(fontSize: 11, color: AppColors.textHint),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),

        // Food diary
        const Text(
          'Diario alimentare',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 10),
        ...meals.map((meal) => _buildMealCard(meal['name']!, meal['icon']!)),

        // Streak banner
        Container(
          margin: const EdgeInsets.only(top: 14),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.orange.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.orange.withValues(alpha: 0.2)),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.orange.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: Text(streak > 0 ? '🔥' : '❄️', style: const TextStyle(fontSize: 24)),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      streak > 0 ? '$streak giorn${streak == 1 ? 'o' : 'i'} di fila!' : 'Nessuna streak',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: streak > 0 ? AppColors.textPrimary : AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      best > 0 ? 'Record: $best giorn${best == 1 ? 'o' : 'i'}' : 'Aggiungi il primo cibo per iniziare!',
                      style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // AI Insight
        Container(
          margin: const EdgeInsets.only(top: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFF0F0FF),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.blue.withValues(alpha: 0.15)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Center(
                  child: Text('✦', style: TextStyle(fontSize: 18, color: AppColors.purple)),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Insight AI',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.purple),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      logState.dailySummary.isNotEmpty
                          ? logState.dailySummary
                          : 'Aggiungi cibi per vedere il riepilogo',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textPrimary, height: 1.4),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMealCard(String mealName, String mealIcon) {
    final logState = ref.watch(dailyLogProvider);
    final foods = logState.mealFoods[mealName] ?? [];
    final isEmpty = foods.isEmpty;
    final calories = foods.fold(0.0, (s, f) => s + f.calories);
    final description = foods.map((f) => f.name).join(', ');

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 2))],
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () {
              if (isEmpty) _openAiChat();
            },
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: isEmpty
                          ? AppColors.textHint.withValues(alpha: 0.08)
                          : AppColors.blue.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(
                        mealIcon,
                        style: TextStyle(fontSize: 20, color: isEmpty ? AppColors.textHint : AppColors.textPrimary),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          mealName,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isEmpty ? 'Tocca per aggiungere' : description,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontStyle: isEmpty ? FontStyle.italic : FontStyle.normal,
                            color: isEmpty ? AppColors.textHint : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  if (isEmpty)
                    const Text('+', style: TextStyle(fontSize: 22, color: AppColors.blue))
                  else
                    Text(
                      '${calories.toInt()} kcal',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                    ),
                ],
              ),
            ),
          ),
          if (!isEmpty) ...[
            Container(height: 1, color: AppColors.divider),
            ...foods.asMap().entries.map((entry) {
              final idx = entry.key;
              final food = entry.value;
              return InkWell(
                onTap: () {
                  ref.read(dailyLogProvider.notifier).removeFood(mealName, idx);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          food.name,
                          style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
                        ),
                      ),
                      Text(
                        '${food.calories.toInt()} kcal',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tabs = <Widget>[
      _buildHomeContent(),
      const ProgressScreen(),
      const StatsScreen(),
      const ProfileScreen(),
    ];

    const navItems = [
      {'icon': '🏠', 'label': 'Home'},
      {'icon': '📊', 'label': 'Progressi'},
      {'icon': '📈', 'label': 'Statistiche'},
      {'icon': '👤', 'label': 'Profilo'},
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                if (_currentTab == 0)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                    child: Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: AppColors.blue,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Center(
                            child: Text('✦', style: TextStyle(fontSize: 16, color: AppColors.white)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          'Macrox',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.textPrimary, letterSpacing: -0.3),
                        ),
                      ],
                    ),
                  ),
                Expanded(child: IndexedStack(index: _currentTab, children: tabs)),
              ],
            ),
            if (_currentTab == 0)
              Positioned(
                bottom: 20,
                left: 0,
                right: 0,
                child: Center(
                  child: GestureDetector(
                    onTap: () => _openAiChat(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      decoration: BoxDecoration(
                        color: AppColors.blue,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(color: AppColors.blue.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 4))],
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('✦', style: TextStyle(fontSize: 20, color: AppColors.white)),
                          SizedBox(width: 8),
                          Text('Aggiungi con AI', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.white)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 12, offset: const Offset(0, -2))],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(navItems.length, (i) {
                final isSelected = _currentTab == i;
                return GestureDetector(
                  onTap: () => setState(() => _currentTab = i),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.blue.withValues(alpha: 0.1) : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          navItems[i]['icon']!,
                          style: TextStyle(fontSize: 22, color: isSelected ? AppColors.blue : AppColors.textHint),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          navItems[i]['label']!,
                          style: TextStyle(
                            fontSize: 11,
                            color: isSelected ? AppColors.blue : AppColors.textHint,
                            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}
