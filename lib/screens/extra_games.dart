import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../logic/game_logic.dart';
import '../models/classflow_models.dart';
import '../services/storage_service.dart';
import '../theme/palettes.dart';
import '../utils/app_l10n.dart';
import '../utils/theme_helper.dart';
import '../widgets/glass_card.dart';
import '../widgets/pill_selector.dart';

// ======================= REACTION (SOLO + DUEL) =======================

enum _RPhase { idle, wait, go, result, early }

enum _DPhase { ready, wait, go, over }

class ReactionGameWidget extends StatefulWidget {
  final AppSettings settings;
  final StorageService storage;

  const ReactionGameWidget({
    super.key,
    required this.settings,
    required this.storage,
  });

  @override
  State<ReactionGameWidget> createState() => _ReactionGameWidgetState();
}

class _ReactionGameWidgetState extends State<ReactionGameWidget> {
  int _mode = 0; // 0: solo, 1: duel
  int _bestMs = 0;

  // Solo state
  _RPhase _phase = _RPhase.idle;
  Timer? _waitTimer;
  final Stopwatch _sw = Stopwatch();
  int _lastMs = 0;

  // Duel state
  _DPhase _duelPhase = _DPhase.ready;
  int _scoreA = 0;
  int _scoreB = 0;
  String _duelMsg = '';

  AppL10n get _l => widget.settings.l10n;

  @override
  void initState() {
    super.initState();
    _bestMs = widget.storage.loadReactionBest();
    _duelMsg = _l.t(
        'Нажмите «Старт». Когда загорится зелёный — жмите на свою половину!',
        'Tap "Start". When green lights up, tap your half!');
  }

  @override
  void dispose() {
    _waitTimer?.cancel();
    super.dispose();
  }

  void _startSoloWait() {
    _waitTimer?.cancel();
    setState(() => _phase = _RPhase.wait);
    final delayMs = 1400 + Random().nextInt(2800);
    _waitTimer = Timer(Duration(milliseconds: delayMs), () {
      if (!mounted || _phase != _RPhase.wait) return;
      _sw
        ..reset()
        ..start();
      setState(() => _phase = _RPhase.go);
    });
  }

  void _tapSolo() {
    switch (_phase) {
      case _RPhase.idle:
      case _RPhase.result:
      case _RPhase.early:
        _startSoloWait();
      case _RPhase.wait:
        _waitTimer?.cancel();
        setState(() => _phase = _RPhase.early);
      case _RPhase.go:
        _sw.stop();
        final ms = _sw.elapsedMilliseconds;
        setState(() {
          _lastMs = ms;
          _phase = _RPhase.result;
          if (_bestMs == 0 || ms < _bestMs) {
            _bestMs = ms;
            widget.storage.saveReactionBest(ms);
          }
        });
    }
  }

  void _startDuel() {
    _waitTimer?.cancel();
    setState(() {
      _duelPhase = _DPhase.wait;
      _duelMsg = _l.t('Ждите зелёный экран…', 'Wait for green…');
    });
    final delayMs = 1500 + Random().nextInt(3000);
    _waitTimer = Timer(Duration(milliseconds: delayMs), () {
      if (!mounted || _duelPhase != _DPhase.wait) return;
      setState(() {
        _duelPhase = _DPhase.go;
        _duelMsg = _l.t('ЖМИТЕ!', 'TAP!');
      });
    });
  }

  void _tapDuel(int player) {
    if (_duelPhase == _DPhase.wait) {
      _waitTimer?.cancel();
      setState(() {
        if (player == 0) {
          _scoreB++;
        } else {
          _scoreA++;
        }
        _duelMsg = _l.t(
            'Фальстарт у игрока ${player + 1}! Очко сопернику.',
            'False start by Player ${player + 1}! Point to opponent.',
            kk: '${player + 1}-ойыншыда фальстарт! Ұпай қарсыласқа.',
            uk: 'Фальстарт у гравця ${player + 1}! Очко супернику.');
        _duelPhase = _DPhase.over;
      });
    } else if (_duelPhase == _DPhase.go) {
      setState(() {
        if (player == 0) {
          _scoreA++;
        } else {
          _scoreB++;
        }
        _duelMsg = _l.t('Игрок ${player + 1} быстрее!',
            'Player ${player + 1} is faster!',
            kk: '${player + 1}-ойыншы жылдамырақ!',
            uk: 'Гравець ${player + 1} швидший!');
        _duelPhase = _DPhase.over;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = activePalette(widget.settings,
        platformBrightness: MediaQuery.platformBrightnessOf(context));
    final ts = widget.settings.themeSettings;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
      child: Column(
        children: [
          PillSelector<int>(
            items: [
              (0, _l.t('Один игрок', 'Solo')),
              (1, _l.t('Дуэль вдвоём', '2P Duel')),
            ],
            selected: _mode,
            settings: ts,
            palette: p,
            onSelect: (m) {
              _waitTimer?.cancel();
              setState(() {
                _mode = m;
                _phase = _RPhase.idle;
                _duelPhase = _DPhase.ready;
              });
            },
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _mode == 0 ? _buildSolo(p, ts) : _buildDuel(p, ts),
          ),
        ],
      ),
    );
  }

  Widget _buildSolo(ThemePalette p, dynamic ts) {
    final bg = switch (_phase) {
      _RPhase.wait => const Color(0xFFE5484D),
      _RPhase.go => const Color(0xFF22C55E),
      _ => p.accent,
    };
    final title = switch (_phase) {
      _RPhase.idle => _l.t('Нажмите, чтобы начать', 'Tap to start'),
      _RPhase.wait => _l.t('Ждите…', 'Wait…'),
      _RPhase.go => _l.t('ЖМИТЕ!', 'TAP!'),
      _RPhase.result => _l.t('$_lastMs мс', '$_lastMs ms',
          kk: '$_lastMs мс', uk: '$_lastMs мс'),
      _RPhase.early => _l.t('Слишком рано!', 'Too soon!'),
    };
    final sub = switch (_phase) {
      _RPhase.idle => _l.t('Когда экран станет зелёным, нажмите как можно быстрее',
          'When the screen turns green, tap as fast as you can'),
      _RPhase.wait => _l.t('Не нажимайте, пока экран не позеленеет',
          'Do not tap before the screen turns green'),
      _RPhase.go => '',
      _RPhase.result => _lastMs < 220
          ? _l.t('Молния! Нажмите, чтобы повторить', 'Lightning! Tap to retry')
          : _l.t('Отлично! Нажмите, чтобы повторить', 'Great! Tap to retry'),
      _RPhase.early => _l.t('Нажмите, чтобы попробовать снова',
          'Tap to try again'),
    };

    return ListView(
      children: [
        GestureDetector(
          onTap: _tapSolo,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            height: 270,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(24),
            ),
            alignment: Alignment.center,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                if (sub.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    sub,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: GlassCard(
                settings: widget.settings.themeSettings,
                palette: p,
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    Text(_l.t('Последний', 'Last'),
                        style: TextStyle(fontSize: 12, color: p.muted)),
                    Text(_lastMs > 0 ? _l.t('$_lastMs мс', '$_lastMs ms', kk: '$_lastMs мс', uk: '$_lastMs мс') : '—',
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: p.onBg)),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GlassCard(
                settings: widget.settings.themeSettings,
                palette: p,
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    Text(_l.t('Рекорд', 'Best'),
                        style: TextStyle(fontSize: 12, color: p.muted)),
                    Text(_bestMs > 0 ? _l.t('$_bestMs мс', '$_bestMs ms', kk: '$_bestMs мс', uk: '$_bestMs мс') : '—',
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: p.readableAccent)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDuel(ThemePalette p, dynamic ts) {
    final padColor = switch (_duelPhase) {
      _DPhase.wait => const Color(0xFFE5484D),
      _DPhase.go => const Color(0xFF22C55E),
      _ => p.surfaceHi,
    };
    final canStart =
        _duelPhase == _DPhase.ready || _duelPhase == _DPhase.over;

    return Column(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: () => _tapDuel(0),
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: padColor,
                borderRadius: BorderRadius.circular(20),
              ),
              alignment: Alignment.center,
              child: Transform.rotate(
                angle: pi,
                child: Text(
                  _l.t('Игрок 1: $_scoreA', 'Player 1: $_scoreA',
                      kk: '1-ойыншы: $_scoreA', uk: 'Гравець 1: $_scoreA'),
                  style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Colors.white),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            children: [
              Text(
                _duelMsg,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: p.muted),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  FilledButton(
                    onPressed: canStart ? _startDuel : null,
                    child: Text(_duelPhase == _DPhase.ready
                        ? _l.t('Старт', 'Start')
                        : _l.t('Ещё раунд', 'Next round')),
                  ),
                  OutlinedButton(
                    onPressed: canStart
                        ? () => setState(() {
                              _scoreA = 0;
                              _scoreB = 0;
                              _duelPhase = _DPhase.ready;
                              _duelMsg = _l.t(
                                  'Счёт сброшен. Нажмите «Старт».',
                                  'Score reset. Tap "Start".');
                            })
                        : null,
                    child: Text(_l.t('Сбросить', 'Reset')),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: GestureDetector(
            onTap: () => _tapDuel(1),
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: padColor,
                borderRadius: BorderRadius.circular(20),
              ),
              alignment: Alignment.center,
              child: Text(
                _l.t('Игрок 2: $_scoreB', 'Player 2: $_scoreB',
                    kk: '2-ойыншы: $_scoreB', uk: 'Гравець 2: $_scoreB'),
                style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Colors.white),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ======================= MEMORY =======================

class MemoryGameWidget extends StatefulWidget {
  final AppSettings settings;
  final StorageService storage;

  const MemoryGameWidget({
    super.key,
    required this.settings,
    required this.storage,
  });

  @override
  State<MemoryGameWidget> createState() => _MemoryGameWidgetState();
}

class _MemoryGameWidgetState extends State<MemoryGameWidget> {
  int _pairs = 8;
  late List<String> _deck;
  final Set<int> _revealed = {};
  final Set<int> _matched = {};
  int _moves = 0;
  int _seconds = 0;
  bool _locked = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _newGame();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _newGame() {
    _timer?.cancel();
    _deck = MemoryLogic.deck(_pairs);
    _revealed.clear();
    _matched.clear();
    _moves = 0;
    _seconds = 0;
    _locked = false;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _matched.length < _deck.length) {
        setState(() => _seconds++);
      }
    });
    setState(() {});
  }

  void _flip(int idx) {
    if (_locked || _matched.contains(idx) || _revealed.contains(idx)) return;
    setState(() => _revealed.add(idx));
    if (_revealed.length == 2) {
      _moves++;
      final list = _revealed.toList();
      if (_deck[list[0]] == _deck[list[1]]) {
        _matched.addAll(list);
        _revealed.clear();
        if (_matched.length == _deck.length) {
          _timer?.cancel();
          final best = widget.storage.loadMemoryBest(_pairs);
          if (best == 0 || _moves < best) {
            widget.storage.saveMemoryBest(_pairs, _moves);
          }
        }
        setState(() {});
      } else {
        _locked = true;
        Future.delayed(const Duration(milliseconds: 700), () {
          if (!mounted) return;
          setState(() {
            _revealed.clear();
            _locked = false;
          });
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = activePalette(widget.settings,
        platformBrightness: MediaQuery.platformBrightnessOf(context));
    final ts = widget.settings.themeSettings;
    final l = widget.settings.l10n;
    final best = widget.storage.loadMemoryBest(_pairs);
    final finished = _matched.length == _deck.length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        PillSelector<int>(
          items: [
            (6, l.t('12 карт', '12 cards')),
            (8, l.t('16 карт', '16 cards')),
            (10, l.t('20 карт', '20 cards')),
          ],
          selected: _pairs,
          settings: ts,
          palette: p,
          onSelect: (v) {
            _pairs = v;
            _newGame();
          },
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _stat(p, l.t('Ходы', 'Moves'), '$_moves'),
            const SizedBox(width: 8),
            _stat(p, l.t('Время', 'Time'), l.t('$_secondsс', '${_seconds}s',
                kk: '$_secondsс', uk: '$_secondsс')),
            const SizedBox(width: 8),
            _stat(p, l.t('Рекорд', 'Best'), best > 0 ? '$best' : '—'),
          ],
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
          ),
          itemCount: _deck.length,
          itemBuilder: (_, idx) {
            final isMatched = _matched.contains(idx);
            final faceUp = _revealed.contains(idx) || isMatched;
            return GestureDetector(
              onTap: () => _flip(idx),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: !faceUp
                      ? p.accent
                      : isMatched
                          ? const Color(0xFF22C55E).withValues(alpha: 0.35)
                          : p.surfaceHi,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.borderSubtle),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    faceUp ? _deck[idx] : '?',
                    style: TextStyle(
                      fontSize: faceUp ? 28 : 22,
                      fontWeight: FontWeight.w800,
                      color: faceUp ? p.onBg : p.accentFg,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        if (finished) ...[
          const SizedBox(height: 12),
          GlassCard(
            settings: ts,
            palette: p,
            padding: const EdgeInsets.all(14),
            child: Text(
              l.t('Победа! $_moves ходов за $_seconds с.',
                  'You win! $_moves moves in ${_seconds}s.',
                  kk: 'Жеңіс! $_seconds секундта $_moves жүріс.',
                  uk: 'Перемога! $_moves ходів за $_seconds с.'),
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w700, color: p.onBg),
            ),
          ),
        ],
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _newGame,
          icon: const Icon(Icons.refresh),
          label: Text(l.t('Заново', 'Restart')),
        ),
      ],
    );
  }

  Widget _stat(ThemePalette p, String label, String val) {
    return Expanded(
      child: GlassCard(
        settings: widget.settings.themeSettings,
        palette: p,
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          children: [
            Text(label, style: TextStyle(fontSize: 11, color: p.muted)),
            Text(val,
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w700, color: p.onBg)),
          ],
        ),
      ),
    );
  }
}

// ======================= QUICK MATH =======================

class MathGameWidget extends StatefulWidget {
  final AppSettings settings;
  final StorageService storage;

  const MathGameWidget({
    super.key,
    required this.settings,
    required this.storage,
  });

  @override
  State<MathGameWidget> createState() => _MathGameWidgetState();
}

class _MathGameWidgetState extends State<MathGameWidget> {
  static const int _roundMs = 30000;
  int _phase = 0; // 0: idle, 1: run, 2: over
  int _timeLeft = _roundMs;
  int _score = 0;
  int _streak = 0;
  int _best = 0;
  late MathProblem _problem;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _best = widget.storage.loadMathBest();
    _problem = MathLogic.generate(0);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _start() {
    _timer?.cancel();
    setState(() {
      _score = 0;
      _streak = 0;
      _timeLeft = _roundMs;
      _problem = MathLogic.generate(0);
      _phase = 1;
    });
    _timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (!mounted) return;
      if (_timeLeft <= 100) {
        _timer?.cancel();
        if (_score > _best) {
          _best = _score;
          widget.storage.saveMathBest(_score);
        }
        setState(() {
          _timeLeft = 0;
          _phase = 2;
        });
      } else {
        setState(() => _timeLeft -= 100);
      }
    });
  }

  void _answer(int idx) {
    if (_phase != 1) return;
    setState(() {
      if (idx == _problem.correctIndex) {
        _score++;
        _streak++;
      } else {
        _streak = 0;
        _timeLeft = (_timeLeft - 1000).clamp(0, _roundMs);
      }
      _problem = MathLogic.generate(_score ~/ 4);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = activePalette(widget.settings,
        platformBrightness: MediaQuery.platformBrightnessOf(context));
    final ts = widget.settings.themeSettings;
    final l = widget.settings.l10n;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: (_timeLeft / _roundMs).clamp(0.0, 1.0),
            minHeight: 8,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _box(p, ts, l.t('Очки', 'Score'), '$_score'),
            const SizedBox(width: 8),
            _box(p, ts, l.t('Серия', 'Streak'), '$_streak'),
            const SizedBox(width: 8),
            _box(p, ts, l.t('Рекорд', 'Best'), _best > 0 ? '$_best' : '—'),
          ],
        ),
        const SizedBox(height: 14),
        if (_phase == 0)
          GlassCard(
            settings: ts,
            palette: p,
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Text(l.t('30 секунд', '30 seconds'),
                    style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: p.onBg)),
                const SizedBox(height: 6),
                Text(
                  l.t(
                      'Решайте примеры и выбирайте ответ. Ошибка отнимает 1 секунду.',
                      'Solve problems and pick the answer. Wrong answer costs 1 second.'),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13.5, color: p.muted),
                ),
                const SizedBox(height: 16),
                FilledButton(
                    onPressed: _start, child: Text(l.t('Старт', 'Start'))),
              ],
            ),
          )
        else if (_phase == 1) ...[
          GlassCard(
            settings: ts,
            palette: p,
            padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 16),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  _problem.text,
                  style: TextStyle(
                      fontSize: 42,
                      fontWeight: FontWeight.w800,
                      color: p.onBg),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 2.1,
            ),
            itemCount: _problem.options.length,
            itemBuilder: (_, idx) {
              return GlassCard(
                settings: ts,
                palette: p,
                onTap: () => _answer(idx),
                padding: const EdgeInsets.all(8),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${_problem.options[idx]}',
                      style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          color: p.onBg),
                    ),
                  ),
                ),
              );
            },
          ),
        ] else
          GlassCard(
            settings: ts,
            palette: p,
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Text(l.t('Время вышло!', 'Time is up!'),
                    style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: p.onBg)),
                const SizedBox(height: 6),
                Text(l.t('Результат: $_score', 'Score: $_score',
                    kk: 'Нәтиже: $_score', uk: 'Результат: $_score'),
                    style: TextStyle(fontSize: 17, color: p.readableAccent)),
                const SizedBox(height: 16),
                FilledButton(
                    onPressed: _start,
                    child: Text(l.t('Ещё раз', 'Play again'))),
              ],
            ),
          ),
      ],
    );
  }

  Widget _box(ThemePalette p, dynamic ts, String label, String val) {
    return Expanded(
      child: GlassCard(
        settings: widget.settings.themeSettings,
        palette: p,
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          children: [
            Text(label, style: TextStyle(fontSize: 11, color: p.muted)),
            Text(val,
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w700, color: p.onBg)),
          ],
        ),
      ),
    );
  }
}

// ======================= TIC-TAC-TOE =======================

class TicTacToeGameWidget extends StatefulWidget {
  final AppSettings settings;
  final StorageService storage;

  const TicTacToeGameWidget({
    super.key,
    required this.settings,
    required this.storage,
  });

  @override
  State<TicTacToeGameWidget> createState() => _TicTacToeGameWidgetState();
}

class _TicTacToeGameWidgetState extends State<TicTacToeGameWidget> {
  bool _vsCpu = true;
  List<Mark?> _board = List.filled(9, null);
  Mark _turn = Mark.x;
  bool _cpuThinking = false;
  int _cpuWins = 0;

  @override
  void initState() {
    super.initState();
    _cpuWins = widget.storage.loadTttWins();
  }

  void _reset() {
    setState(() {
      _board = List.filled(9, null);
      _turn = Mark.x;
      _cpuThinking = false;
    });
  }

  void _tap(int idx) {
    if (_cpuThinking || _board[idx] != null) return;
    final res = Ttt.evaluate(_board);
    if (res.winner != null || res.full) return;

    setState(() {
      _board[idx] = _turn;
      _turn = _turn.other;
    });

    final after = Ttt.evaluate(_board);
    if (after.winner == Mark.x && _vsCpu) {
      _cpuWins++;
      widget.storage.saveTttWins(_cpuWins);
      return;
    }
    if (after.winner != null || after.full) return;

    if (_vsCpu && _turn == Mark.o) {
      setState(() => _cpuThinking = true);
      Future.delayed(const Duration(milliseconds: 260), () {
        if (!mounted) return;
        final move = Ttt.bestMove(_board, Mark.o);
        if (move >= 0) {
          _board[move] = Mark.o;
          _turn = Mark.x;
        }
        setState(() => _cpuThinking = false);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = activePalette(widget.settings,
        platformBrightness: MediaQuery.platformBrightnessOf(context));
    final ts = widget.settings.themeSettings;
    final l = widget.settings.l10n;
    final res = Ttt.evaluate(_board);

    final status = res.winner != null
        ? l.t('Победили ${res.winner!.label}!', '${res.winner!.label} wins!',
            kk: '${res.winner!.label} жеңді!',
            uk: 'Перемогли ${res.winner!.label}!')
        : res.full
            ? l.t('Ничья!', 'Draw!')
            : _cpuThinking
                ? l.t('Компьютер думает…', 'AI is thinking…')
                : l.t('Ход: ${_turn.label}', 'Turn: ${_turn.label}',
                    kk: 'Жүріс: ${_turn.label}',
                    uk: 'Хід: ${_turn.label}');

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        PillSelector<bool>(
          items: [
            (true, l.t('Против ИИ', 'vs AI')),
            (false, l.t('Вдвоём', '2 Players')),
          ],
          selected: _vsCpu,
          settings: ts,
          palette: p,
          onSelect: (v) {
            _vsCpu = v;
            _reset();
          },
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(status,
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w700, color: p.onBg)),
            Text(l.t('Побед над ИИ: $_cpuWins', 'Wins vs AI: $_cpuWins',
                kk: 'ЖИ-ді жеңу: $_cpuWins', uk: 'Перемог над ШІ: $_cpuWins'),
                style: TextStyle(fontSize: 12.5, color: p.muted)),
          ],
        ),
        const SizedBox(height: 12),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: AspectRatio(
              aspectRatio: 1,
              child: GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                ),
                itemCount: 9,
                itemBuilder: (_, idx) {
                  final m = _board[idx];
                  final winCell = res.line?.contains(idx) ?? false;
                  return GestureDetector(
                    onTap: () => _tap(idx),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: winCell
                            ? p.accent.withValues(alpha: 0.28)
                            : p.surface.withValues(alpha: ts.cardAlpha),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: winCell ? p.accent : p.borderSubtle),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          m?.label ?? '',
                          style: TextStyle(
                            fontSize: 42,
                            fontWeight: FontWeight.w800,
                            color: m == Mark.x ? p.readableAccent : p.breakA,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: _reset,
          icon: const Icon(Icons.refresh),
          label: Text(l.t('Новая партия', 'New game')),
        ),
      ],
    );
  }
}
