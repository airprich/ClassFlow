import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/classflow_models.dart';

const String kEnvGeminiApiKey = String.fromEnvironment('GEMINI_API_KEY');
const String kDefaultGeminiModel = 'gemini-2.5-flash';

class GeminiException implements Exception {
  final int statusCode;
  final String message;

  const GeminiException(this.statusCode, this.message);

  @override
  String toString() => message;
}

class GeminiUsage {
  final int promptTokens;
  final int outputTokens;
  final int totalTokens;

  const GeminiUsage({
    required this.promptTokens,
    required this.outputTokens,
    required this.totalTokens,
  });
}

class GeminiReply {
  final String text;
  final String model;
  final GeminiUsage? usage;

  const GeminiReply({
    required this.text,
    required this.model,
    this.usage,
  });
}

class GeminiService {
  static String resolveApiKey(AppSettings settings) {
    final fromSettings = settings.geminiApiKey.trim();
    if (fromSettings.isNotEmpty) return fromSettings;
    return kEnvGeminiApiKey.trim();
  }

  static String buildSystemPrompt(AppSettings settings) {
    final parts = <String>[];
    final base = settings.aiSystemPrompt.trim();
    parts.add(base.isNotEmpty ? base : const AppSettings().aiSystemPrompt);

    if (settings.aiAddressStyle == 'ty') {
      parts.add('Обращайся к пользователю на «ты».');
    } else {
      parts.add('Обращайся к пользователю уважительно на «вы».');
    }

    if (settings.aiResponseLength == 'short') {
      parts.add('Давай максимально краткие и ёмкие ответы без лишних вступлений.');
    } else if (settings.aiResponseLength == 'long') {
      parts.add('Отвечай максимально подробно, с детальными примерами и пояснениями.');
    }

    if (settings.nickname.trim().isNotEmpty) {
      parts.add('Имя пользователя: ${settings.nickname.trim()}.');
    }

    parts.add(
      'Форматируй ответ чистым Markdown: используй списки, жирный текст и блоки кода, формулы записывай понятно (или в LaTeX).',
    );
    return parts.join(' ');
  }

  static Future<GeminiReply> generateContent({
    required String apiKey,
    required String modelId,
    required List<ChatMessage> history,
    required String systemInstruction,
    required double temperature,
  }) async {
    final key = apiKey.trim();
    if (key.isEmpty) {
      throw const GeminiException(
        401,
        'Не задан Gemini API-ключ. Откройте Настройки → ИИ-ассистент и вставьте ваш ключ (Google AI Studio).',
      );
    }

    final cleanModel = modelId.trim().replaceFirst(RegExp(r'^models/'), '');
    final model = cleanModel.isEmpty ? kDefaultGeminiModel : cleanModel;

    final contents = <Map<String, dynamic>>[];
    for (final msg in history) {
      if (msg.role == ChatRole.error) continue;
      final parts = <Map<String, dynamic>>[];
      if (msg.text.trim().isNotEmpty) {
        parts.add({'text': msg.text});
      }
      if (msg.image != null && msg.image!.data.isNotEmpty) {
        parts.add({
          'inlineData': {
            'mimeType': msg.image!.mimeType,
            'data': msg.image!.data,
          },
        });
      }
      if (parts.isEmpty) continue;
      contents.add({
        'role': msg.role == ChatRole.user ? 'user' : 'model',
        'parts': parts,
      });
    }

    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=${Uri.encodeQueryComponent(key)}',
    );

    final body = {
      'contents': contents,
      'systemInstruction': {
        'parts': [
          {'text': systemInstruction}
        ],
      },
      'generationConfig': {
        'temperature': temperature.clamp(0.0, 2.0),
      },
    };

    final response = await http
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 60));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _parseHttpError(response.statusCode, response.body);
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = data['candidates'] as List<dynamic>?;
    String replyText = '';
    if (candidates != null && candidates.isNotEmpty) {
      final content = candidates[0]['content'] as Map<String, dynamic>?;
      final parts = content?['parts'] as List<dynamic>?;
      if (parts != null) {
        replyText = parts
            .map((p) => (p as Map<String, dynamic>)['text'] as String? ?? '')
            .join('')
            .trim();
      }
    }

    if (replyText.isEmpty) {
      replyText = 'Модель вернула пустой ответ. Попробуйте переформулировать запрос.';
    }

    GeminiUsage? usage;
    final usageMeta = data['usageMetadata'] as Map<String, dynamic>?;
    if (usageMeta != null) {
      usage = GeminiUsage(
        promptTokens: (usageMeta['promptTokenCount'] as num?)?.toInt() ?? 0,
        outputTokens: (usageMeta['candidatesTokenCount'] as num?)?.toInt() ?? 0,
        totalTokens: (usageMeta['totalTokenCount'] as num?)?.toInt() ?? 0,
      );
    }

    return GeminiReply(text: replyText, model: model, usage: usage);
  }

  static Future<String> testConnection({
    required String apiKey,
    required String modelId,
  }) async {
    final reply = await generateContent(
      apiKey: apiKey,
      modelId: modelId,
      history: [
        ChatMessage(
          id: 'test',
          role: ChatRole.user,
          text: 'Ответь одним словом: ОК',
          timestamp: DateTime.now().millisecondsSinceEpoch,
        ),
      ],
      systemInstruction: 'Ответь максимально кратко.',
      temperature: 0.1,
    );
    return 'Модель ${reply.model} подключена и отвечает (${reply.text})';
  }

  static GeminiException _parseHttpError(int status, String body) {
    String apiMsg = 'HTTP $status';
    try {
      final parsed = jsonDecode(body) as Map<String, dynamic>;
      final err = parsed['error'] as Map<String, dynamic>?;
      if (err != null && err['message'] is String) {
        apiMsg = err['message'] as String;
      }
    } catch (_) {}

    if (status == 400 || status == 401 || status == 403) {
      return GeminiException(
        status,
        'Ошибка доступа ($status): $apiMsg\n\nПроверьте правильность Gemini API-ключа в Настройках → ИИ-ассистент.',
      );
    }
    if (status == 429) {
      return GeminiException(
        status,
        'Превышен лимит запросов (429): $apiMsg\n\nПодождите минуту или переключитесь на более лёгкую модель (например, gemini-2.5-flash-lite).',
      );
    }
    return GeminiException(status, 'Ошибка Gemini API ($status): $apiMsg');
  }
}
