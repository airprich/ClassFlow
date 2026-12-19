import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/classflow_models.dart';

class AiException implements Exception {
  final int statusCode;
  final String message;

  const AiException(this.statusCode, this.message);

  @override
  String toString() => message;
}

class TokenDetectionResult {
  final AiProviderType? provider;
  final String? suggestedBaseUrl;
  final String hint;
  final bool ambiguous;

  const TokenDetectionResult({
    this.provider,
    this.suggestedBaseUrl,
    required this.hint,
    this.ambiguous = false,
  });
}

class AiService {
  /// Only local addresses are allowed over plain HTTP.
  /// Everything else must use HTTPS so the API token is never sent in clear text.
  static bool isLocalBaseUrl(String baseUrl) {
    final raw = baseUrl.trim();
    if (!raw.startsWith('http://')) return false;
    final host = Uri.tryParse(raw)?.host.toLowerCase() ?? '';
    if (host == 'localhost' || host == '127.0.0.1') return true;
    final match = RegExp(r'^(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})$')
        .firstMatch(host);
    if (match == null) return false;
    final a = int.parse(match.group(1)!);
    final b = int.parse(match.group(2)!);
    if (a == 10) return true;
    if (a == 192 && b == 168) return true;
    if (a == 172 && b >= 16 && b <= 31) return true;
    return false;
  }

  static TokenDetectionResult detectFromToken(String token) {
    final t = token.trim();
    if (t.isEmpty) {
      return const TokenDetectionResult(hint: 'Введите API-токен.');
    }
    if (t.startsWith('AIza') || t.startsWith('AQ.')) {
      return TokenDetectionResult(
        provider: AiProviderType.gemini,
        suggestedBaseUrl: AiProviderType.gemini.defaultBaseUrl,
        hint: 'Определён: Google Gemini',
      );
    }
    if (t.startsWith('sk-ant-')) {
      return TokenDetectionResult(
        provider: AiProviderType.anthropic,
        suggestedBaseUrl: AiProviderType.anthropic.defaultBaseUrl,
        hint: 'Определён: Anthropic Claude',
      );
    }
    if (t.startsWith('sk-or-')) {
      return const TokenDetectionResult(
        provider: AiProviderType.openai,
        suggestedBaseUrl: 'https://openrouter.ai/api/v1',
        hint: 'Определён: OpenRouter (OpenAI-совм.)',
      );
    }
    if (t.startsWith('gsk_')) {
      return const TokenDetectionResult(
        provider: AiProviderType.openai,
        suggestedBaseUrl: 'https://api.groq.com/openai/v1',
        hint: 'Определён: Groq (OpenAI-совм.)',
      );
    }
    if (t.startsWith('sk-')) {
      return const TokenDetectionResult(
        ambiguous: true,
        hint: 'Префикс sk- может принадлежать OpenAI, DeepSeek, Mistral или другому сервису — выберите провайдера и Base URL вручную.',
      );
    }
    return const TokenDetectionResult(
      ambiguous: true,
      hint: 'Провайдер не определён автоматически — выберите формат API и Base URL вручную.',
    );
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
      'Форматируй ответ чистым Markdown. Ключевые математические/физические формулы выноси на отдельные строки в блоках \$\$...\$\$ (используй \\frac{a}{b} для дробей), а короткие выражения в тексте пиши в \$...\$.',
    );
    return parts.join(' ');
  }

  static String _cleanBaseUrl(AiProfile profile) {
    final raw = profile.baseUrl.trim();
    final url = raw.isEmpty ? profile.provider.defaultBaseUrl : raw;
    return url.endsWith('/') ? url.substring(0, url.length - 1) : url;
  }

  static Future<List<String>> fetchModels({
    required AiProfile profile,
    required String token,
  }) async {
    final key = token.trim();
    final base = _cleanBaseUrl(profile);

    try {
      if (profile.provider == AiProviderType.gemini) {
        if (key.isEmpty) throw const AiException(401, 'Введите API-токен.');
        final uri = Uri.parse('$base/models');
        final res = await http
            .get(uri, headers: {'x-goog-api-key': key})
            .timeout(const Duration(seconds: 20));
        if (res.statusCode < 200 || res.statusCode >= 300) {
          throw _mapError(res.statusCode, res.body, profile.model);
        }
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final list = (data['models'] as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>()
            .where((m) {
              final methods = (m['supportedGenerationMethods'] as List<dynamic>?) ?? [];
              return methods.contains('generateContent');
            })
            .map((m) => (m['name'] as String? ?? '').replaceFirst('models/', ''))
            .where((id) => id.isNotEmpty)
            .toList();
        return list;
      }

      if (profile.provider == AiProviderType.anthropic) {
        if (key.isEmpty) throw const AiException(401, 'Введите API-токен.');
        final uri = Uri.parse('$base/v1/models');
        final res = await http.get(uri, headers: {
          'x-api-key': key,
          'anthropic-version': '2023-06-01',
        }).timeout(const Duration(seconds: 20));
        if (res.statusCode < 200 || res.statusCode >= 300) {
          throw _mapError(res.statusCode, res.body, profile.model);
        }
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        return (data['data'] as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>()
            .map((m) => m['id'] as String? ?? '')
            .where((id) => id.isNotEmpty)
            .toList();
      }

      // OpenAI-compatible
      final uri = Uri.parse('$base/models');
      final headers = <String, String>{};
      if (key.isNotEmpty) headers['Authorization'] = 'Bearer $key';
      final res = await http.get(uri, headers: headers).timeout(const Duration(seconds: 20));
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw _mapError(res.statusCode, res.body, profile.model);
      }
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final models = (data['data'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map((m) => m['id'] as String? ?? '')
          .where((id) => id.isNotEmpty)
          .toList()
        ..sort();
      return models;
    } on SocketException {
      throw const AiException(0, 'Нет подключения к сети или сервер недоступен.');
    } on TimeoutException {
      throw const AiException(408, 'Превышено время ожидания ответа от сервера.');
    }
  }

  static Future<String> testConnection({
    required AiProfile profile,
    required String token,
  }) async {
    final model = profile.model.trim();
    if (model.isEmpty) {
      throw const AiException(400, 'Укажите название модели.');
    }
    final client = http.Client();
    try {
      final buf = StringBuffer();
      await for (final chunk in streamChat(
        client: client,
        profile: profile,
        token: token,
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
        maxTokens: 32,
        streaming: false,
      )) {
        buf.write(chunk);
      }
      return 'Подключено (${profile.provider.label} · $model): ${buf.toString().trim()}';
    } finally {
      client.close();
    }
  }

  static Stream<String> streamChat({
    required http.Client client,
    required AiProfile profile,
    required String token,
    required List<ChatMessage> history,
    required String systemInstruction,
    required double temperature,
    required int maxTokens,
    required bool streaming,
  }) async* {
    final key = token.trim();
    final base = _cleanBaseUrl(profile);
    final model = profile.model.trim();

    if (model.isEmpty) {
      throw const AiException(400, 'Модель не выбрана. Укажите модель в настройках ИИ.');
    }

    final isLocal = isLocalBaseUrl(base);
    if (base.startsWith('http://') && !isLocal) {
      throw const AiException(400, 'Для внешних серверов нужен HTTPS');
    }

    // A key is only optional for a local OpenAI-compatible server.
    if (key.isEmpty && !(profile.provider == AiProviderType.openai && isLocal)) {
      throw const AiException(
        401,
        'Не задан API-токен. Откройте Настройки → ИИ-ассистент и добавьте токен.',
      );
    }

    final cleanHistory = history.where((m) => m.role != ChatRole.error).toList();

    try {
      if (profile.provider == AiProviderType.gemini) {
        yield* _callGemini(
          client: client,
          base: base,
          key: key,
          model: model,
          history: cleanHistory,
          systemInstruction: systemInstruction,
          temperature: temperature,
          maxTokens: maxTokens,
          streaming: streaming,
        );
      } else if (profile.provider == AiProviderType.anthropic) {
        yield* _callAnthropic(
          client: client,
          base: base,
          key: key,
          model: model,
          history: cleanHistory,
          systemInstruction: systemInstruction,
          temperature: temperature,
          maxTokens: maxTokens,
          streaming: streaming,
        );
      } else {
        yield* _callOpenAi(
          client: client,
          base: base,
          key: key,
          model: model,
          history: cleanHistory,
          systemInstruction: systemInstruction,
          temperature: temperature,
          maxTokens: maxTokens,
          streaming: streaming,
        );
      }
    } on SocketException {
      throw const AiException(0, 'Нет подключения к сети или неверный адрес сервера.');
    } on TimeoutException {
      throw const AiException(408, 'Превышено время ожидания ответа от сервера.');
    }
  }

  static Stream<String> _callGemini({
    required http.Client client,
    required String base,
    required String key,
    required String model,
    required List<ChatMessage> history,
    required String systemInstruction,
    required double temperature,
    required int maxTokens,
    required bool streaming,
  }) async* {
    final cleanModel = model.replaceFirst(RegExp(r'^models/'), '');
    final endpoint = streaming ? 'streamGenerateContent?alt=sse' : 'generateContent';
    final uri = Uri.parse('$base/models/$cleanModel:$endpoint');

    final contents = history.map((msg) {
      final parts = <Map<String, dynamic>>[];
      if (msg.text.trim().isNotEmpty) parts.add({'text': msg.text});
      if (msg.image != null && msg.image!.data.isNotEmpty) {
        parts.add({
          'inlineData': {'mimeType': msg.image!.mimeType, 'data': msg.image!.data},
        });
      }
      return {'role': msg.role == ChatRole.user ? 'user' : 'model', 'parts': parts};
    }).where((m) => (m['parts'] as List).isNotEmpty).toList();

    final body = jsonEncode({
      'contents': contents,
      'systemInstruction': {
        'parts': [
          {'text': systemInstruction}
        ]
      },
      'generationConfig': {
        'temperature': temperature.clamp(0.0, 2.0),
        'maxOutputTokens': maxTokens,
      },
    });

    if (!streaming) {
      final res = await client
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'x-goog-api-key': key,
            },
            body: body,
          )
          .timeout(const Duration(seconds: 60));
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw _mapError(res.statusCode, res.body, cleanModel);
      }
      final text = _extractGeminiText(jsonDecode(res.body) as Map<String, dynamic>);
      if (text.isEmpty) throw const AiException(200, 'Модель вернула пустой ответ.');
      yield text;
      return;
    }

    final req = http.Request('POST', uri)
      ..headers['Content-Type'] = 'application/json'
      ..headers['x-goog-api-key'] = key
      ..body = body;
    final streamed = await client.send(req).timeout(const Duration(seconds: 60));
    if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
      final errBody = await streamed.stream.bytesToString();
      throw _mapError(streamed.statusCode, errBody, cleanModel);
    }

    await for (final line in streamed.stream.transform(utf8.decoder).transform(const LineSplitter())) {
      if (!line.startsWith('data:')) continue;
      final payload = line.substring(5).trim();
      if (payload.isEmpty || payload == '[DONE]') continue;
      try {
        final chunk = _extractGeminiText(jsonDecode(payload) as Map<String, dynamic>);
        if (chunk.isNotEmpty) yield chunk;
      } catch (_) {}
    }
  }

  static String _extractGeminiText(Map<String, dynamic> data) {
    final candidates = data['candidates'] as List<dynamic>?;
    if (candidates == null || candidates.isEmpty) return '';
    final parts = (candidates[0]['content'] as Map<String, dynamic>?)?['parts'] as List<dynamic>?;
    if (parts == null) return '';
    return parts.map((p) => (p as Map<String, dynamic>)['text'] as String? ?? '').join();
  }

  static Stream<String> _callOpenAi({
    required http.Client client,
    required String base,
    required String key,
    required String model,
    required List<ChatMessage> history,
    required String systemInstruction,
    required double temperature,
    required int maxTokens,
    required bool streaming,
  }) async* {
    final uri = Uri.parse('$base/chat/completions');
    final messages = <Map<String, dynamic>>[
      {'role': 'system', 'content': systemInstruction},
    ];
    for (final msg in history) {
      final role = msg.role == ChatRole.user ? 'user' : 'assistant';
      if (msg.image != null && msg.image!.data.isNotEmpty) {
        messages.add({
          'role': role,
          'content': [
            if (msg.text.trim().isNotEmpty) {'type': 'text', 'text': msg.text},
            {
              'type': 'image_url',
              'image_url': {
                'url': 'data:${msg.image!.mimeType};base64,${msg.image!.data}',
              },
            },
          ],
        });
      } else {
        messages.add({'role': role, 'content': msg.text});
      }
    }

    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (key.isNotEmpty) 'Authorization': 'Bearer $key',
    };
    final body = jsonEncode({
      'model': model,
      'messages': messages,
      'temperature': temperature.clamp(0.0, 2.0),
      'max_tokens': maxTokens,
      'stream': streaming,
    });

    if (!streaming) {
      final res = await client
          .post(uri, headers: headers, body: body)
          .timeout(const Duration(seconds: 60));
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw _mapError(res.statusCode, res.body, model);
      }
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final choices = data['choices'] as List<dynamic>?;
      final text = (choices != null && choices.isNotEmpty)
          ? ((choices[0]['message'] as Map<String, dynamic>?)?['content'] as String? ?? '')
          : '';
      if (text.isEmpty) throw const AiException(200, 'Модель вернула пустой ответ.');
      yield text;
      return;
    }

    final req = http.Request('POST', uri)
      ..headers.addAll(headers)
      ..body = body;
    final streamed = await client.send(req).timeout(const Duration(seconds: 60));
    if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
      final errBody = await streamed.stream.bytesToString();
      throw _mapError(streamed.statusCode, errBody, model);
    }

    await for (final line in streamed.stream.transform(utf8.decoder).transform(const LineSplitter())) {
      if (!line.startsWith('data:')) continue;
      final payload = line.substring(5).trim();
      if (payload.isEmpty || payload == '[DONE]') continue;
      try {
        final data = jsonDecode(payload) as Map<String, dynamic>;
        final choices = data['choices'] as List<dynamic>?;
        if (choices != null && choices.isNotEmpty) {
          final delta = choices[0]['delta'] as Map<String, dynamic>?;
          final content = delta?['content'] as String? ?? '';
          if (content.isNotEmpty) yield content;
        }
      } catch (_) {}
    }
  }

  static Stream<String> _callAnthropic({
    required http.Client client,
    required String base,
    required String key,
    required String model,
    required List<ChatMessage> history,
    required String systemInstruction,
    required double temperature,
    required int maxTokens,
    required bool streaming,
  }) async* {
    final uri = Uri.parse('$base/v1/messages');
    final messages = <Map<String, dynamic>>[];
    for (final msg in history) {
      final role = msg.role == ChatRole.user ? 'user' : 'assistant';
      if (msg.image != null && msg.image!.data.isNotEmpty) {
        messages.add({
          'role': role,
          'content': [
            {
              'type': 'image',
              'source': {
                'type': 'base64',
                'media_type': msg.image!.mimeType,
                'data': msg.image!.data,
              },
            },
            if (msg.text.trim().isNotEmpty) {'type': 'text', 'text': msg.text},
          ],
        });
      } else {
        messages.add({'role': role, 'content': msg.text});
      }
    }

    final headers = {
      'Content-Type': 'application/json',
      'x-api-key': key,
      'anthropic-version': '2023-06-01',
    };
    final body = jsonEncode({
      'model': model,
      'system': systemInstruction,
      'messages': messages,
      'temperature': temperature.clamp(0.0, 1.0),
      'max_tokens': maxTokens,
      'stream': streaming,
    });

    if (!streaming) {
      final res = await client
          .post(uri, headers: headers, body: body)
          .timeout(const Duration(seconds: 60));
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw _mapError(res.statusCode, res.body, model);
      }
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final content = data['content'] as List<dynamic>? ?? [];
      final text = content
          .whereType<Map<String, dynamic>>()
          .map((c) => c['text'] as String? ?? '')
          .join();
      if (text.isEmpty) throw const AiException(200, 'Модель вернула пустой ответ.');
      yield text;
      return;
    }

    final req = http.Request('POST', uri)
      ..headers.addAll(headers)
      ..body = body;
    final streamed = await client.send(req).timeout(const Duration(seconds: 60));
    if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
      final errBody = await streamed.stream.bytesToString();
      throw _mapError(streamed.statusCode, errBody, model);
    }

    await for (final line in streamed.stream.transform(utf8.decoder).transform(const LineSplitter())) {
      if (!line.startsWith('data:')) continue;
      final payload = line.substring(5).trim();
      if (payload.isEmpty) continue;
      try {
        final data = jsonDecode(payload) as Map<String, dynamic>;
        if (data['type'] == 'content_block_delta') {
          final delta = data['delta'] as Map<String, dynamic>?;
          final text = delta?['text'] as String? ?? '';
          if (text.isNotEmpty) yield text;
        }
      } catch (_) {}
    }
  }

  static AiException _mapError(int status, String body, String model) {
    String rawMsg = 'HTTP $status';
    try {
      final parsed = jsonDecode(body);
      if (parsed is Map<String, dynamic>) {
        final err = parsed['error'];
        if (err is Map<String, dynamic> && err['message'] is String) {
          rawMsg = err['message'] as String;
        } else if (parsed['message'] is String) {
          rawMsg = parsed['message'] as String;
        }
      }
    } catch (_) {}

    final lower = rawMsg.toLowerCase();
    if (lower.contains('user location is not supported') ||
        lower.contains('location is not supported')) {
      return const AiException(
        400,
        'Google Gemini недоступен в вашем регионе (ошибка 400).\nВключите VPN (США или Европа) либо укажите свой токен OpenRouter / Groq / DeepSeek в Настройках → ИИ-ассистент.',
      );
    }
    if (status == 401 || status == 403 || lower.contains('api key') || lower.contains('invalid_api_key')) {
      return AiException(status, 'Неверный или просроченный API-токен ($status).\nПроверьте токен в Настройках → ИИ-ассистент.');
    }
    if (status == 404 || lower.contains('model') && (lower.contains('not found') || lower.contains('does not exist'))) {
      return AiException(status, 'Модель «$model» не найдена.\nВыберите другую модель из списка в Настройках.');
    }
    if (status == 429 || lower.contains('rate limit') || lower.contains('quota')) {
      return AiException(status, 'Превышен лимит запросов (429).\nПодождите немного или переключитесь на более лёгкую модель.');
    }
    if (lower.contains('image') || lower.contains('vision') || lower.contains('multimodal')) {
      return AiException(status, 'Выбранная модель не поддерживает изображения.\nОтправьте только текст или выберите мультимодальную модель.');
    }
    return AiException(status, 'Ошибка ИИ ($status): $rawMsg');
  }

  static Future<({Map<WeekdayKey, List<LessonItem>> byDay, String rawText})>
      parseScheduleFromImage({
    required AiProfile profile,
    required String storedToken,
    required ChatImageAttachment image,
    required WeekdayKey fallbackDay,
    required List<BellSlot> bells,
  }) async {
    final client = http.Client();
    final buf = StringBuffer();
    final prompt = '''
Распознай школьное расписание уроков на изображении и верни ТОЛЬКО валидный JSON без markdown-обёртки и пояснений.
Формат ответа строго такой:
{
  "days": {
    "mon": [{"number": 1, "subject": "Алгебра", "room": "204", "startTime": "08:30", "endTime": "09:15"}],
    "tue": [],
    "wed": [],
    "thu": [],
    "fri": [],
    "sat": []
  }
}
Правила:
- Ключи дней: mon, tue, wed, thu, fri, sat.
- Если на фото только один день и его название не указано, помести все уроки в "${fallbackDay.name}".
- Поля startTime и endTime в формате ЧЧ:ММ; если время не указано на фото, оставь "" (пустую строку).
- Поле room (кабинет) оставь "", если не указано.
- Исправляй очевидные опечатки и переносы в названиях предметов.
''';
    try {
      await for (final chunk in streamChat(
        client: client,
        profile: profile,
        token: storedToken,
        history: [
          ChatMessage(
            id: 'sched-ocr',
            role: ChatRole.user,
            text: prompt,
            image: image,
            timestamp: DateTime.now().millisecondsSinceEpoch,
          ),
        ],
        systemInstruction:
            'You are a precise schedule extractor. Output valid JSON only.',
        temperature: 0.1,
        maxTokens: 2048,
        streaming: false,
      )) {
        buf.write(chunk);
      }
    } finally {
      client.close();
    }

    final raw = buf.toString().trim();
    var jsonStr = raw;
    final fence = RegExp(r'```(?:json)?\s*([\s\S]*?)```', caseSensitive: false)
        .firstMatch(raw);
    if (fence != null) {
      jsonStr = (fence.group(1) ?? raw).trim();
    } else {
      final firstBrace = raw.indexOf('{');
      final lastBrace = raw.lastIndexOf('}');
      if (firstBrace >= 0 && lastBrace > firstBrace) {
        jsonStr = raw.substring(firstBrace, lastBrace + 1);
      }
    }

    final byDay = <WeekdayKey, List<LessonItem>>{
      for (final d in WeekdayKey.values) d: <LessonItem>[],
    };

    try {
      final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
      final daysObj = (decoded['days'] is Map<String, dynamic>)
          ? decoded['days'] as Map<String, dynamic>
          : decoded;
      for (final day in WeekdayKey.values) {
        final arr = daysObj[day.name];
        if (arr is! List) continue;
        var idx = 0;
        for (final entry in arr) {
          if (entry is! Map<String, dynamic>) continue;
          final subject = (entry['subject'] as String? ?? '').trim();
          if (subject.isEmpty) continue;
          idx++;
          final numVal = (entry['number'] as num?)?.toInt() ?? idx;
          final bellMatch = bells.where((b) => b.number == numVal).firstOrNull;
          final startRaw = (entry['startTime'] as String? ?? '').trim();
          final endRaw = (entry['endTime'] as String? ?? '').trim();
          final room = (entry['room'] as String? ?? '').trim();
          byDay[day]!.add(
            LessonItem(
              id: 'ai-${day.name}-${DateTime.now().millisecondsSinceEpoch}-$idx',
              number: numVal,
              startTime: startRaw.isNotEmpty
                  ? startRaw
                  : (bellMatch?.startTime ?? '08:30'),
              endTime: endRaw.isNotEmpty
                  ? endRaw
                  : (bellMatch?.endTime ?? '09:15'),
              subject: subject,
              room: room,
            ),
          );
        }
        byDay[day]!.sort((a, b) => a.number.compareTo(b.number));
      }
    } catch (_) {
      // Return empty map + rawText so the dialog can display raw response
    }

    return (byDay: byDay, rawText: raw);
  }
}
