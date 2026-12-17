import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import '../models/classflow_models.dart';
import '../services/ai_service.dart';
import '../services/storage_service.dart';
import '../theme/palettes.dart';
import '../utils/app_l10n.dart';
import '../utils/theme_helper.dart';
import '../widgets/math_markdown.dart';

class ChatScreen extends StatefulWidget {
  final AppSettings settings;
  final StorageService storage;
  final List<ChatMessage> messages;
  final ValueChanged<List<ChatMessage>> onUpdateMessages;
  final ValueChanged<AppSettings> onUpdateSettings;
  final String initialPrompt;
  final VoidCallback onClearInitialPrompt;
  final VoidCallback onOpenSettings;

  const ChatScreen({
    super.key,
    required this.settings,
    required this.storage,
    required this.messages,
    required this.onUpdateMessages,
    required this.onUpdateSettings,
    required this.initialPrompt,
    required this.onClearInitialPrompt,
    required this.onOpenSettings,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  static const _channel = MethodChannel('com.classflow.app/widgets');
  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _picker = ImagePicker();
  ChatImageAttachment? _attachment;
  bool _loading = false;
  bool _hasToken = true;
  bool _hasCustomToken = false;
  int _chatSessionId = 0;
  http.Client? _activeClient;

  List<(String, String)> _quickPrompts(AppL10n l) => [
        (
          l.t('Решить задачу пошагово', 'Solve step-by-step'),
          l.t('Реши задачу подробно и пошагово, объясняя каждое действие:\n',
              'Solve this problem step by step, explaining each step:\n'),
        ),
        (
          l.t('Краткий пересказ', 'Short summary'),
          l.t('Сделай краткий и понятный пересказ темы по пунктам:\n',
              'Write a clear bullet-point summary of this topic:\n'),
        ),
        (
          l.t('Проверить решение', 'Check my solution'),
          l.t('Проверь моё решение и укажи на ошибки, если они есть:\n',
              'Check my solution and point out any mistakes:\n'),
        ),
        (
          l.t('Подготовить к тесту', 'Prep for quiz'),
          l.t('Составь краткую шпаргалку и 3 тестовых вопроса по теме:\n',
              'Create a short cheat sheet and 3 practice questions on this topic:\n'),
        ),
      ];

  @override
  void initState() {
    super.initState();
    _checkToken();
  }

  @override
  void didUpdateWidget(covariant ChatScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.settings.activeAiProfileId != widget.settings.activeAiProfileId) {
      _checkToken();
    }
    if (widget.initialPrompt.isNotEmpty &&
        widget.initialPrompt != oldWidget.initialPrompt) {
      _inputCtrl.text = widget.initialPrompt;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.onClearInitialPrompt();
      });
    }
  }

  @override
  void dispose() {
    _activeClient?.close();
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _checkToken() async {
    final profile = widget.settings.activeAiProfile;
    final token = await widget.storage.getToken(profile.id);
    final effective = AiService.resolveEffectiveToken(profile, token);
    final isLocal = profile.baseUrl.trim().startsWith('http://');
    final isCustom = token.trim().isNotEmpty || isLocal;
    if (mounted) {
      setState(() {
        _hasToken = effective.isNotEmpty || isLocal;
        _hasCustomToken = isCustom;
      });
    }
  }

  Future<void> _pickImage() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 84,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final lower = file.name.toLowerCase();
      final mime = lower.endsWith('.png')
          ? 'image/png'
          : lower.endsWith('.webp')
              ? 'image/webp'
              : 'image/jpeg';
      setState(() {
        _attachment = ChatImageAttachment(
          mimeType: mime,
          data: base64Encode(bytes),
        );
      });
    } catch (e) {
      if (mounted) {
        final l = widget.settings.l10n;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(l.t('Не удалось выбрать изображение: $e',
                  'Could not pick image: $e',
                  kk: 'Суретті таңдау мүмкін болмады: $e',
                  uk: 'Не вдалося вибрати зображення: $e'))),
        );
      }
    }
  }

  void _clearChat() {
    _chatSessionId++;
    _activeClient?.close();
    _activeClient = null;
    setState(() => _loading = false);
    widget.onUpdateMessages([]);
  }

  String _buildExportText(AppL10n l) {
    final buf = StringBuffer();
    buf.writeln(l.t(
      '# Контекст диалога из ClassFlow\nПродолжи помощь пользователю с учётом всей истории ниже:\n',
      '# Chat context exported from ClassFlow\nContinue helping the user based on the conversation below:\n',
      kk: '# ClassFlow чатынан экспортталған тарих\nТөмендегі сұхбат негізінде көмекті жалғастыр:\n',
      uk: '# Історія діалогу з ClassFlow\nПродовж допомогу користувачеві з урахуванням історії нижче:\n',
    ));
    for (final m in widget.messages) {
      if (m.role == ChatRole.error) continue;
      final roleName = m.role == ChatRole.user
          ? l.t('Пользователь', 'User', kk: 'Пайдаланушы', uk: 'Користувач')
          : l.t('Ассистент', 'Assistant', kk: 'Көмекші', uk: 'Асистент');
      buf.writeln('## $roleName');
      if (m.image != null && m.image!.data.isNotEmpty) {
        buf.writeln(l.t('[Прикреплено изображение]', '[Image attached]',
            kk: '[Сурет тіркелген]', uk: '[Прикріплено зображення]'));
      }
      if (m.text.trim().isNotEmpty) {
        buf.writeln(m.text.trim());
      }
      buf.writeln();
    }
    return buf.toString().trim();
  }

  Future<void> _showExportChatSheet() async {
    final l = widget.settings.l10n;
    final p = activePalette(widget.settings,
        platformBrightness: MediaQuery.platformBrightnessOf(context));
    if (widget.messages.isEmpty) return;
    final exportText = _buildExportText(l);

    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l.t(
                  'Экспорт истории для другого ИИ',
                  'Export chat for another AI',
                  kk: 'Басқа ЖИ үшін чатты экспорттау',
                  uk: 'Експорт історії для іншого ШІ',
                ),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: p.onBg,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l.t(
                  'Сохраните файл или скопируйте переписку, чтобы вставить в ChatGPT, Claude, DeepSeek или другой ИИ.',
                  'Save a file or copy the conversation to paste into ChatGPT, Claude, DeepSeek, or another AI.',
                  kk: 'ChatGPT, Claude немесе басқа ЖИ-ге қою үшін файлды сақтаңыз немесе мәтінді көшіріңіз.',
                  uk: 'Збережіть файл або скопіюйте листування, щоб вставити в ChatGPT, Claude, DeepSeek чи інший ШІ.',
                ),
                style: TextStyle(fontSize: 12.5, color: p.muted),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.download_rounded, color: p.readableAccent),
                title: Text(l.t(
                  'Скачать файл (.md)',
                  'Download file (.md)',
                  kk: 'Файлды жүктеу (.md)',
                  uk: 'Завантажити файл (.md)',
                )),
                onTap: () async {
                  Navigator.pop(ctx);
                  try {
                    final saved = await _channel.invokeMethod<bool>(
                          'saveTextFile',
                          {
                            'fileName':
                                'classflow_chat_${DateTime.now().millisecondsSinceEpoch}.md',
                            'content': exportText,
                          },
                        ) ??
                        false;
                    if (mounted && saved) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(l.t(
                            'История чата сохранена',
                            'Chat history saved',
                            kk: 'Чат тарихы сақталды',
                            uk: 'Історію чату збережено',
                          )),
                        ),
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('$e')),
                      );
                    }
                  }
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.copy_all_rounded, color: p.readableAccent),
                title: Text(l.t(
                  'Скопировать промпт для другого ИИ',
                  'Copy prompt for another AI',
                  kk: 'Басқа ЖИ үшін промптты көшіру',
                  uk: 'Скопіювати промпт для іншого ШІ',
                )),
                onTap: () async {
                  Navigator.pop(ctx);
                  await Clipboard.setData(ClipboardData(text: exportText));
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(l.t(
                          'История скопирована — вставьте в любой другой ИИ',
                          'History copied — paste into any other AI',
                          kk: 'Тарих көшірілді — кез келген басқа ЖИ-ге қойыңыз',
                          uk: 'Історію скопійовано — вставте в будь-який інший ШІ',
                        )),
                      ),
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _stopGeneration() {
    _chatSessionId++;
    _activeClient?.close();
    _activeClient = null;
    if (mounted) {
      setState(() => _loading = false);
    }
  }

  Future<void> _retryMessage(ChatMessage msg) async {
    if (_loading) return;
    final idx = widget.messages.indexWhere((m) => m.id == msg.id);
    if (idx < 0) return;

    // Find the preceding user message
    ChatMessage? lastUser;
    int userIdx = -1;
    for (var i = idx; i >= 0; i--) {
      if (widget.messages[i].role == ChatRole.user) {
        lastUser = widget.messages[i];
        userIdx = i;
        break;
      }
    }
    if (lastUser == null) return;

    final baseHistory = widget.messages.sublist(0, userIdx + 1);
    widget.onUpdateMessages(baseHistory);
    await _runAiRequest(baseHistory);
  }

  Future<void> _send() async {
    final text = _inputCtrl.text.trim();
    if ((text.isEmpty && _attachment == null) || _loading) return;

    final profile = widget.settings.activeAiProfile;
    final storedToken = await widget.storage.getToken(profile.id);
    final isLocal = profile.baseUrl.trim().startsWith('http://');
    final hasCustom = storedToken.trim().isNotEmpty || isLocal;
    if (mounted) {
      setState(() => _hasCustomToken = hasCustom);
    }

    if (widget.settings.isAiDailyLimitReachedFor(hasCustomToken: hasCustom)) {
      final l = widget.settings.l10n;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l.t(
              'Дневной лимит (20 сообщ.) исчерпан. Вставьте свой ключ в Настройках или скачайте историю.',
              'Daily limit (20 msgs) reached. Add your own key in Settings or export chat.',
              kk: 'Күндік лимит (20 хаб.) таусылды. Баптауларда өз кілтіңізді енгізіңіз немесе тарихты жүктеңіз.',
              uk: 'Денний ліміт (20 повід.) вичерпано. Вставте свій ключ у Налаштуваннях або завантажте історію.',
            )),
          ),
        );
      }
      return;
    }

    if (!hasCustom) {
      widget.onUpdateSettings(widget.settings.incrementAiUsage());
    }

    final userMsg = ChatMessage(
      id: 'u-${DateTime.now().millisecondsSinceEpoch}',
      role: ChatRole.user,
      text: text,
      image: _attachment,
      timestamp: DateTime.now().millisecondsSinceEpoch,
    );

    final updated = [...widget.messages, userMsg];
    widget.onUpdateMessages(updated);
    _inputCtrl.clear();
    setState(() => _attachment = null);
    _scrollToBottom();

    await _runAiRequest(updated);
  }

  Future<void> _runAiRequest(List<ChatMessage> conversation) async {
    final reqSession = _chatSessionId;
    final client = http.Client();
    _activeClient = client;

    setState(() => _loading = true);

    final profile = widget.settings.activeAiProfile;
    final token = await widget.storage.getToken(profile.id);
    if (mounted) {
      final effective = AiService.resolveEffectiveToken(profile, token);
      final isLocal = profile.baseUrl.trim().startsWith('http://');
      setState(() {
        _hasToken = effective.isNotEmpty || isLocal;
        _hasCustomToken = token.trim().isNotEmpty || isLocal;
      });
    }

    // Apply context length limit
    final maxCtx = widget.settings.aiContextLength;
    final contextSlice = conversation.length > maxCtx
        ? conversation.sublist(conversation.length - maxCtx)
        : conversation;

    final assistantId = 'a-${DateTime.now().millisecondsSinceEpoch}';
    final buf = StringBuffer();
    var addedAssistant = false;

    try {
      await for (final chunk in AiService.streamChat(
        client: client,
        profile: profile,
        token: token,
        history: contextSlice,
        systemInstruction: AiService.buildSystemPrompt(widget.settings),
        temperature: widget.settings.aiTemperature,
        maxTokens: widget.settings.aiMaxTokens,
        streaming: widget.settings.aiStreaming,
      )) {
        if (!mounted || _chatSessionId != reqSession) return;
        buf.write(chunk);
        final current = List<ChatMessage>.from(widget.messages);
        final aiMsg = ChatMessage(
          id: assistantId,
          role: ChatRole.assistant,
          text: buf.toString(),
          timestamp: DateTime.now().millisecondsSinceEpoch,
        );
        if (!addedAssistant) {
          current.add(aiMsg);
          addedAssistant = true;
        } else if (current.isNotEmpty && current.last.id == assistantId) {
          current[current.length - 1] = aiMsg;
        }
        widget.onUpdateMessages(current);
        _scrollToBottom();
      }
    } catch (e) {
      if (!mounted || _chatSessionId != reqSession) return;
      final current = List<ChatMessage>.from(widget.messages);
      current.add(
        ChatMessage(
          id: 'e-${DateTime.now().millisecondsSinceEpoch}',
          role: ChatRole.error,
          text: e.toString(),
          timestamp: DateTime.now().millisecondsSinceEpoch,
        ),
      );
      widget.onUpdateMessages(current);
    } finally {
      client.close();
      if (_activeClient == client) _activeClient = null;
      if (mounted && _chatSessionId == reqSession) {
        setState(() => _loading = false);
        _scrollToBottom();
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = activePalette(widget.settings,
        platformBrightness: MediaQuery.platformBrightnessOf(context));
    final profile = widget.settings.activeAiProfile;
    final l = widget.settings.l10n;

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: p.surfaceSolid.withValues(alpha: 0.85),
            border: Border(bottom: BorderSide(color: p.borderSubtle)),
          ),
          child: Row(
            children: [
              Icon(Icons.auto_awesome, size: 18, color: p.readableAccent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${profile.name} · ${profile.model.isEmpty ? l.t("модель не задана", "no model selected") : profile.model}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: p.muted),
                ),
              ),
              if (!_hasCustomToken)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  margin: const EdgeInsets.only(right: 4),
                  decoration: BoxDecoration(
                    color: widget.settings.isAiDailyLimitReachedFor(
                            hasCustomToken: _hasCustomToken)
                        ? Colors.redAccent.withValues(alpha: 0.18)
                        : p.inset,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${widget.settings.usedAiToday}/${AppSettings.kBuiltInDailyLimit}',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: widget.settings.isAiDailyLimitReachedFor(
                              hasCustomToken: _hasCustomToken)
                          ? Colors.redAccent
                          : p.muted,
                    ),
                  ),
                ),
              if (widget.messages.isNotEmpty) ...[
                IconButton(
                  onPressed: _showExportChatSheet,
                  tooltip: l.t('Скачать историю для ИИ', 'Export chat for AI',
                      kk: 'Чатты жүктеу', uk: 'Експорт чату для ШІ'),
                  icon: Icon(Icons.download_outlined, size: 19, color: p.muted),
                ),
                IconButton(
                  onPressed: _clearChat,
                  tooltip: l.t('Очистить чат', 'Clear chat'),
                  icon: Icon(Icons.delete_outline, size: 19, color: p.muted),
                ),
              ],
              IconButton(
                onPressed: widget.onOpenSettings,
                tooltip: l.t('Настройки ИИ', 'AI Settings'),
                icon: Icon(Icons.tune, size: 19, color: p.muted),
              ),
            ],
          ),
        ),
        if (widget.settings.isAiDailyLimitReachedFor(hasCustomToken: _hasCustomToken))
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            color: Colors.redAccent.withValues(alpha: 0.14),
            child: Row(
              children: [
                const Icon(Icons.lock_clock, size: 18, color: Colors.redAccent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l.t(
                      'Дневной лимит (20 сообщ.) исчерпан. Вставьте свой ключ в Настройках или скачайте историю.',
                      'Daily limit (20 msgs) reached. Add your own key in Settings or export chat.',
                      kk: 'Күндік лимит (20 хаб.) таусылды. Өз кілтіңізді енгізіңіз немесе тарихты жүктеңіз.',
                      uk: 'Денний ліміт (20 повід.) вичерпано. Вставте свій ключ у Налаштуваннях або завантажте історію.',
                    ),
                    style: TextStyle(fontSize: 12.5, color: p.onBg),
                  ),
                ),
                if (widget.messages.isNotEmpty)
                  TextButton(
                    onPressed: _showExportChatSheet,
                    child: Text(l.t('Скачать чат', 'Export',
                        kk: 'Жүктеу', uk: 'Завантажити')),
                  ),
                TextButton(
                  onPressed: widget.onOpenSettings,
                  child: Text(l.t('Свой ключ', 'Own key',
                      kk: 'Өз кілті', uk: 'Свій ключ')),
                ),
              ],
            ),
          )
        else if (!_hasToken)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            color: p.accent.withValues(alpha: 0.14),
            child: Row(
              children: [
                Icon(Icons.key, size: 18, color: p.readableAccent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l.t('Укажите API-токен в Настройках → ИИ-ассистент.',
                        'Set your API token in Settings → AI Assistant.'),
                    style: TextStyle(fontSize: 12.5, color: p.onBg),
                  ),
                ),
                TextButton(
                  onPressed: widget.onOpenSettings,
                  child: Text(l.t('Указать', 'Set up')),
                ),
              ],
            ),
          ),
        Expanded(
          child: widget.messages.isEmpty
              ? _buildEmptyState(p, l)
              : ListView.builder(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.all(16),
                  itemCount: widget.messages.length + (_loading ? 1 : 0),
                  itemBuilder: (_, idx) {
                    if (idx == widget.messages.length) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: p.accent,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(l.t('ИИ печатает...', 'AI is typing...'),
                                  style:
                                      TextStyle(fontSize: 13, color: p.muted)),
                            ),
                            TextButton.icon(
                              onPressed: _stopGeneration,
                              icon: const Icon(Icons.stop_circle_outlined,
                                  size: 16),
                              label: Text(l.t('Стоп', 'Stop')),
                            ),
                          ],
                        ),
                      );
                    }
                    return _buildMessageBubble(p, widget.messages[idx], l);
                  },
                ),
        ),
        if (_attachment != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            color: p.inset,
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.memory(
                    base64Decode(_attachment!.data),
                    width: 44,
                    height: 44,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                      l.t('Изображение прикреплено', 'Image attached'),
                      style: TextStyle(fontSize: 12.5, color: p.onBg)),
                ),
                IconButton(
                  onPressed: () => setState(() => _attachment = null),
                  icon: const Icon(Icons.close, size: 18),
                ),
              ],
            ),
          ),
        Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          decoration: BoxDecoration(
            color: p.surfaceSolid.withValues(alpha: 0.92),
            border: Border(top: BorderSide(color: p.borderSubtle)),
          ),
          child: Row(
            children: [
              IconButton(
                onPressed: _pickImage,
                tooltip: l.t('Прикрепить фото', 'Attach image'),
                icon: Icon(Icons.image_outlined, color: p.muted),
              ),
              Expanded(
                child: TextField(
                  controller: _inputCtrl,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: widget.settings.chatSendOnEnter
                      ? TextInputAction.send
                      : TextInputAction.newline,
                  onSubmitted:
                      widget.settings.chatSendOnEnter ? (_) => _send() : null,
                  decoration: InputDecoration(
                    hintText: l.t('Спросите про задачу или тему...',
                        'Ask about a problem or topic...'),
                    filled: true,
                    fillColor: p.inset,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _loading ? _stopGeneration : _send,
                tooltip: _loading
                    ? l.t('Остановить', 'Stop')
                    : l.t('Отправить', 'Send'),
                icon: Icon(_loading ? Icons.stop : Icons.arrow_upward),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(ThemePalette p, AppL10n l) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 16),
        Icon(Icons.auto_awesome, size: 42, color: p.readableAccent),
        const SizedBox(height: 12),
        Text(
          l.t('Привет! Я репетитор ClassFlow', 'Hi! I am ClassFlow Tutor'),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w700,
            color: p.onBg,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          l.t('Пришлите условие задачи, текст или фото из тетради — разберёмся по шагам.',
              'Send a problem, text, or notebook photo — we will break it down step by step.'),
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13.5, color: p.muted),
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: _quickPrompts(l).map((qp) {
            return ActionChip(
              label: Text(qp.$1),
              onPressed: () {
                _inputCtrl.text = qp.$2;
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildMessageBubble(ThemePalette p, ChatMessage msg, AppL10n l) {
    final isUser = msg.role == ChatRole.user;
    final isError = msg.role == ChatRole.error;
    final fontSize = widget.settings.chatFontSize;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.86,
        ),
        decoration: BoxDecoration(
          color: isUser
              ? p.accent
              : isError
                  ? const Color(0xFFEF4444).withValues(alpha: 0.15)
                  : p.surface.withValues(
                      alpha: widget.settings.themeSettings.cardAlpha),
          borderRadius: BorderRadius.circular(14),
          border: isUser
              ? null
              : Border.all(
                  color: isError ? const Color(0xFFEF4444) : p.borderSubtle),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (msg.image != null && msg.image!.data.isNotEmpty) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.memory(
                  base64Decode(msg.image!.data),
                  height: 160,
                  fit: BoxFit.cover,
                ),
              ),
              if (msg.text.isNotEmpty) const SizedBox(height: 8),
            ],
            if (isUser)
              Text(
                msg.text,
                style: TextStyle(color: p.accentFg, fontSize: fontSize),
              )
            else if (isError)
              Text(
                msg.text,
                style: TextStyle(
                    color: const Color(0xFFEF4444), fontSize: fontSize - 0.5),
              )
            else
              MathMarkdownBody(
                data: msg.text,
                palette: p,
                fontSize: fontSize,
              ),
            if (!isUser && !_loading) ...[
              const SizedBox(height: 6),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(6),
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: msg.text));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content: Text(l.t(
                                'Ответ скопирован', 'Response copied'))),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 4),
                      child: Row(
                        children: [
                          Icon(Icons.copy, size: 14, color: p.muted),
                          const SizedBox(width: 4),
                          Text(l.t('Копировать', 'Copy'),
                              style: TextStyle(fontSize: 11.5, color: p.muted)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    borderRadius: BorderRadius.circular(6),
                    onTap: () => _retryMessage(msg),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 4),
                      child: Row(
                        children: [
                          Icon(Icons.refresh, size: 14, color: p.muted),
                          const SizedBox(width: 4),
                          Text(l.t('Повторить', 'Retry'),
                              style: TextStyle(fontSize: 11.5, color: p.muted)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
