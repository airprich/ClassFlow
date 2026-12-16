import 'package:flutter/material.dart';
import '../models/classflow_models.dart';

class BossModeOverlay extends StatefulWidget {
  final BossContentType defaultContent;
  final String customTitle;
  final String customText;
  final VoidCallback onClose;

  const BossModeOverlay({
    super.key,
    required this.defaultContent,
    required this.customTitle,
    required this.customText,
    required this.onClose,
  });

  @override
  State<BossModeOverlay> createState() => _BossModeOverlayState();
}

class _BossModeOverlayState extends State<BossModeOverlay> {
  late BossContentType _subject;

  @override
  void initState() {
    super.initState();
    _subject = widget.defaultContent;
  }

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFFF7F7F5);
    const border = Color(0xFFDCDCD8);
    const textMain = Color(0xFF1D1E20);
    const textMuted = Color(0xFF5F6368);

    final tabs = [
      (BossContentType.history, 'История'),
      (BossContentType.physics, 'Физика'),
      (BossContentType.english, 'English'),
      (BossContentType.custom, 'Конспект'),
    ];

    return Material(
      color: bg,
      child: SafeArea(
        child: Column(
          children: [
            Container(
              height: 52,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: const BoxDecoration(
                color: bg,
                border: Border(bottom: BorderSide(color: border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFEFEA),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: tabs.map((t) {
                            final active = _subject == t.$1;
                            return GestureDetector(
                              onTap: () => setState(() => _subject = t.$1),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: active ? Colors.white : Colors.transparent,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  t.$2,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: active ? textMain : textMuted,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: widget.onClose,
                    tooltip: 'Вернуться в приложение',
                    icon: const Icon(Icons.visibility, color: textMuted, size: 20),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: _buildBody(textMain, textMuted, border),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(Color textMain, Color textMuted, Color border) {
    switch (_subject) {
      case BossContentType.history:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('§ 14. Новая история · Раздел III',
                style: TextStyle(fontSize: 12, color: textMuted)),
            const SizedBox(height: 4),
            Text(
              'Социально-экономическое развитие ведущих европейских государств во второй половине XIX века',
              style: TextStyle(
                  fontSize: 20, fontWeight: FontWeight.bold, color: textMain),
            ),
            Divider(color: border, height: 24),
            Text('1. Основные тенденции промышленного переворота',
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.bold, color: textMain)),
            const SizedBox(height: 8),
            Text(
              'Во второй половине XIX столетия в экономике передовых стран Европы и Северной Америки завершился переход от мануфактурного производства к крупной машинной индустрии. Решающую роль сыграли внедрение мартеновского и бессемеровского способов выплавки стали, расширение сети железных дорог и концентрация банковского капитала.',
              style: TextStyle(fontSize: 14, height: 1.6, color: textMain),
            ),
            const SizedBox(height: 10),
            Text(
              'Ускорение урбанизации привело к значительному росту численности городского населения и формированию массового наёмного труда. В 1860–1880-х годах начали складываться первые монополистические объединения — картели, синдикаты и тресты.',
              style: TextStyle(fontSize: 14, height: 1.6, color: textMain),
            ),
            const SizedBox(height: 18),
            Text('2. Хронологическая таблица ключевых событий',
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.bold, color: textMain)),
            const SizedBox(height: 8),
            _tableBox(border, [
              ['1861', 'Отмена крепостного права в Российской империи; начало Великих реформ.'],
              ['1871', 'Провозглашение Германской империи в Версале.'],
              ['1873', 'Начало мирового экономического кризиса («Долгая депрессия»).'],
              ['1882', 'Заключение Тройственного союза (Германия, Австро-Венгрия, Италия).'],
            ]),
          ],
        );

      case BossContentType.physics:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('§ 28. Молекулярная физика и термодинамика',
                style: TextStyle(fontSize: 12, color: textMuted)),
            const SizedBox(height: 4),
            Text(
              'Основы молекулярно-кинетической теории и первый закон термодинамики',
              style: TextStyle(
                  fontSize: 20, fontWeight: FontWeight.bold, color: textMain),
            ),
            Divider(color: border, height: 24),
            Text('1. Основные положения МКТ и уравнение состояния',
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.bold, color: textMain)),
            const SizedBox(height: 8),
            Text(
              'Все макроскопические тела состоят из частиц, находящихся в непрерывном хаотическом тепловом движении. Средняя кинетическая энергия молекул идеального газа прямо пропорциональна абсолютной температуре.',
              style: TextStyle(fontSize: 14, height: 1.6, color: textMain),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: border),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'E_k = (3/2) · k · T,   k = 1.38 · 10⁻²³ Дж/К\n'
                'p = (1/3) · m₀ · n · v² = n · k · T\n'
                'p · V = (m / M) · R · T   (Менделеев — Клапейрон)\n'
                'Q = ΔU + A   (Первый закон термодинамики)',
                style: TextStyle(fontFamily: 'monospace', fontSize: 12.5, height: 1.6, color: textMain),
              ),
            ),
          ],
        );

      case BossContentType.english:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Unit 6 · Grammar Reference & Reading Practice',
                style: TextStyle(fontSize: 12, color: textMuted)),
            const SizedBox(height: 4),
            Text(
              'Present Perfect Simple vs. Past Simple',
              style: TextStyle(
                  fontSize: 20, fontWeight: FontWeight.bold, color: textMain),
            ),
            Divider(color: border, height: 24),
            Text(
              'We use Present Perfect Simple (have/has + V3) for actions with a clear result in the present or unfinished time periods (today, this week, already, yet).\n\n'
              'We use Past Simple (V2 / -ed) for completed actions at a definite time in the past (yesterday, in 2019, two days ago).',
              style: TextStyle(fontSize: 14, height: 1.6, color: textMain),
            ),
            const SizedBox(height: 16),
            _tableBox(border, [
              ['arise — arose — arisen', 'возникать'],
              ['choose — chose — chosen', 'выбирать'],
              ['forbid — forbade — forbidden', 'запрещать'],
              ['lead — led — led', 'вести'],
              ['withdraw — withdrew — withdrawn', 'отзывать'],
            ]),
          ],
        );

      case BossContentType.custom:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Учебные материалы · Личный конспект',
                style: TextStyle(fontSize: 12, color: textMuted)),
            const SizedBox(height: 4),
            Text(
              widget.customTitle.trim().isEmpty
                  ? 'Конспект по предмету'
                  : widget.customTitle.trim(),
              style: TextStyle(
                  fontSize: 20, fontWeight: FontWeight.bold, color: textMain),
            ),
            Divider(color: border, height: 24),
            Text(
              widget.customText.trim().isEmpty
                  ? 'Задайте текст конспекта в разделе Настройки → Кнопка босса.'
                  : widget.customText.trim(),
              style: TextStyle(fontSize: 14, height: 1.6, color: textMain),
            ),
          ],
        );
    }
  }

  Widget _tableBox(Color border, List<List<String>> rows) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        children: rows.map((r) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: border.withOpacity(0.5))),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 110,
                  child: Text(
                    r[0],
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1D1E20),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    r[1],
                    style: const TextStyle(fontSize: 12.5, color: Color(0xFF1D1E20)),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}
