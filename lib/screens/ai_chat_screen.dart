import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../theme/colors.dart';
import '../services/ai_service.dart';
import '../models/food_item.dart';
import '../providers/daily_log_provider.dart';

class AiChatScreen extends ConsumerStatefulWidget {
  final String? presetMessage;

  const AiChatScreen({super.key, this.presetMessage});

  @override
  ConsumerState<AiChatScreen> createState() => _AiChatScreenState();
}

class _ChatMessage {
  final String text;
  final String type; // 'user', 'ai', 'foodResult', 'system'
  final List<FoodItem>? foods;

  const _ChatMessage({required this.text, required this.type, this.foods});
}

class _AiChatScreenState extends ConsumerState<AiChatScreen> {
  final List<_ChatMessage> _messages = [];
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final AiService _aiService = AiService();

  bool _isLoading = false;
  bool _isConnected = false;

  static const List<String> _suggestions = [
    '2 uova e pane tostato',
    'Pasta al pomodoro',
    'Petto di pollo con riso',
    'Yogurt greco con frutta',
  ];

  static const List<String> _mealKeys = ['Colazione', 'Pranzo', 'Cena', 'Snack'];
  static const Map<String, String> _mealIcons = {
    'Colazione': '☀️',
    'Pranzo': '🍽',
    'Cena': '🌙',
    'Snack': '🍪',
  };

  @override
  void initState() {
    super.initState();
    _addWelcomeMessages();
    _initAi();
    if (widget.presetMessage != null && widget.presetMessage!.isNotEmpty) {
      Timer(const Duration(milliseconds: 300), () {
        if (mounted) _sendMessage(widget.presetMessage!);
      });
    }
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _addWelcomeMessages() {
    _messages.add(const _ChatMessage(
      text: 'Ciao! Sono il tuo assistente nutrizionista AI 🍽️',
      type: 'system',
    ));
    _messages.add(const _ChatMessage(
      text: 'Dimmi cosa hai mangiato e calcolerò le calorie per te.\n\nProva con:\n• "2 uova, pane tostato e caffè"\n• "Un piatto di pasta al ragù"\n• "Petto di griglia con riso"',
      type: 'ai',
    ));
  }

  Future<void> _initAi() async {
    final key = await _aiService.loadApiKey();
    if (!mounted) return;

    if (key == null) {
      setState(() {
        _messages.add(const _ChatMessage(
          text: '⚠️ Chiave API Gemini non configurata.\n\nVai nelle impostazioni per impostare la tua chiave.',
          type: 'system',
        ));
      });
      return;
    }

    final connected = await _aiService.checkConnection();
    if (!mounted) return;
    setState(() {
      _isConnected = connected;
      if (!connected) {
        _messages.add(const _ChatMessage(
          text: '⚠️ Impossibile raggiungere Gemini. Verifica la chiave API e la connessione.',
          type: 'system',
        ));
      }
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String _getSuggestedMeal() {
    final hour = DateTime.now().hour;
    if (hour < 10) return 'Colazione';
    if (hour < 14) return 'Pranzo';
    if (hour < 17) return 'Snack';
    return 'Cena';
  }

  Future<void> _sendMessage([String? text]) async {
    final msg = (text ?? _inputController.text).trim();
    if (msg.isEmpty || _isLoading) return;

    _inputController.clear();
    setState(() {
      _isLoading = true;
      _messages.add(_ChatMessage(text: msg, type: 'user'));
    });
    _scrollToBottom();

    try {
      final foods = await _aiService.analyzeFood(msg);
      if (!mounted) return;

      if (foods.isEmpty) {
        final aiResponse = await _aiService.getChatResponse(msg);
        if (!mounted) return;
        setState(() {
          _messages.add(_ChatMessage(text: aiResponse, type: 'ai'));
        });
      } else {
        setState(() {
          _messages.add(_ChatMessage(
            text: 'Ho analizzato il tuo pasto:',
            type: 'foodResult',
            foods: foods,
          ));
        });
      }
    } catch (e) {
      if (!mounted) return;
      final errMsg = e is AiException
          ? 'Errore: ${e.message}'
          : 'Errore di comunicazione con il server AI.';
      setState(() {
        _messages.add(_ChatMessage(text: errMsg, type: 'system'));
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
        _scrollToBottom();
      }
    }
  }

  Future<void> _confirmAddFoods(List<FoodItem> foods) async {
    final suggested = _getSuggestedMeal();

    final mealType = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.textHint.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Aggiungi a quale pasto?',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 16),
                ..._mealKeys.map((meal) {
                  final isSuggested = meal == suggested;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Material(
                      color: isSuggested
                          ? AppColors.blue.withValues(alpha: 0.08)
                          : AppColors.background,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        onTap: () => Navigator.pop(ctx, meal),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: isSuggested
                                ? Border.all(color: AppColors.blue.withValues(alpha: 0.3))
                                : null,
                          ),
                          child: Row(
                            children: [
                              Text(_mealIcons[meal]!, style: const TextStyle(fontSize: 22)),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  meal,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: isSuggested ? AppColors.blue : AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              if (isSuggested)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: AppColors.blue.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text(
                                    'Consigliato',
                                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.blue),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );

    if (mealType == null || !mounted) return;

    final totalCals = foods.fold(0.0, (s, f) => s + f.calories);
    final totalProtein = foods.fold(0.0, (s, f) => s + f.protein);
    final totalCarbs = foods.fold(0.0, (s, f) => s + f.carbs);
    final totalFat = foods.fold(0.0, (s, f) => s + f.fat);
    final foodNames = foods.map((f) => f.name).join(', ');

    await ref.read(dailyLogProvider.notifier).addFoods(mealType, foods);

    if (!mounted) return;
    setState(() {
      _messages.add(_ChatMessage(
        text: '✅ $foodNames aggiunti a $mealType\n\nCalorie: +${totalCals.toInt()} kcal\nP: ${totalProtein.toStringAsFixed(1)}g • C: ${totalCarbs.toStringAsFixed(1)}g • G: ${totalFat.toStringAsFixed(1)}g',
        type: 'system',
      ));
    });
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // AppBar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Text(
                        '‹',
                        style: TextStyle(fontSize: 28, color: AppColors.textPrimary, height: 1),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppColors.blue,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Center(
                      child: Text('✦', style: TextStyle(fontSize: 16, color: AppColors.white)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Macrox AI',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: _isConnected ? AppColors.green : AppColors.red,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              _isConnected ? 'Connesso a Gemini' : 'Disconnesso',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: _isConnected ? AppColors.green : AppColors.red,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Messages
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                itemCount: _messages.length + (_isLoading ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index >= _messages.length) {
                    return const Align(
                      alignment: Alignment.centerRight,
                      child: Padding(
                        padding: EdgeInsets.only(bottom: 12),
                        child: Text('⏳', style: TextStyle(fontSize: 18)),
                      ),
                    );
                  }
                  return _buildMessage(_messages[index]);
                },
              ),
            ),

            // Suggestions
            if (_messages.length <= 2 && !_isLoading)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Suggerimenti rapidi:',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textHint),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _suggestions.map((s) {
                        return GestureDetector(
                          onTap: () => _sendMessage(s),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: AppColors.blue.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: AppColors.blue.withValues(alpha: 0.2)),
                            ),
                            child: Text(
                              s,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.blue),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),

            // Input bar
            Container(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Color(0x0D000000))),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8)],
                      ),
                      child: TextField(
                        controller: _inputController,
                        onSubmitted: (_) => _sendMessage(),
                        textInputAction: TextInputAction.send,
                        style: const TextStyle(fontSize: 15, color: AppColors.textPrimary),
                        decoration: const InputDecoration(
                          hintText: 'Cosa hai mangiato?',
                          hintStyle: TextStyle(color: AppColors.textHint),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 13),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: _isLoading ? null : () => _sendMessage(),
                    child: Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: _isLoading ? AppColors.textHint : AppColors.blue,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Center(
                        child: Text('➤', style: TextStyle(fontSize: 20, color: AppColors.white)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessage(_ChatMessage msg) {
    switch (msg.type) {
      case 'user':
        return Align(
          alignment: Alignment.centerRight,
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            constraints: const BoxConstraints(maxWidth: 300),
            decoration: BoxDecoration(
              color: AppColors.blue,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(4),
              ),
            ),
            child: Text(
              msg.text,
              style: const TextStyle(fontSize: 15, color: AppColors.white, height: 1.4),
            ),
          ),
        );
      case 'ai':
        return _buildAiMessage(msg);
      case 'foodResult':
        return _buildFoodResult(msg);
      default:
        return Align(
          alignment: Alignment.center,
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            constraints: const BoxConstraints(maxWidth: 320),
            decoration: BoxDecoration(
              color: AppColors.blue.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              msg.text,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.textSecondary, height: 1.4),
            ),
          ),
        );
    }
  }

  Widget _buildAiMessage(_ChatMessage msg) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                  bottomLeft: Radius.circular(4),
                  bottomRight: Radius.circular(16),
                ),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8)],
              ),
              child: Text(
                msg.text,
                style: const TextStyle(fontSize: 15, color: AppColors.textPrimary, height: 1.4),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 30,
            height: 30,
            margin: const EdgeInsets.only(top: 4),
            decoration: BoxDecoration(
              color: AppColors.blue,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Center(
              child: Text('✦', style: TextStyle(fontSize: 14, color: AppColors.white)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFoodResult(_ChatMessage msg) {
    final foods = msg.foods ?? [];
    final totalCalories = foods.fold(0.0, (s, f) => s + f.calories);
    final totalProtein = foods.fold(0.0, (s, f) => s + f.protein);
    final totalCarbs = foods.fold(0.0, (s, f) => s + f.carbs);
    final totalFat = foods.fold(0.0, (s, f) => s + f.fat);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                  bottomLeft: Radius.circular(4),
                  bottomRight: Radius.circular(16),
                ),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8)],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    msg.text,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 12),
                  ...foods.map((food) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppColors.blue.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Center(child: Text('🍽', style: TextStyle(fontSize: 16))),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  food.name,
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  '${food.quantity.toInt()}${food.unit}',
                                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '${food.calories.toInt()} kcal',
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                          ),
                        ],
                      ),
                    );
                  }),
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    margin: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _MacroStat(label: 'Kcal', value: '${totalCalories.toInt()}'),
                        _MacroStat(label: 'Prot', value: '${totalProtein.toInt()}g'),
                        _MacroStat(label: 'Carb', value: '${totalCarbs.toInt()}g'),
                        _MacroStat(label: 'Grassi', value: '${totalFat.toInt()}g'),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () => _confirmAddFoods(foods),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: AppColors.blue,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Center(
                        child: Text(
                          '+ Aggiungi al diario',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.white),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 30,
            height: 30,
            margin: const EdgeInsets.only(top: 4),
            decoration: BoxDecoration(
              color: AppColors.blue,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Center(
              child: Text('✦', style: TextStyle(fontSize: 14, color: AppColors.white)),
            ),
          ),
        ],
      ),
    );
  }
}

class _MacroStat extends StatelessWidget {
  final String label;
  final String value;

  const _MacroStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.textHint),
        ),
      ],
    );
  }
}
