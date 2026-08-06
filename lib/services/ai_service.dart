import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/food_item.dart';

class AiException implements Exception {
  final String message;
  AiException(this.message);

  @override
  String toString() => message;
}

class AiService {
  static const String _storageKey = '@macrox/gemini_api_key';
  static const String _baseUrl =
      'https://generativelanguage.googleapis.com/v1beta/models';
  static const String _model = 'gemini-2.0-flash';

  String? _apiKey;

  Future<void> setApiKey(String key) async {
    _apiKey = key;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, key);
  }

  Future<String?> loadApiKey() async {
    if (_apiKey != null) return _apiKey;
    final prefs = await SharedPreferences.getInstance();
    _apiKey = prefs.getString(_storageKey);
    return _apiKey;
  }

  Future<List<FoodItem>> analyzeFood(String userMessage) async {
    final key = await loadApiKey();
    if (key == null) {
      throw AiException(
          'Chiave API Gemini non configurata. Impostala nelle impostazioni.');
    }

    final prompt = _buildFoodPrompt(userMessage);

    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/$_model:generateContent?key=$key'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {'parts': [{'text': prompt}]}
          ],
          'generationConfig': {
            'temperature': 0.1,
            'maxOutputTokens': 512,
          },
        }),
      );

      if (response.statusCode != 200) {
        throw AiException(
            'Errore Gemini API: ${response.statusCode} - ${response.body}');
      }

      final data = jsonDecode(response.body);
      final content = data['candidates']?[0]?['content']?['parts']?[0]?['text'];
      if (content == null) {
        throw AiException('Risposta Gemini vuota.');
      }
      return _parseResponse(content);
    } on AiException {
      rethrow;
    } catch (e) {
      throw AiException(
          'Impossibile connettersi a Gemini. Verifica la connessione internet e la chiave API.');
    }
  }

  String _buildFoodPrompt(String userMessage) {
    return '''Sei un nutrizionista AI. L'utente ti descrive cosa ha mangiato.
Analizza il cibo e restituisci SOLO un JSON valido con questo formato esatto:

{
  "foods": [
    {
      "name": "nome cibo in italiano",
      "calories": numero_intero_kcal,
      "protein": grammi_proteine_numero_decimale,
      "carbs": grammi_carboidrati_numero_decimale,
      "fat": grammi_grassi_numero_decimale,
      "quantity": quantità_stimata,
      "unit": "g" oppure "ml" oppure "pezzi"
    }
  ]
}

Regole:
- Stima le porzioni realistiche se l'utente non le specifica
- Per "un piatto di pasta" usa ~120g di pasta
- Per "un bicchiere" usa ~200ml
- Restituisci SOLO il JSON, nessun altro testo
- Se non riesci a identificare il cibo, restituisci {"foods": []}

Cibo descritto dall'utente: $userMessage''';
  }

  List<FoodItem> _parseResponse(String content) {
    try {
      final cleaned = content.trim();
      final json = jsonDecode(cleaned);
      if (json is Map<String, dynamic> && json['foods'] is List) {
        return (json['foods'] as List)
            .map((item) => FoodItem.fromJson(item))
            .toList();
      }
      return [];
    } catch (_) {
      throw AiException(
          'Risposta AI non valida. Riprova con una descrizione più precisa del cibo.');
    }
  }

  Future<bool> checkConnection() async {
    final key = await loadApiKey();
    if (key == null) return false;

    try {
      final response = await http
          .post(
            Uri.parse('$_baseUrl/$_model:generateContent?key=$key'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'contents': [
                {
                  'parts': [{'text': 'Rispondi con "ok"'}],
                  'role': 'user'
                }
              ],
              'generationConfig': {'maxOutputTokens': 10},
            }),
          )
          .timeout(const Duration(seconds: 10));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<String> getChatResponse(String userMessage) async {
    final key = await loadApiKey();
    if (key == null) {
      throw AiException(
          'Chiave API Gemini non configurata. Impostala nelle impostazioni.');
    }

    final prompt = '''Sei Macrox, un assistente nutrizionista AI amichevole e motivante.
Rispondi in italiano in modo breve, utile e incoraggiante.
L'utente dice: $userMessage''';

    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/$_model:generateContent?key=$key'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [{'text': prompt}],
              'role': 'user'
            }
          ],
          'generationConfig': {'temperature': 0.7, 'maxOutputTokens': 256},
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['candidates']?[0]?['content']?['parts']?[0]?['text'] ??
            'Nessuna risposta.';
      }
      throw AiException('Errore Gemini API: ${response.statusCode}');
    } on AiException {
      rethrow;
    } catch (e) {
      throw AiException('Connessione al server AI fallita.');
    }
  }
}
