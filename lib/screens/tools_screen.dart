import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/formulas_data.dart';
import '../data/tables_data.dart';
import '../models/classflow_models.dart';
import '../theme/palettes.dart';
import '../utils/app_l10n.dart';
import '../utils/theme_helper.dart';
import '../widgets/glass_card.dart';
import '../widgets/pill_selector.dart';

class ToolsScreen extends StatefulWidget {
  final AppSettings settings;
  final Set<String> favoriteIds;
  final ValueChanged<String> onToggleFavorite;
  final ValueChanged<String> onAskAI;

  const ToolsScreen({
    super.key,
    required this.settings,
    required this.favoriteIds,
    required this.onToggleFavorite,
    required this.onAskAI,
  });

  @override
  State<ToolsScreen> createState() => _ToolsScreenState();
}

class _ToolsScreenState extends State<ToolsScreen> {
  int _section = 0; // 0: Решатель, 1: Формулы, 2: Избранное
  int _solverMode = 0; // 0: Квадратное, 1: Линейное, 2: Проценты, 3: Пропорция, 4: Среднее
  String _search = '';
  FormulaSubject? _subjectFilter; // null = Все
  String? _expandedId;

  // Solver controllers
  final _aCtrl = TextEditingController(text: '1');
  final _bCtrl = TextEditingController(text: '-5');
  final _cCtrl = TextEditingController(text: '6');
  final _linACtrl = TextEditingController(text: '2');
  final _linBCtrl = TextEditingController(text: '-8');
  final _pctXCtrl = TextEditingController(text: '25');
  final _pctYCtrl = TextEditingController(text: '200');
  final _propACtrl = TextEditingController(text: '3');
  final _propBCtrl = TextEditingController(text: '12');
  final _propCCtrl = TextEditingController(text: '5');
  final _avgCtrl = TextEditingController(text: '4, 5, 5, 3, 4');

  double? _parse(TextEditingController c) =>
      double.tryParse(c.text.replaceAll(',', '.').trim());

  String _fmt(double n) {
    if (n.abs() < 1e-10) return '0';
    final r = (n * 10000).round() / 10000;
    return r == r.roundToDouble() ? '${r.toInt()}' : '$r';
  }

  @override
  void dispose() {
    _aCtrl.dispose();
    _bCtrl.dispose();
    _cCtrl.dispose();
    _linACtrl.dispose();
    _linBCtrl.dispose();
    _pctXCtrl.dispose();
    _pctYCtrl.dispose();
    _propACtrl.dispose();
    _propBCtrl.dispose();
    _propCCtrl.dispose();
    _avgCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = activePalette(widget.settings,
        platformBrightness: MediaQuery.platformBrightnessOf(context));
    final ts = widget.settings.themeSettings;
    final l = widget.settings.l10n;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: PillSelector<int>(
            items: [
              (0, l.t('Решатель', 'Solver')),
              (1, l.t('Формулы', 'Formulas')),
              (2, l.t('Избранное (${widget.favoriteIds.length})',
                  'Favorites (${widget.favoriteIds.length})',
                  kk: 'Таңдаулы (${widget.favoriteIds.length})',
                  uk: 'Обране (${widget.favoriteIds.length})')),
            ],
            selected: _section,
            settings: ts,
            palette: p,
            onSelect: (idx) => setState(() => _section = idx),
          ),
        ),
        Expanded(
          child: _section == 0
              ? _buildSolver(p)
              : _buildFormulas(p, favoritesOnly: _section == 2),
        ),
      ],
    );
  }

  Widget _buildSolver(ThemePalette p) {
    final l = widget.settings.l10n;
    const pad = kCardPadding;
    final modes = [
      l.t('Квадратное', 'Quadratic'),
      l.t('Линейное', 'Linear'),
      l.t('Проценты', 'Percent'),
      l.t('Пропорция', 'Proportion'),
      l.t('Среднее', 'Average'),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(modes.length, (i) {
              final active = _solverMode == i;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(modes[i]),
                  selected: active,
                  onSelected: (_) => setState(() => _solverMode = i),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 12),
        GlassCard(
          settings: widget.settings.themeSettings,
          palette: p,
          padding: const EdgeInsets.all(pad),
          child: _buildSolverBody(p),
        ),
      ],
    );
  }

  Widget _buildSolverBody(ThemePalette p) {
    final l = widget.settings.l10n;
    switch (_solverMode) {
      case 0:
        final a = _parse(_aCtrl);
        final b = _parse(_bCtrl);
        final c = _parse(_cCtrl);
        String result = l.t('Введите числа a, b и c', 'Enter values a, b and c');
        if (a != null && b != null && c != null) {
          if (a == 0) {
            result = b == 0
                ? l.t('При a = 0 и b = 0 уравнение не зависит от x.',
                    'When a = 0 and b = 0, equation does not depend on x.')
                : l.t('Линейное уравнение: x = ${_fmt(-c / b)}',
                    'Linear equation: x = ${_fmt(-c / b)}',
                    kk: 'Сызықтық теңдеу: x = ${_fmt(-c / b)}',
                    uk: 'Лінійне рівняння: x = ${_fmt(-c / b)}');
          } else {
            final d = b * b - 4 * a * c;
            if (d < 0) {
              result = l.t('D = ${_fmt(d)} < 0\nДействительных корней нет.',
                  'D = ${_fmt(d)} < 0\nNo real roots.',
                  kk: 'D = ${_fmt(d)} < 0\nНақты түбірлері жоқ.',
                  uk: 'D = ${_fmt(d)} < 0\nДійсних коренів немає.');
            } else if (d == 0) {
              final x = -b / (2 * a);
              result = l.t('D = 0\nОдин корень: x = ${_fmt(x)}',
                  'D = 0\nOne root: x = ${_fmt(x)}',
                  kk: 'D = 0\nБір түбір: x = ${_fmt(x)}',
                  uk: 'D = 0\nОдин корінь: x = ${_fmt(x)}');
            } else {
              final sq = math.sqrt(d);
              final x1 = (-b - sq) / (2 * a);
              final x2 = (-b + sq) / (2 * a);
              result =
                  'D = ${_fmt(d)} (√D = ${_fmt(sq)})\nx₁ = ${_fmt(x1)}\nx₂ = ${_fmt(x2)}\n'
                  '${l.t('Виета', 'Vieta')}: x₁+x₂ = ${_fmt(-b / a)}, x₁·x₂ = ${_fmt(c / a)}';
            }
          }
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('ax² + bx + c = 0',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: p.onBg)),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _numField(_aCtrl, 'a')),
                const SizedBox(width: 8),
                Expanded(child: _numField(_bCtrl, 'b')),
                const SizedBox(width: 8),
                Expanded(child: _numField(_cCtrl, 'c')),
              ],
            ),
            const SizedBox(height: 14),
            _resultBox(p, result),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => widget.onAskAI(l.t(
                  'Реши подробно квадратное уравнение ${_aCtrl.text}x² + (${_bCtrl.text})x + (${_cCtrl.text}) = 0',
                  'Solve the quadratic equation ${_aCtrl.text}x² + (${_bCtrl.text})x + (${_cCtrl.text}) = 0 step by step',
                  kk: '${_aCtrl.text}x² + (${_bCtrl.text})x + (${_cCtrl.text}) = 0 квадрат теңдеуін егжей-тегжейлі шешіп бер',
                  uk: 'Розвʼяжи детально квадратне рівняння ${_aCtrl.text}x² + (${_bCtrl.text})x + (${_cCtrl.text}) = 0')),
              icon: const Icon(Icons.auto_awesome, size: 16),
              label: Text(l.t('Объяснить в ИИ-чате', 'Explain in AI Chat')),
            ),
          ],
        );

      case 1:
        final a = _parse(_linACtrl);
        final b = _parse(_linBCtrl);
        String result = l.t('Введите a и b', 'Enter a and b');
        if (a != null && b != null) {
          if (a == 0) {
            result = b == 0
                ? l.t('x — любое число', 'x can be any number')
                : l.t('Корней нет', 'No solution');
          } else {
            result = 'ax = −b → x = −(${_fmt(b)}) / ${_fmt(a)} = ${_fmt(-b / a)}';
          }
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('ax + b = 0',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: p.onBg)),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _numField(_linACtrl, 'a')),
                const SizedBox(width: 8),
                Expanded(child: _numField(_linBCtrl, 'b')),
              ],
            ),
            const SizedBox(height: 14),
            _resultBox(p, result),
          ],
        );

      case 2:
        final x = _parse(_pctXCtrl);
        final y = _parse(_pctYCtrl);
        String result = l.t('Введите значения', 'Enter values');
        if (x != null && y != null) {
          result =
              '$x% ${l.t('от', 'of')} $y = ${_fmt(y * x / 100)}\n'
              '$y − $x% = ${_fmt(y * (1 - x / 100))}\n'
              '$y + $x% = ${_fmt(y * (1 + x / 100))}';
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.t('Калькулятор процентов', 'Percentage Calculator'),
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: p.onBg)),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _numField(_pctXCtrl, l.t('Процент (%)', 'Percent (%)'))),
                const SizedBox(width: 8),
                Expanded(child: _numField(_pctYCtrl, l.t('Число', 'Number'))),
              ],
            ),
            const SizedBox(height: 14),
            _resultBox(p, result),
          ],
        );

      case 3:
        final a = _parse(_propACtrl);
        final b = _parse(_propBCtrl);
        final c = _parse(_propCCtrl);
        String result = l.t('Введите a, b, c', 'Enter a, b, c');
        if (a != null && b != null && c != null) {
          result = a == 0
              ? l.t('Деление на 0 невозможно (a ≠ 0)', 'Cannot divide by 0 (a ≠ 0)')
              : 'a / b = c / x  ⇒  x = (b · c) / a = ${_fmt((b * c) / a)}';
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.t('Пропорция: a : b = c : x', 'Proportion: a : b = c : x'),
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: p.onBg)),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _numField(_propACtrl, 'a')),
                const SizedBox(width: 8),
                Expanded(child: _numField(_propBCtrl, 'b')),
                const SizedBox(width: 8),
                Expanded(child: _numField(_propCCtrl, 'c')),
              ],
            ),
            const SizedBox(height: 14),
            _resultBox(p, result),
          ],
        );

      default:
        final nums = _avgCtrl.text
            .split(RegExp(r'[,;\s]+'))
            .map((e) => double.tryParse(e.trim()))
            .whereType<double>()
            .toList();
        String result = l.t('Введите оценки через запятую или пробел',
            'Enter grades separated by comma or space');
        if (nums.isNotEmpty) {
          final sum = nums.reduce((a, b) => a + b);
          final avg = sum / nums.length;
          result =
              '${l.t('Количество', 'Count')}: ${nums.length}\n'
              '${l.t('Сумма', 'Sum')}: ${_fmt(sum)}\n'
              '${l.t('Средний балл', 'Average')}: ${_fmt(avg)}';
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.t('Средний балл / среднее арифметическое', 'Average / Mean'),
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: p.onBg)),
            const SizedBox(height: 10),
            TextField(
              controller: _avgCtrl,
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                labelText: l.t('Числа / оценки', 'Numbers / grades'),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 14),
            _resultBox(p, result),
          ],
        );
    }
  }

  Widget _numField(TextEditingController ctrl, String label) {
    return TextField(
      controller: ctrl,
      keyboardType:
          const TextInputType.numberWithOptions(decimal: true, signed: true),
      decoration: InputDecoration(
        border: const OutlineInputBorder(),
        labelText: label,
        isDense: true,
      ),
      onChanged: (_) => setState(() {}),
    );
  }

  Widget _resultBox(ThemePalette p, String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.inset,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.borderSubtle),
      ),
      child: SelectableText(
        text,
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: 14,
          height: 1.5,
          color: p.onBg,
        ),
      ),
    );
  }

  Widget _buildFormulas(ThemePalette p, {required bool favoritesOnly}) {
    final l = widget.settings.l10n;
    final q = _search.toLowerCase().replaceAll('ё', 'е').trim();
    final filtered = kFormulas.where((f) {
      if (favoritesOnly && !widget.favoriteIds.contains(f.id)) return false;
      if (!favoritesOnly &&
          _subjectFilter != null &&
          f.subject != _subjectFilter) {
        return false;
      }
      if (q.isEmpty) return true;
      final hay = '${f.name} ${f.topic} ${f.plain} ${f.description} ${f.keywords}'
          .toLowerCase()
          .replaceAll('ё', 'е');
      return hay.contains(q);
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        TextField(
          decoration: InputDecoration(
            hintText: l.t('Поиск формул (например: дискриминант, Ом)...',
                'Search formulas (e.g., discriminant, Ohm)...'),
            prefixIcon: const Icon(Icons.search),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            isDense: true,
          ),
          onChanged: (v) => setState(() => _search = v),
        ),
        if (!favoritesOnly) ...[
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: Text(l.t('Все', 'All')),
                  selected: _subjectFilter == null,
                  onSelected: (_) => setState(() => _subjectFilter = null),
                ),
                const SizedBox(width: 6),
                for (final subj in FormulaSubject.values) ...[
                  ChoiceChip(
                    label: Text(_subjectLabel(subj, l)),
                    selected: _subjectFilter == subj,
                    onSelected: (_) => setState(() => _subjectFilter = subj),
                  ),
                  const SizedBox(width: 6),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 10),
        if (filtered.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                favoritesOnly
                    ? l.t(
                        'В избранном пока нет формул. Нажмите ★ на любой карточке.',
                        'No favorite formulas yet. Tap ★ on any card.')
                    : l.t('Ничего не найдено по запросу.',
                        'Nothing found for your query.'),
                style: TextStyle(color: p.muted),
              ),
            ),
          )
        else
          ...filtered.map((f) {
            final isFav = widget.favoriteIds.contains(f.id);
            final expanded = _expandedId == f.id;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassCard(
                settings: widget.settings.themeSettings,
                palette: p,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: p.accent.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${_subjectLabel(f.subject, l)} · ${f.topic}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: p.readableAccent),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: f.plain));
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                  content: Text(l.t('Формула скопирована',
                                      'Formula copied'))),
                            );
                          },
                          icon: Icon(Icons.copy, size: 18, color: p.muted),
                        ),
                        IconButton(
                          onPressed: () => widget.onToggleFavorite(f.id),
                          icon: Icon(
                            isFav ? Icons.star : Icons.star_border,
                            size: 20,
                            color: isFav ? const Color(0xFFF59E0B) : p.muted,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      f.name,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: p.onBg,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: p.inset,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: SelectableText(
                        f.plain,
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: p.readableAccent,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      f.description,
                      style: TextStyle(fontSize: 13, color: p.muted),
                    ),
                    if (expanded) ...[
                      const Divider(height: 20),
                      if (f.legend != null)
                        _infoLine(p, l.t('Обозначения', 'Variables'), f.legend!),
                      if (f.conditions != null)
                        _infoLine(p, l.t('Условия', 'Conditions'), f.conditions!),
                      if (f.example != null)
                        _infoLine(p, l.t('Пример', 'Example'), f.example!),
                      if (f.tip != null)
                        _infoLine(p, l.t('Важно', 'Note'), f.tip!),
                      const SizedBox(height: 6),
                      OutlinedButton.icon(
                        onPressed: () => widget.onAskAI(l.t(
                            'Объясни подробно формулу «${f.name}» (${f.plain}) и приведи ещё один пример задачи.',
                            'Explain the formula "${f.name}" (${f.plain}) in detail and give another example problem.',
                            kk: '«${f.name}» (${f.plain}) формуласын егжей-тегжейлі түсіндіріп, тағы бір есеп мысалын келтір.',
                            uk: 'Поясни детально формулу «${f.name}» (${f.plain}) та наведи ще один приклад задачі.')),
                        icon: const Icon(Icons.auto_awesome, size: 16),
                        label: Text(l.t('Спросить ИИ', 'Ask AI')),
                      ),
                    ],
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => setState(
                            () => _expandedId = expanded ? null : f.id),
                        child: Text(expanded
                            ? l.t('Свернуть', 'Collapse')
                            : l.t('Подробнее', 'Details')),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        if (!favoritesOnly) ...[
          const SizedBox(height: 12),
          Text(
            l.t('Справочные таблицы', 'Reference Tables'),
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.w700, color: p.onBg),
          ),
          const SizedBox(height: 8),
          ...kReferenceTables.map((tbl) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: ExpansionTile(
                  title: Text(tbl.title,
                      style: TextStyle(
                          fontWeight: FontWeight.w600, color: p.onBg)),
                  subtitle: Text(tbl.subtitle,
                      style: TextStyle(fontSize: 12, color: p.muted)),
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.all(12),
                      child: DataTable(
                        columns: tbl.headers
                            .map((h) => DataColumn(label: Text(h)))
                            .toList(),
                        rows: tbl.rows
                            .map((r) => DataRow(
                                cells: r.map((c) => DataCell(Text(c))).toList()))
                            .toList(),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ],
    );
  }

  String _subjectLabel(FormulaSubject s, AppL10n l) => switch (s) {
        FormulaSubject.algebra => l.t('Алгебра', 'Algebra'),
        FormulaSubject.geometry => l.t('Геометрия', 'Geometry'),
        FormulaSubject.physics => l.t('Физика', 'Physics'),
      };

  Widget _infoLine(ThemePalette p, String label, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: RichText(
        text: TextSpan(
          style: TextStyle(fontSize: 12.5, color: p.onBg, height: 1.4),
          children: [
            TextSpan(
                text: '$label: ',
                style: TextStyle(
                    fontWeight: FontWeight.w700, color: p.readableAccent)),
            TextSpan(text: text),
          ],
        ),
      ),
    );
  }
}
