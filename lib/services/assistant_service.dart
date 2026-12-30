import 'dart:convert';
import 'package:http/http.dart' as http;

class AssistantService {
  Future<String> ask({required String prompt, required String apiKey, required String baseUrl, required String model}) async {
    if (apiKey.trim().isEmpty) {
      return 'I can hear you. To enable AI answers, open Settings and add your API key and model. You can also use the built-in shortcuts.';
    }
    final uri = Uri.parse('${baseUrl.replaceAll(RegExp(r'/+$'), '')}/chat/completions');
    final response = await http.post(uri,
      headers: {'Authorization': 'Bearer ${apiKey.trim()}', 'Content-Type': 'application/json'},
      body: jsonEncode({'model': model, 'messages': [
        {'role': 'system', 'content': 'You are NOVA AI, a friendly, capable mobile voice assistant. Be concise when speaking aloud. Never claim to have performed a device action unless the app confirms it.'},
        {'role': 'user', 'content': prompt}
      ], 'temperature': 0.7}),
    ).timeout(const Duration(seconds: 45));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('AI service returned HTTP ${response.statusCode}: ${response.body.substring(0, response.body.length.clamp(0, 400))}');
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final choices = data['choices'] as List<dynamic>?;
    if (choices == null || choices.isEmpty) throw Exception('The AI service returned no answer.');
    return (choices.first['message']?['content'] ?? 'I could not generate a response.').toString().trim();
  }
}
