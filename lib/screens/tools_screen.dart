import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/formulas_data.dart';
import '../data/tables_data.dart';
import '../models/classflow_models.dart';
import '../utils/theme_helper.dart';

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
  Widget build(BuildContext context) {
    final p = ClassFlowPalette.fromSettings(widget.settings);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              _sectionBtn(p, 'Решатель', 0),
              const SizedBox(width: 6),
              _sectionBtn(p, 'Формулы', 1),
              const SizedBox(width: 6),
              _sectionBtn(p, 'Избранное (${widget.favoriteIds.length})', 2),
            ],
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

  Widget _sectionBtn(ClassFlowPalette p, String title, int idx) {
    final active = _section == idx;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _section = idx),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? p.accent : p.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: active ? p.accent : p.border),
          ),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: active ? p.accentFg : p.textPrimary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSolver(ClassFlowPalette p) {
    final pad = cardPaddingFromSettings(widget.settings);
    final modes = [
      'Квадратное',
      'Линейное',
      'Проценты',
      'Пропорция',
      'Среднее',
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
        Card(
          child: Padding(
            padding: EdgeInsets.all(pad),
            child: _buildSolverBody(p),
          ),
        ),
      ],
    );
  }

  Widget _buildSolverBody(ClassFlowPalette p) {
    switch (_solverMode) {
      case 0:
        final a = _parse(_aCtrl);
        final b = _parse(_bCtrl);
        final c = _parse(_cCtrl);
        String result = 'Введите числа a, b и c';
        if (a != null && b != null && c != null) {
          if (a == 0) {
            result = b == 0
                ? 'При a = 0 и b = 0 уравнение не зависит от x.'
                : 'Линейное уравнение: x = ${_fmt(-c / b)}';
          } else {
            final d = b * b - 4 * a * c;
            if (d < 0) {
              result = 'D = ${_fmt(d)} < 0\nДействительных корней нет.';
            } else if (d == 0) {
              final x = -b / (2 * a);
              result = 'D = 0\nОдин корень: x = ${_fmt(x)}';
            } else {
              final sq = math.sqrt(d);
              final x1 = (-b - sq) / (2 * a);
              final x2 = (-b + sq) / (2 * a);
              result =
                  'D = ${_fmt(d)} (√D = ${_fmt(sq)})\nx₁ = ${_fmt(x1)}\nx₂ = ${_fmt(x2)}\n'
                  'Виета: x₁+x₂ = ${_fmt(-b / a)}, x₁·x₂ = ${_fmt(c / a)}';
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
                    color: p.textPrimary)),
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
              onPressed: () => widget.onAskAI(
                  'Реши подробно квадратное уравнение ${_aCtrl.text}x² + (${_bCtrl.text})x + (${_cCtrl.text}) = 0'),
              icon: const Icon(Icons.auto_awesome, size: 16),
              label: const Text('Объяснить в ИИ-чате'),
            ),
          ],
        );

      case 1:
        final a = _parse(_linACtrl);
        final b = _parse(_linBCtrl);
        String result = 'Введите a и b';
        if (a != null && b != null) {
          if (a == 0) {
            result = b == 0 ? 'x — любое число' : 'Корней нет';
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
                    color: p.textPrimary)),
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
        String result = 'Введите значения';
        if (x != null && y != null) {
          result =
              '$x% от $y = ${_fmt(y * x / 100)}\n'
              '$y − $x% = ${_fmt(y * (1 - x / 100))}\n'
              '$y + $x% = ${_fmt(y * (1 + x / 100))}';
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Калькулятор процентов',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary)),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _numField(_pctXCtrl, 'Процент (%)')),
                const SizedBox(width: 8),
                Expanded(child: _numField(_pctYCtrl, 'Число')),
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
        String result = 'Введите a, b, c';
        if (a != null && b != null && c != null) {
          result = a == 0
              ? 'Деление на 0 невозможно (a ≠ 0)'
              : 'a / b = c / x  ⇒  x = (b · c) / a = ${_fmt((b * c) / a)}';
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Пропорция: a : b = c : x',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary)),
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
        String result = 'Введите оценки через запятую или пробел';
        if (nums.isNotEmpty) {
          final sum = nums.reduce((a, b) => a + b);
          final avg = sum / nums.length;
          result =
              'Количество: ${nums.length}\nСумма: ${_fmt(sum)}\nСредний балл: ${_fmt(avg)}';
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Средний балл / среднее арифметическое',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary)),
            const SizedBox(height: 10),
            TextField(
              controller: _avgCtrl,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: 'Числа / оценки',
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

  Widget _resultBox(ClassFlowPalette p, String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.border),
      ),
      child: SelectableText(
        text,
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: 14,
          height: 1.5,
          color: p.textPrimary,
        ),
      ),
    );
  }

  Widget _buildFormulas(ClassFlowPalette p, {required bool favoritesOnly}) {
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
            hintText: 'Поиск формул (например: дискриминант, Ом)...',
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
                  label: const Text('Все'),
                  selected: _subjectFilter == null,
                  onSelected: (_) => setState(() => _subjectFilter = null),
                ),
                const SizedBox(width: 6),
                for (final subj in FormulaSubject.values) ...[
                  ChoiceChip(
                    label: Text(subj.label),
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
                    ? 'В избранном пока нет формул. Нажмите ★ на любой карточке.'
                    : 'Ничего не найдено по запросу.',
                style: TextStyle(color: p.textSecondary),
              ),
            ),
          )
        else
          ...filtered.map((f) {
            final isFav = widget.favoriteIds.contains(f.id);
            final expanded = _expandedId == f.id;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: p.accent.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${f.subject.label} · ${f.topic}',
                              style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: p.accent),
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: f.plain));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text('Формула скопирована')),
                              );
                            },
                            icon: Icon(Icons.copy,
                                size: 18, color: p.textSecondary),
                          ),
                          IconButton(
                            onPressed: () => widget.onToggleFavorite(f.id),
                            icon: Icon(
                              isFav ? Icons.star : Icons.star_border,
                              size: 20,
                              color: isFav ? const Color(0xFFF59E0B) : p.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        f.name,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: p.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: p.surfaceElevated,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: SelectableText(
                          f.plain,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: p.accent,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        f.description,
                        style: TextStyle(fontSize: 13, color: p.textSecondary),
                      ),
                      if (expanded) ...[
                        const Divider(height: 20),
                        if (f.legend != null)
                          _infoLine(p, 'Обозначения', f.legend!),
                        if (f.conditions != null)
                          _infoLine(p, 'Условия', f.conditions!),
                        if (f.example != null)
                          _infoLine(p, 'Пример', f.example!),
                        if (f.tip != null) _infoLine(p, 'Важно', f.tip!),
                        const SizedBox(height: 6),
                        OutlinedButton.icon(
                          onPressed: () => widget.onAskAI(
                              'Объясни подробно формулу «${f.name}» (${f.plain}) и приведи ещё один пример задачи.'),
                          icon: const Icon(Icons.auto_awesome, size: 16),
                          label: const Text('Спросить ИИ'),
                        ),
                      ],
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => setState(() =>
                              _expandedId = expanded ? null : f.id),
                          child: Text(expanded ? 'Свернуть' : 'Подробнее'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        if (!favoritesOnly) ...[
          const SizedBox(height: 12),
          Text(
            'Справочные таблицы',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: p.textPrimary),
          ),
          const SizedBox(height: 8),
          ...kReferenceTables.map((tbl) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: ExpansionTile(
                  title: Text(tbl.title,
                      style: TextStyle(
                          fontWeight: FontWeight.w600, color: p.textPrimary)),
                  subtitle: Text(tbl.subtitle,
                      style: TextStyle(fontSize: 12, color: p.textSecondary)),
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

  Widget _infoLine(ClassFlowPalette p, String label, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: RichText(
        text: TextSpan(
          style: TextStyle(fontSize: 12.5, color: p.textPrimary, height: 1.4),
          children: [
            TextSpan(
                text: '$label: ',
                style: TextStyle(fontWeight: FontWeight.w700, color: p.accent)),
            TextSpan(text: text),
          ],
        ),
      ),
    );
  }
}
