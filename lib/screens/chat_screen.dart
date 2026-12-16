import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:image_picker/image_picker.dart';
import '../models/classflow_models.dart';
import '../services/gemini_service.dart';
import '../theme/palettes.dart';
import '../utils/theme_helper.dart';

class ChatScreen extends StatefulWidget {
  final AppSettings settings;
  final List<ChatMessage> messages;
  final ValueChanged<List<ChatMessage>> onUpdateMessages;
  final String initialPrompt;
  final VoidCallback onClearInitialPrompt;
  final VoidCallback onOpenSettings;

  const ChatScreen({
    super.key,
    required this.settings,
    required this.messages,
    required this.onUpdateMessages,
    required this.initialPrompt,
    required this.onClearInitialPrompt,
    required this.onOpenSettings,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _picker = ImagePicker();
  ChatImageAttachment? _attachment;
  bool _loading = false;

  static const _quickPrompts = [
    ('Решить задачу пошагово', 'Реши задачу подробно и пошагово, объясняя каждое действие:\n'),
    ('Краткий пересказ', 'Сделай краткий и понятный пересказ темы по пунктам:\n'),
    ('Проверить решение', 'Проверь моё решение и укажи на ошибки, если они есть:\n'),
    ('Подготовить к тесту', 'Составь краткую шпаргалку и 3 тестовых вопроса по теме:\n'),
  ];

  @override
  void didUpdateWidget(covariant ChatScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialPrompt.isNotEmpty &&
        widget.initialPrompt != oldWidget.initialPrompt) {
      _inputCtrl.text = widget.initialPrompt;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.onClearInitialPrompt();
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Не удалось выбрать изображение: $e')),
        );
      }
    }
  }

  Future<void> _send() async {
    final text = _inputCtrl.text.trim();
    if ((text.isEmpty && _attachment == null) || _loading) return;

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
    setState(() {
      _attachment = null;
      _loading = true;
    });
    _scrollToBottom();

    try {
      final apiKey = GeminiService.resolveApiKey(widget.settings);
      final reply = await GeminiService.generateContent(
        apiKey: apiKey,
        modelId: widget.settings.aiModel,
        history: updated,
        systemInstruction: GeminiService.buildSystemPrompt(widget.settings),
        temperature: widget.settings.aiTemperature,
      );

      final assistantMsg = ChatMessage(
        id: 'a-${DateTime.now().millisecondsSinceEpoch}',
        role: ChatRole.assistant,
        text: reply.text,
        timestamp: DateTime.now().millisecondsSinceEpoch,
      );
      widget.onUpdateMessages([...updated, assistantMsg]);
    } catch (e) {
      final errMsg = ChatMessage(
        id: 'e-${DateTime.now().millisecondsSinceEpoch}',
        role: ChatRole.error,
        text: e.toString(),
        timestamp: DateTime.now().millisecondsSinceEpoch,
      );
      widget.onUpdateMessages([...updated, errMsg]);
    } finally {
      if (mounted) {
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
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = activePalette(widget.settings);
    final hasKey = GeminiService.resolveApiKey(widget.settings).isNotEmpty;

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
                  'Модель: ${widget.settings.aiModel}',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: p.muted),
                ),
              ),
              if (widget.messages.isNotEmpty)
                IconButton(
                  onPressed: () => widget.onUpdateMessages([]),
                  tooltip: 'Очистить чат',
                  icon: Icon(Icons.delete_outline,
                      size: 19, color: p.muted),
                ),
              IconButton(
                onPressed: widget.onOpenSettings,
                tooltip: 'Настройки ИИ',
                icon: Icon(Icons.tune, size: 19, color: p.muted),
              ),
            ],
          ),
        ),
        if (!hasKey)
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
                    'Для работы чата укажите Gemini API-ключ в настройках.',
                    style: TextStyle(fontSize: 12.5, color: p.onBg),
                  ),
                ),
                TextButton(
                  onPressed: widget.onOpenSettings,
                  child: const Text('Указать'),
                ),
              ],
            ),
          ),
        Expanded(
          child: widget.messages.isEmpty
              ? _buildEmptyState(p)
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
                            Text('ClassFlow ИИ думает...',
                                style: TextStyle(
                                    fontSize: 13, color: p.muted)),
                          ],
                        ),
                      );
                    }
                    return _buildMessageBubble(p, widget.messages[idx]);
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
                  child: Text('Изображение прикреплено',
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
                tooltip: 'Прикрепить фото',
                icon: Icon(Icons.image_outlined, color: p.muted),
              ),
              Expanded(
                child: TextField(
                  controller: _inputCtrl,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  decoration: InputDecoration(
                    hintText: 'Спросите про задачу или тему...',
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
                onPressed: _loading ? null : _send,
                icon: const Icon(Icons.arrow_upward),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(ThemePalette p) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 16),
        Icon(Icons.auto_awesome, size: 42, color: p.readableAccent),
        const SizedBox(height: 12),
        Text(
          'Привет! Я репетитор ClassFlow',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w700,
            color: p.onBg,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Пришлите условие задачи, текст или фото из тетради — разберёмся по шагам.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13.5, color: p.muted),
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: _quickPrompts.map((qp) {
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

  Widget _buildMessageBubble(ThemePalette p, ChatMessage msg) {
    final isUser = msg.role == ChatRole.user;
    final isError = msg.role == ChatRole.error;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.85,
        ),
        decoration: BoxDecoration(
          color: isUser
              ? p.accent
              : isError
                  ? const Color(0xFFEF4444).withValues(alpha: 0.15)
                  : p.surface.withValues(alpha: widget.settings.themeSettings.cardAlpha),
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
                style: TextStyle(color: p.accentFg, fontSize: 14),
              )
            else if (isError)
              Text(
                msg.text,
                style: const TextStyle(color: Color(0xFFEF4444), fontSize: 13.5),
              )
            else
              MarkdownBody(
                data: msg.text,
                selectable: true,
                styleSheet: MarkdownStyleSheet(
                  p: TextStyle(color: p.onBg, fontSize: 14, height: 1.45),
                  code: TextStyle(
                    fontFamily: 'monospace',
                    backgroundColor: p.inset,
                    color: p.readableAccent,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
