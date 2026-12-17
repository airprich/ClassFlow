import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../data/default_data.dart';
import '../models/classflow_models.dart';
import '../services/ai_service.dart';
import '../services/storage_service.dart';
import '../utils/app_l10n.dart';
import '../utils/schedule_timer.dart';
import '../utils/theme_helper.dart';
import '../widgets/glass_card.dart';

class ScheduleScreen extends StatefulWidget {
  final AppSettings settings;
  final StorageService storage;
  final DateTime now;
  final WeeklySchedule schedule;
  final List<BellSlot> bells;
  final ValueChanged<WeeklySchedule> onUpdateSchedule;
  final ValueChanged<List<BellSlot>> onUpdateBells;
  final ValueChanged<AppSettings> onUpdateSettings;

  const ScheduleScreen({
    super.key,
    required this.settings,
    required this.storage,
    required this.now,
    required this.schedule,
    required this.bells,
    required this.onUpdateSchedule,
    required this.onUpdateBells,
    required this.onUpdateSettings,
  });

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  final _picker = ImagePicker();
  late WeekdayKey _selectedDay;
  bool _ocrBusy = false;

  @override
  void initState() {
    super.initState();
    final today = getTodayWeekdayKey(widget.now);
    final activeDays = widget.settings.studyDays.isNotEmpty
        ? widget.settings.studyDays
        : WeekdayKey.values;
    _selectedDay =
        (today != null && activeDays.contains(today)) ? today : activeDays.first;
  }

  @override
  void didUpdateWidget(covariant ScheduleScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final activeDays = widget.settings.studyDays;
    if (activeDays.isNotEmpty && !activeDays.contains(_selectedDay)) {
      _selectedDay = activeDays.first;
    }
  }

  void _openLessonDialog({LessonItem? existing}) {
    final l = widget.settings.l10n;
    final dayLessons = widget.schedule[_selectedDay] ?? [];
    final nextNum = existing?.number ??
        (dayLessons.isEmpty
            ? 1
            : dayLessons.map((e) => e.number).reduce((a, b) => a > b ? a : b) + 1);
    final bellMatch = widget.bells.where((b) => b.number == nextNum).firstOrNull;

    final numCtrl = TextEditingController(text: '$nextNum');
    final startCtrl = TextEditingController(
        text: existing?.startTime ?? bellMatch?.startTime ?? '08:30');
    final endCtrl = TextEditingController(
        text: existing?.endTime ?? bellMatch?.endTime ?? '09:15');
    final subjCtrl = TextEditingController(text: existing?.subject ?? '');
    final roomCtrl = TextEditingController(text: existing?.room ?? '');
    final hwCtrl = TextEditingController(text: existing?.homework ?? '');

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null
            ? l.t('Добавить урок', 'Add class')
            : l.t('Редактировать урок', 'Edit class')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  SizedBox(
                    width: 72,
                    child: TextField(
                      controller: numCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: l.t('№', '#')),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: startCtrl,
                      decoration:
                          InputDecoration(labelText: l.t('Начало', 'Start')),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: endCtrl,
                      decoration:
                          InputDecoration(labelText: l.t('Конец', 'End')),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: subjCtrl,
                decoration: InputDecoration(labelText: l.t('Предмет', 'Subject')),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: roomCtrl,
                decoration: InputDecoration(labelText: l.t('Кабинет', 'Room')),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: hwCtrl,
                maxLines: 2,
                decoration:
                    InputDecoration(labelText: l.t('Домашнее задание', 'Homework')),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l.t('Отмена', 'Cancel')),
          ),
          FilledButton(
            onPressed: () {
              final subj = subjCtrl.text.trim();
              if (subj.isEmpty) return;
              final item = LessonItem(
                id: existing?.id ??
                    '${_selectedDay.name}-${DateTime.now().millisecondsSinceEpoch}',
                number: int.tryParse(numCtrl.text.trim()) ?? nextNum,
                startTime: startCtrl.text.trim(),
                endTime: endCtrl.text.trim(),
                subject: subj,
                room: roomCtrl.text.trim(),
                homework: hwCtrl.text.trim(),
                done: existing?.done ?? false,
              );
              final nextSchedule =
                  Map<WeekdayKey, List<LessonItem>>.from(widget.schedule);
              final list = List<LessonItem>.from(nextSchedule[_selectedDay] ?? []);
              if (existing == null) {
                list.add(item);
              } else {
                final idx = list.indexWhere((e) => e.id == existing.id);
                if (idx >= 0) list[idx] = item;
              }
              list.sort((a, b) => a.number.compareTo(b.number));
              nextSchedule[_selectedDay] = list;
              widget.onUpdateSchedule(nextSchedule);
              Navigator.pop(ctx);
            },
            child: Text(l.t('Сохранить', 'Save')),
          ),
        ],
      ),
    );
  }

  void _openBellsDialog() {
    final l = widget.settings.l10n;
    var draft = widget.bells.map((b) => b.copyWith()).toList();
    var genNonce = 0;
    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(l.t('Расписание звонков', 'Bell schedule')),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < draft.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 28,
                            child: Text('${draft[i].number}.',
                                style: const TextStyle(fontWeight: FontWeight.w600)),
                          ),
                          Expanded(
                            child: TextFormField(
                              key: ValueKey('bell-s-$genNonce-$i'),
                              initialValue: draft[i].startTime,
                              decoration: InputDecoration(
                                  isDense: true,
                                  labelText: l.t('Начало', 'Start')),
                              onChanged: (v) =>
                                  draft[i] = draft[i].copyWith(startTime: v.trim()),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              key: ValueKey('bell-e-$genNonce-$i'),
                              initialValue: draft[i].endTime,
                              decoration: InputDecoration(
                                  isDense: true, labelText: l.t('Конец', 'End')),
                              onChanged: (v) =>
                                  draft[i] = draft[i].copyWith(endTime: v.trim()),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                setLocal(() {
                  draft = generateBellsFromSettings(widget.settings);
                  genNonce++;
                });
              },
              child: Text(l.t('Сгенерировать', 'Generate')),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l.t('Отмена', 'Cancel')),
            ),
            FilledButton(
              onPressed: () {
                widget.onUpdateBells(draft);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(l.t(
                      'Звонки применены ко всем дням недели',
                      'Bells applied to all weekdays',
                      kk: 'Қоңыраулар аптаның барлық күндеріне қолданылды',
                      uk: 'Дзвінки застосовано до всіх днів тижня',
                    )),
                  ),
                );
              },
              child: Text(l.t('Сохранить', 'Save')),
            ),
          ],
        ),
      ),
    );
  }

  void _deleteLesson(String id) {
    final nextSchedule =
        Map<WeekdayKey, List<LessonItem>>.from(widget.schedule);
    final list = List<LessonItem>.from(nextSchedule[_selectedDay] ?? [])
      ..removeWhere((e) => e.id == id);
    nextSchedule[_selectedDay] = list;
    widget.onUpdateSchedule(nextSchedule);
  }

  Future<void> _scanScheduleFromPhoto() async {
    final l = widget.settings.l10n;
    final profile = widget.settings.activeAiProfile;
    final storedToken = await widget.storage.getToken(profile.id);
    final hasCustom = storedToken.trim().isNotEmpty ||
        profile.baseUrl.trim().startsWith('http://');
    if (widget.settings.isAiDailyLimitReachedFor(hasCustomToken: hasCustom)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l.t(
              'Дневной лимит ИИ (20) исчерпан.',
              'Daily AI limit (20) reached.',
              kk: 'Күндік ЖИ лимиті (20) таусылды.',
              uk: 'Денний ліміт ШІ (20) вичерпано.',
            )),
          ),
        );
      }
      return;
    }
    if (!mounted) return;
    final src = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(l.t('Выбрать из галереи', 'Choose from gallery')),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(l.t('Сфотографировать расписание', 'Take a photo')),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (src == null) return;

    try {
      final file = await _picker.pickImage(
        source: src,
        maxWidth: 1800,
        maxHeight: 1800,
        imageQuality: 88,
      );
      if (file == null) return;

      setState(() => _ocrBusy = true);
      final bytes = await file.readAsBytes();
      final lower = file.name.toLowerCase();
      final mime = lower.endsWith('.png')
          ? 'image/png'
          : lower.endsWith('.webp')
              ? 'image/webp'
              : 'image/jpeg';

      if (!hasCustom) {
        widget.onUpdateSettings(widget.settings.incrementAiUsage());
      }

      final parsed = await AiService.parseScheduleFromImage(
        profile: profile,
        storedToken: storedToken,
        image: ChatImageAttachment(
          mimeType: mime,
          data: base64Encode(bytes),
        ),
        fallbackDay: _selectedDay,
        bells: widget.bells,
      );
      if (!mounted) return;
      setState(() => _ocrBusy = false);

      await _showOcrPreviewDialog(parsed.byDay, parsed.rawText);
    } catch (e) {
      if (!mounted) return;
      setState(() => _ocrBusy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.t('Ошибка распознавания: $e', 'OCR error: $e',
              kk: 'Тану қатесі: $e', uk: 'Помилка розпізнавання: $e')),
        ),
      );
    }
  }

  Future<void> _showOcrPreviewDialog(
    Map<WeekdayKey, List<LessonItem>> byDay,
    String rawText,
  ) async {
    final l = widget.settings.l10n;
    final draft = <WeekdayKey, List<LessonItem>>{};
    for (final e in byDay.entries) {
      draft[e.key] = List<LessonItem>.from(e.value);
    }
    var replaceDays = true;
    var showRaw = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          final daysWithItems = WeekdayKey.values
              .where((d) => (draft[d] ?? const []).isNotEmpty)
              .toList();
          final total =
              draft.values.fold<int>(0, (sum, list) => sum + list.length);

          return AlertDialog(
            title: Text(l.t('Распознано уроков: $total',
                'Recognized classes: $total',
                kk: 'Танылған сабақтар: $total',
                uk: 'Розпізнано уроків: $total')),
            content: SizedBox(
              width: double.maxFinite,
              height: 400,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (total == 0)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          l.t(
                            'Не удалось выделить уроки автоматически. Попробуйте сделать более чёткое и ровное фото или обрежьте лишние поля.',
                            'Could not extract classes automatically. Try a sharper, straighter photo or crop extra margins.',
                          ),
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    if (total > 0) ...[
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          l.t('Заменить найденные дни',
                              'Replace matched days'),
                          style: const TextStyle(fontSize: 13.5),
                        ),
                        subtitle: Text(
                          replaceDays
                              ? l.t('Старые уроки в этих днях будут заменены',
                                  'Existing classes on these days will be replaced')
                              : l.t('Уроки добавятся к уже существующим',
                                  'Classes will be appended to existing ones'),
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        value: replaceDays,
                        onChanged: (v) => setLocal(() => replaceDays = v),
                      ),
                      const Divider(),
                    ],
                    for (final day in daysWithItems) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 6, bottom: 4),
                        child: Text(
                          l.weekdayFull(day),
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 14),
                        ),
                      ),
                      for (var i = 0; i < draft[day]!.length; i++)
                        Builder(builder: (_) {
                          final item = draft[day]![i];
                          return ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              radius: 13,
                              child: Text('${item.number}',
                                  style: const TextStyle(fontSize: 11)),
                            ),
                            title: Text(
                              item.subject,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 13.5, fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              '${item.startTime}–${item.endTime}${item.room.isNotEmpty ? ' · ${item.room}' : ''}',
                              style: const TextStyle(fontSize: 11.5),
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.close, size: 17),
                              onPressed: () => setLocal(() {
                                draft[day]!.removeAt(i);
                              }),
                            ),
                          );
                        }),
                    ],
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () => setLocal(() => showRaw = !showRaw),
                      icon: Icon(
                          showRaw ? Icons.expand_less : Icons.expand_more,
                          size: 18),
                      label: Text(l.t('Сырой текст OCR', 'Raw OCR text')),
                    ),
                    if (showRaw)
                      SelectableText(
                        rawText.trim().isEmpty
                            ? l.t('(пусто)', '(empty)')
                            : rawText.trim(),
                        style: const TextStyle(
                            fontSize: 11.5, fontFamily: 'monospace'),
                      ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(l.t('Отмена', 'Cancel')),
              ),
              if (total > 0)
                FilledButton(
                  onPressed: () {
                    final nextSchedule =
                        Map<WeekdayKey, List<LessonItem>>.from(widget.schedule);
                    for (final entry in draft.entries) {
                      if (entry.value.isEmpty) continue;
                      if (replaceDays) {
                        nextSchedule[entry.key] = entry.value;
                      } else {
                        final combined = [
                          ...(nextSchedule[entry.key] ?? <LessonItem>[]),
                          ...entry.value,
                        ]..sort((a, b) => a.number.compareTo(b.number));
                        nextSchedule[entry.key] = combined;
                      }
                    }
                    widget.onUpdateSchedule(nextSchedule);
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(l.t('Расписание обновлено ($total ур.)',
                            'Schedule updated ($total classes)',
                            kk: 'Кесте жаңартылды ($total саб.)',
                            uk: 'Розклад оновлено ($total ур.)')),
                      ),
                    );
                  },
                  child: Text(l.t('Применить', 'Apply')),
                ),
            ],
          );
        },
      ),
    );
  }

  void _toggleDone(String id) {
    final nextSchedule =
        Map<WeekdayKey, List<LessonItem>>.from(widget.schedule);
    final list = (nextSchedule[_selectedDay] ?? []).map((e) {
      return e.id == id ? e.copyWith(done: !e.done) : e;
    }).toList();
    nextSchedule[_selectedDay] = list;
    widget.onUpdateSchedule(nextSchedule);
  }

  @override
  Widget build(BuildContext context) {
    final p = activePalette(widget.settings,
        platformBrightness: MediaQuery.platformBrightnessOf(context));
    final ts = widget.settings.themeSettings;
    final l = widget.settings.l10n;
    const pad = kCardPadding;
    final live = computeLiveScheduleStatus(
        widget.now, widget.schedule, widget.bells,
        language: widget.settings.language);
    final dayLessons = List<LessonItem>.from(widget.schedule[_selectedDay] ?? [])
      ..sort((a, b) => a.number.compareTo(b.number));

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: ClampingScrollPhysics(),
      ),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        GlassCard(
          settings: ts,
          palette: p,
          padding: const EdgeInsets.all(pad),
          child: Row(
            children: [
              Icon(Icons.schedule, color: p.readableAccent, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      live.statusLine,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: p.onBg),
                    ),
                    Text(
                      live.detailLine,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: p.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: _openBellsDialog,
                child: Text(l.t('Звонки', 'Bells')),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: kWeekdays
              .where((wd) => widget.settings.studyDays.contains(wd.key))
              .map((wd) {
            final selected = _selectedDay == wd.key;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: InkWell(
                  borderRadius: BorderRadius.circular(ts.radiusValue(10)),
                  onTap: () => setState(() => _selectedDay = wd.key),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected ? p.accent : p.inset,
                      borderRadius: BorderRadius.circular(ts.radiusValue(10)),
                      border: Border.all(
                          color: selected ? p.accent : p.borderSubtle),
                    ),
                    child: Text(
                      l.weekdayShort(wd.key),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: selected ? p.accentFg : p.onBg,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                l.weekdayFull(_selectedDay),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: p.onBg,
                ),
              ),
            ),
            FilledButton.tonalIcon(
              onPressed: _ocrBusy ? null : _scanScheduleFromPhoto,
              icon: _ocrBusy
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.document_scanner_outlined, size: 18),
              label: Text(l.t('С фото', 'From photo')),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: () => _openLessonDialog(),
              icon: const Icon(Icons.add, size: 18),
              label: Text(l.t('Урок', 'Class')),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (dayLessons.isEmpty)
          GlassCard(
            settings: ts,
            palette: p,
            padding: const EdgeInsets.all(pad),
            child: Text(
              l.t('На этот день уроков нет. Нажмите «+ Урок», чтобы добавить.',
                  'No classes on this day. Tap «+ Class» to add one.'),
              style: TextStyle(color: p.muted),
            ),
          )
        else
          ...dayLessons.map((lesson) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: GlassCard(
                settings: ts,
                palette: p,
                padding: const EdgeInsets.all(pad),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: p.accent.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${lesson.number}',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: p.readableAccent,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                lesson.subject,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: p.onBg,
                                ),
                              ),
                              Text(
                                '${formatHHMMDisplay(lesson.startTime, widget.settings.clockFormat)} – ${formatHHMMDisplay(lesson.endTime, widget.settings.clockFormat)}${widget.settings.showRoom && lesson.room.isNotEmpty ? ' · ${lesson.room}' : ''}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12, color: p.muted),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => _openLessonDialog(existing: lesson),
                          icon: Icon(Icons.edit_outlined,
                              size: 19, color: p.muted),
                        ),
                        IconButton(
                          onPressed: () => _deleteLesson(lesson.id),
                          icon: Icon(Icons.delete_outline,
                              size: 19, color: p.muted),
                        ),
                      ],
                    ),
                    if (lesson.homework.trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: () => _toggleDone(lesson.id),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: p.inset,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                lesson.done
                                    ? Icons.check_circle
                                    : Icons.radio_button_unchecked,
                                size: 18,
                                color:
                                    lesson.done ? p.readableAccent : p.muted,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  lesson.homework,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: p.onBg,
                                    decoration: lesson.done
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}
