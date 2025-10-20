import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_keys.dart';
import '../models/chat_message.dart';

class OpenAIService {
  OpenAIService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<String> sendChat(List<ChatMessage> messages) async {
    if (openAiApiKey == 'YOUR_OPENAI_API_KEY' || openAiApiKey.isEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 600));
      return 'Добавьте ключ OPENAI_API_KEY в переменные сборки.';
    }

    final payload = {
      'model': 'gpt-3.5-turbo',
      'messages': messages
          .map((message) => {
                'role': message.role.apiName,
                'content': message.content,
              })
          .toList(),
    };

    final response = await _client.post(
      Uri.parse('https://api.openai.com/v1/chat/completions'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $openAiApiKey',
      },
      body: jsonEncode(payload),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final choices = data['choices'] as List<dynamic>?;
      if (choices != null && choices.isNotEmpty) {
        final message = choices.first['message'] as Map<String, dynamic>?;
        if (message != null && message['content'] is String) {
          return (message['content'] as String).trim();
        }
      }
      return 'Ответ не найден.';
    }

    return 'Ошибка OpenAI: ${response.statusCode}';
  }

  void dispose() {
    _client.close();
  }
}
