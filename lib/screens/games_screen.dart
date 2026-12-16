import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import '../models/classflow_models.dart';
import '../services/storage_service.dart';
import '../theme/palettes.dart';
import '../utils/app_l10n.dart';
import '../utils/theme_helper.dart';
import '../widgets/glass_card.dart';
import '../widgets/pill_selector.dart';
import 'extra_games.dart';

class GamesScreen extends StatefulWidget {
  final AppSettings settings;
  final StorageService storage;

  const GamesScreen({
    super.key,
    required this.settings,
    required this.storage,
  });

  @override
  State<GamesScreen> createState() => _GamesScreenState();
}

class _GamesScreenState extends State<GamesScreen> {
  int? _activeGame; // null = hub, 0..5 = game

  @override
  Widget build(BuildContext context) {
    final p = activePalette(widget.settings,
        platformBrightness: MediaQuery.platformBrightnessOf(context));
    final ts = widget.settings.themeSettings;
    final l = widget.settings.l10n;

    if (_activeGame != null) {
      final titles = [
        '2048',
        l.t('Сапёр', 'Minesweeper'),
        l.t('Реакция', 'Reaction'),
        l.t('Память', 'Memory'),
        l.t('Быстрый счёт', 'Quick Math'),
        l.t('Крестики-нолики', 'Tic-Tac-Toe'),
      ];
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 16, 4),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => setState(() => _activeGame = null),
                  icon: Icon(Icons.arrow_back_rounded, color: p.onBg),
                ),
                Expanded(
                  child: Text(
                    titles[_activeGame!],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: p.onBg,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: switch (_activeGame!) {
              0 => _Game2048Widget(
                  settings: widget.settings, storage: widget.storage),
              1 => _GameMinesweeperWidget(
                  settings: widget.settings, storage: widget.storage),
              2 => ReactionGameWidget(
                  settings: widget.settings, storage: widget.storage),
              3 => MemoryGameWidget(
                  settings: widget.settings, storage: widget.storage),
              4 => MathGameWidget(
                  settings: widget.settings, storage: widget.storage),
              _ => TicTacToeGameWidget(
                  settings: widget.settings, storage: widget.storage),
            },
          ),
        ],
      );
    }

    final best2048 = widget.storage.load2048Best();
    final bestReact = widget.storage.loadReactionBest();
    final bestMath = widget.storage.loadMathBest();
    final tttWins = widget.storage.loadTttWins();

    final games = [
      (
        '🧩',
        '2048',
        l.t('Собирай плитки до 2048', 'Merge tiles to 2048'),
        best2048 > 0 ? l.t('Рекорд: $best2048', 'Best: $best2048', kk: 'Рекорд: $best2048', uk: 'Рекорд: $best2048') : l.t('Офлайн', 'Offline')
      ),
      (
        '💣',
        l.t('Сапёр', 'Minesweeper'),
        l.t('9×9 и 12×12 без спешки', '9×9 and 12×12 classic'),
        l.t('Классика', 'Classic')
      ),
      (
        '⚡',
        l.t('Реакция', 'Reaction'),
        l.t('Соло и дуэль вдвоём', 'Solo & 2-player duel'),
        bestReact > 0 ? l.t('Рекорд: $bestReact мс', 'Best: $bestReact ms', kk: 'Рекорд: $bestReact мс', uk: 'Рекорд: $bestReact мс') : l.t('1 или 2 игрока', '1 or 2 players')
      ),
      (
        '🧠',
        l.t('Память', 'Memory'),
        l.t('Найди все пары карточек', 'Find all matching pairs'),
        l.t('12 / 16 / 20 карт', '12 / 16 / 20 cards')
      ),
      (
        '➕',
        l.t('Быстрый счёт', 'Quick Math'),
        l.t('Примеры за 30 секунд', '30-second math sprint'),
        bestMath > 0 ? l.t('Рекорд: $bestMath', 'Best: $bestMath', kk: 'Рекорд: $bestMath', uk: 'Рекорд: $bestMath') : l.t('На скорость', 'Speed run')
      ),
      (
        '❌',
        l.t('Крестики-нолики', 'Tic-Tac-Toe'),
        l.t('Против ИИ или вдвоём', 'vs AI or 2 players'),
        l.t('Побед: $tttWins', 'Wins: $tttWins', kk: 'Жеңіс: $tttWins', uk: 'Перемог: $tttWins')
      ),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Text(
          l.t('Игры на перемене', 'Break Games'),
          style: TextStyle(
              fontSize: 19, fontWeight: FontWeight.w700, color: p.onBg),
        ),
        const SizedBox(height: 2),
        Text(
          l.t('6 офлайн-игр · Рекорды сохраняются автоматически',
              '6 offline games · High scores saved automatically'),
          style: TextStyle(fontSize: 12.5, color: p.muted),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.15,
          ),
          itemCount: games.length,
          itemBuilder: (_, idx) {
            final g = games[idx];
            return GlassCard(
              settings: ts,
              palette: p,
              padding: const EdgeInsets.all(14),
              onTap: () => setState(() => _activeGame = idx),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(g.$1, style: const TextStyle(fontSize: 26)),
                  const Spacer(),
                  Text(
                    g.$2,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: p.onBg),
                  ),
                  Text(
                    g.$3,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.5, color: p.muted),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    g.$4,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: p.readableAccent),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

// ======================= 2048 =======================

class _Game2048Widget extends StatefulWidget {
  final AppSettings settings;
  final StorageService storage;

  const _Game2048Widget({required this.settings, required this.storage});

  @override
  State<_Game2048Widget> createState() => _Game2048WidgetState();
}

class _Game2048WidgetState extends State<_Game2048Widget> {
  final _rng = Random();
  List<List<int>> _grid = List.generate(4, (_) => List.filled(4, 0));
  List<List<int>>? _prevGrid;
  int _score = 0;
  int _prevScore = 0;
  int _best = 0;
  bool _won = false;
  bool _keepPlaying = false;
  bool _gameOver = false;
  Offset? _dragStart;

  @override
  void initState() {
    super.initState();
    _best = widget.storage.load2048Best();
    _loadSavedOrNew();
  }

  void _loadSavedOrNew() {
    final raw = widget.storage.load2048State();
    if (raw != null) {
      try {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        final rows = (data['grid'] as List<dynamic>)
            .map((r) => (r as List<dynamic>).map((v) => v as int).toList())
            .toList();
        if (rows.length == 4) {
          _grid = rows;
          _score = (data['score'] as num?)?.toInt() ?? 0;
          _won = data['won'] as bool? ?? false;
          _keepPlaying = data['keepPlaying'] as bool? ?? false;
          _gameOver = _checkGameOver(_grid);
          return;
        }
      } catch (_) {}
    }
    _newGame();
  }

  void _saveState() {
    widget.storage.save2048State(jsonEncode({
      'grid': _grid,
      'score': _score,
      'won': _won,
      'keepPlaying': _keepPlaying,
    }));
  }

  void _newGame() {
    final g = List.generate(4, (_) => List.filled(4, 0));
    _addRandomTile(g);
    _addRandomTile(g);
    setState(() {
      _grid = g;
      _prevGrid = null;
      _score = 0;
      _prevScore = 0;
      _won = false;
      _keepPlaying = false;
      _gameOver = false;
    });
    _saveState();
  }

  void _addRandomTile(List<List<int>> g) {
    final empty = <(int, int)>[];
    for (var r = 0; r < 4; r++) {
      for (var c = 0; c < 4; c++) {
        if (g[r][c] == 0) empty.add((r, c));
      }
    }
    if (empty.isEmpty) return;
    final pick = empty[_rng.nextInt(empty.length)];
    g[pick.$1][pick.$2] = _rng.nextDouble() < 0.9 ? 2 : 4;
  }

  bool _checkGameOver(List<List<int>> g) {
    for (var r = 0; r < 4; r++) {
      for (var c = 0; c < 4; c++) {
        if (g[r][c] == 0) return false;
        if (r < 3 && g[r][c] == g[r + 1][c]) return false;
        if (c < 3 && g[r][c] == g[r][c + 1]) return false;
      }
    }
    return true;
  }

  List<int> _slideRowLeft(List<int> row, List<int> gained) {
    final nums = row.where((v) => v != 0).toList();
    final res = <int>[];
    var i = 0;
    while (i < nums.length) {
      if (i + 1 < nums.length && nums[i] == nums[i + 1]) {
        final merged = nums[i] * 2;
        res.add(merged);
        gained[0] += merged;
        i += 2;
      } else {
        res.add(nums[i]);
        i += 1;
      }
    }
    while (res.length < 4) {
      res.add(0);
    }
    return res;
  }

  void _move(int dir) {
    // 0: left, 1: right, 2: up, 3: down
    if (_gameOver || (_won && !_keepPlaying)) return;

    final next = _grid.map((r) => List<int>.from(r)).toList();
    final gained = [0];

    if (dir == 0) {
      for (var r = 0; r < 4; r++) {
        next[r] = _slideRowLeft(next[r], gained);
      }
    } else if (dir == 1) {
      for (var r = 0; r < 4; r++) {
        next[r] = _slideRowLeft(next[r].reversed.toList(), gained).reversed.toList();
      }
    } else if (dir == 2) {
      for (var c = 0; c < 4; c++) {
        final col = [for (var r = 0; r < 4; r++) next[r][c]];
        final slid = _slideRowLeft(col, gained);
        for (var r = 0; r < 4; r++) {
          next[r][c] = slid[r];
        }
      }
    } else if (dir == 3) {
      for (var c = 0; c < 4; c++) {
        final col = [for (var r = 3; r >= 0; r--) next[r][c]];
        final slid = _slideRowLeft(col, gained).reversed.toList();
        for (var r = 0; r < 4; r++) {
          next[r][c] = slid[r];
        }
      }
    }

    var changed = false;
    for (var r = 0; r < 4; r++) {
      for (var c = 0; c < 4; c++) {
        if (next[r][c] != _grid[r][c]) changed = true;
      }
    }
    if (!changed) return;

    final prevSnapshot = _grid.map((r) => List<int>.from(r)).toList();
    final prevScoreSnapshot = _score;

    _addRandomTile(next);
    final newScore = _score + gained[0];
    if (newScore > _best) {
      _best = newScore;
      widget.storage.save2048Best(_best);
    }

    var hit2048 = false;
    for (final row in next) {
      if (row.contains(2048)) hit2048 = true;
    }

    setState(() {
      _prevGrid = prevSnapshot;
      _prevScore = prevScoreSnapshot;
      _grid = next;
      _score = newScore;
      if (hit2048 && !_keepPlaying) _won = true;
      _gameOver = _checkGameOver(next);
    });
    _saveState();
  }

  void _undo() {
    if (_prevGrid == null) return;
    setState(() {
      _grid = _prevGrid!;
      _score = _prevScore;
      _prevGrid = null;
      _gameOver = false;
    });
    _saveState();
  }

  Color _tileColor(int val, ThemePalette p) {
    switch (val) {
      case 0:
        return p.inset;
      case 2:
        return const Color(0xFF2B2B3B);
      case 4:
        return const Color(0xFF3A3A52);
      case 8:
        return const Color(0xFFF59E0B);
      case 16:
        return const Color(0xFFEA580C);
      case 32:
        return const Color(0xFFEF4444);
      case 64:
        return const Color(0xFFDC2626);
      case 128:
        return const Color(0xFF8B5CF6);
      case 256:
        return const Color(0xFF7C3AED);
      case 512:
        return const Color(0xFF0EA5E9);
      case 1024:
        return const Color(0xFF10B981);
      default:
        return p.accent;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = activePalette(widget.settings,
        platformBrightness: MediaQuery.platformBrightnessOf(context));
    final l = widget.settings.l10n;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        Row(
          children: [
            _scoreBox(p, l.t('Счёт', 'Score'), '$_score'),
            const SizedBox(width: 8),
            _scoreBox(p, l.t('Рекорд', 'Best'), '$_best'),
            const Spacer(),
            IconButton.outlined(
              onPressed: _prevGrid != null ? _undo : null,
              tooltip: l.t('Отменить ход', 'Undo'),
              icon: const Icon(Icons.undo),
            ),
            const SizedBox(width: 4),
            FilledButton.icon(
              onPressed: _newGame,
              icon: const Icon(Icons.refresh, size: 18),
              label: Text(l.t('Заново', 'Restart')),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: GestureDetector(
              onPanStart: (d) => _dragStart = d.localPosition,
              onPanEnd: (d) {
                if (_dragStart == null) return;
                final v = d.velocity.pixelsPerSecond;
                if (v.distance < 80) return;
                if (v.dx.abs() > v.dy.abs()) {
                  _move(v.dx > 0 ? 1 : 0);
                } else {
                  _move(v.dy > 0 ? 3 : 2);
                }
                _dragStart = null;
              },
              child: AspectRatio(
                aspectRatio: 1,
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: p.surface.withValues(alpha: widget.settings.themeSettings.cardAlpha),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: p.borderSubtle),
                  ),
                  child: Stack(
                    children: [
                      GridView.builder(
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                        ),
                        itemCount: 16,
                        itemBuilder: (_, idx) {
                          final r = idx ~/ 4;
                          final c = idx % 4;
                          final val = _grid[r][c];
                          return Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _tileColor(val, p),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: val == 0
                                ? null
                                : Padding(
                                    padding: const EdgeInsets.all(4),
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        '$val',
                                        style: TextStyle(
                                          fontSize: val >= 1000 ? 18 : 22,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                          );
                        },
                      ),
                      if (_won && !_keepPlaying)
                        _overlay(
                          l.t('Победа! 2048!', 'You win! 2048!'),
                          l.t('Отличный результат!', 'Awesome score!'),
                          l.t('Играть дальше', 'Keep playing'),
                          () => setState(() => _keepPlaying = true),
                        ),
                      if (_gameOver)
                        _overlay(
                          l.t('Игра окончена', 'Game over'),
                          l.t('Счёт: $_score', 'Score: $_score',
                              kk: 'Есеп: $_score', uk: 'Рахунок: $_score'),
                          l.t('Новая игра', 'New game'),
                          _newGame,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          l.t('Свайпайте по полю или используйте кнопки ниже',
              'Swipe the board or use the buttons below'),
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: p.muted),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton.filledTonal(
                onPressed: () => _move(0), icon: const Icon(Icons.arrow_back)),
            const SizedBox(width: 8),
            IconButton.filledTonal(
                onPressed: () => _move(2), icon: const Icon(Icons.arrow_upward)),
            const SizedBox(width: 8),
            IconButton.filledTonal(
                onPressed: () => _move(3),
                icon: const Icon(Icons.arrow_downward)),
            const SizedBox(width: 8),
            IconButton.filledTonal(
                onPressed: () => _move(1),
                icon: const Icon(Icons.arrow_forward)),
          ],
        ),
      ],
    );
  }

  Widget _scoreBox(ThemePalette p, String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: p.surface.withValues(alpha: widget.settings.themeSettings.cardAlpha),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.borderSubtle),
      ),
      child: Column(
        children: [
          Text(label, style: TextStyle(fontSize: 11, color: p.muted)),
          Text(value,
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: p.onBg)),
        ],
      ),
    );
  }

  Widget _overlay(
      String title, String sub, String btnLabel, VoidCallback onAction) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title,
              style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white)),
          const SizedBox(height: 6),
          Text(sub, style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 14),
          FilledButton(onPressed: onAction, child: Text(btnLabel)),
        ],
      ),
    );
  }
}

// ======================= MINESWEEPER =======================

class _MinesCell {
  bool isMine = false;
  bool isOpen = false;
  bool isFlagged = false;
  int adjacent = 0;
}

class _GameMinesweeperWidget extends StatefulWidget {
  final AppSettings settings;
  final StorageService storage;

  const _GameMinesweeperWidget({required this.settings, required this.storage});

  @override
  State<_GameMinesweeperWidget> createState() => _GameMinesweeperWidgetState();
}

class _GameMinesweeperWidgetState extends State<_GameMinesweeperWidget> {
  final _rng = Random();
  MinesweeperDifficulty _diff = MinesweeperDifficulty.easy;
  late List<List<_MinesCell>> _board;
  bool _firstClick = true;
  bool _flagMode = false;
  bool _won = false;
  bool _lost = false;
  int _elapsedSec = 0;
  Timer? _timer;
  int? _bestSec;

  int get _size => _diff == MinesweeperDifficulty.easy ? 9 : 12;
  int get _minesCount => _diff == MinesweeperDifficulty.easy ? 10 : 24;

  @override
  void initState() {
    super.initState();
    _resetGame();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _resetGame() {
    _timer?.cancel();
    _bestSec = widget.storage.loadMinesBest(_diff);
    setState(() {
      _board = List.generate(_size, (_) => List.generate(_size, (_) => _MinesCell()));
      _firstClick = true;
      _won = false;
      _lost = false;
      _elapsedSec = 0;
    });
  }

  void _placeMines(int safeR, int safeC) {
    var placed = 0;
    while (placed < _minesCount) {
      final r = _rng.nextInt(_size);
      final c = _rng.nextInt(_size);
      if ((r - safeR).abs() <= 1 && (c - safeC).abs() <= 1) continue;
      if (_board[r][c].isMine) continue;
      _board[r][c].isMine = true;
      placed++;
    }
    for (var r = 0; r < _size; r++) {
      for (var c = 0; c < _size; c++) {
        if (_board[r][c].isMine) continue;
        var count = 0;
        for (var dr = -1; dr <= 1; dr++) {
          for (var dc = -1; dc <= 1; dc++) {
            final nr = r + dr;
            final nc = c + dc;
            if (nr >= 0 && nr < _size && nc >= 0 && nc < _size) {
              if (_board[nr][nc].isMine) count++;
            }
          }
        }
        _board[r][c].adjacent = count;
      }
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && !_won && !_lost) {
        setState(() => _elapsedSec++);
      }
    });
  }

  void _reveal(int r, int c) {
    if (_won || _lost) return;
    final cell = _board[r][c];
    if (cell.isOpen || cell.isFlagged) return;

    if (_firstClick) {
      _firstClick = false;
      _placeMines(r, c);
      _startTimer();
    }

    if (cell.isMine) {
      _timer?.cancel();
      for (final row in _board) {
        for (final item in row) {
          if (item.isMine) item.isOpen = true;
        }
      }
      setState(() => _lost = true);
      return;
    }

    final stack = <(int, int)>[(r, c)];
    while (stack.isNotEmpty) {
      final (cr, cc) = stack.removeLast();
      final cur = _board[cr][cc];
      if (cur.isOpen || cur.isFlagged) continue;
      cur.isOpen = true;
      if (cur.adjacent == 0) {
        for (var dr = -1; dr <= 1; dr++) {
          for (var dc = -1; dc <= 1; dc++) {
            final nr = cr + dr;
            final nc = cc + dc;
            if (nr >= 0 && nr < _size && nc >= 0 && nc < _size) {
              if (!_board[nr][nc].isOpen && !_board[nr][nc].isMine) {
                stack.add((nr, nc));
              }
            }
          }
        }
      }
    }

    var openedSafe = 0;
    for (final row in _board) {
      for (final item in row) {
        if (item.isOpen && !item.isMine) openedSafe++;
      }
    }
    if (openedSafe == _size * _size - _minesCount) {
      _timer?.cancel();
      _won = true;
      if (_bestSec == null || _elapsedSec < _bestSec!) {
        _bestSec = _elapsedSec;
        widget.storage.saveMinesBest(_diff, _elapsedSec);
      }
    }
    setState(() {});
  }

  void _toggleFlag(int r, int c) {
    if (_won || _lost || _board[r][c].isOpen) return;
    setState(() {
      _board[r][c].isFlagged = !_board[r][c].isFlagged;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = activePalette(widget.settings,
        platformBrightness: MediaQuery.platformBrightnessOf(context));
    final ts = widget.settings.themeSettings;
    final l = widget.settings.l10n;
    var flags = 0;
    for (final row in _board) {
      for (final c in row) {
        if (c.isFlagged) flags++;
      }
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 132,
              child: PillSelector<MinesweeperDifficulty>(
                items: const [
                  (MinesweeperDifficulty.easy, '9×9'),
                  (MinesweeperDifficulty.medium, '12×12'),
                ],
                selected: _diff,
                settings: ts,
                palette: p,
                onSelect: (val) {
                  _diff = val;
                  _resetGame();
                },
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                FilterChip(
                  selected: _flagMode,
                  label: Text(_flagMode
                      ? l.t('Флаг 🚩', 'Flag 🚩')
                      : l.t('Копать', 'Dig')),
                  onSelected: (v) => setState(() => _flagMode = v),
                ),
                const SizedBox(width: 6),
                IconButton.filled(
                    onPressed: _resetGame, icon: const Icon(Icons.refresh)),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(l.t('Мины: ${_minesCount - flags}', 'Mines: ${_minesCount - flags}',
                kk: 'Миналар: ${_minesCount - flags}',
                uk: 'Міни: ${_minesCount - flags}'),
                style: TextStyle(color: p.muted, fontWeight: FontWeight.w600)),
            Text(l.t('Время: $_elapsedSec с', 'Time: ${_elapsedSec}s',
                kk: 'Уақыт: $_elapsedSec с',
                uk: 'Час: $_elapsedSec с'),
                style: TextStyle(color: p.onBg, fontWeight: FontWeight.w600)),
            Text(
                l.t('Рекорд: ${_bestSec != null ? '$_bestSec с' : '—'}',
                    'Best: ${_bestSec != null ? '${_bestSec}s' : '—'}',
                    kk: 'Рекорд: ${_bestSec != null ? '$_bestSec с' : '—'}',
                    uk: 'Рекорд: ${_bestSec != null ? '$_bestSec с' : '—'}'),
                style: TextStyle(
                    color: p.readableAccent, fontWeight: FontWeight.w600)),
          ],
        ),
        const SizedBox(height: 12),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: AspectRatio(
              aspectRatio: 1,
              child: GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: _size,
                  mainAxisSpacing: 3,
                  crossAxisSpacing: 3,
                ),
                itemCount: _size * _size,
                itemBuilder: (_, idx) {
                  final r = idx ~/ _size;
                  final c = idx % _size;
                  final cell = _board[r][c];
                  return GestureDetector(
                    onTap: () => _flagMode ? _toggleFlag(r, c) : _reveal(r, c),
                    onLongPress: () => _toggleFlag(r, c),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: cell.isOpen
                            ? (cell.isMine
                                ? const Color(0xFFEF4444)
                                : p.surfaceSolid)
                            : p.inset,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(color: p.borderSubtle),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Padding(
                          padding: const EdgeInsets.all(2),
                          child: cell.isOpen
                              ? (cell.isMine
                                  ? const Text('💣', style: TextStyle(fontSize: 14))
                                  : (cell.adjacent > 0
                                      ? Text(
                                          '${cell.adjacent}',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13,
                                            color: _mineNumColor(cell.adjacent),
                                          ),
                                        )
                                      : null))
                              : (cell.isFlagged
                                  ? const Text('🚩', style: TextStyle(fontSize: 13))
                                  : null),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        if (_won || _lost) ...[
          const SizedBox(height: 14),
          GlassCard(
            settings: ts,
            palette: p,
            padding: const EdgeInsets.all(14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    _won
                        ? l.t('Победа за $_elapsedSec с!', 'Won in ${_elapsedSec}s!',
                            kk: '$_elapsedSec секундта жеңіс!',
                            uk: 'Перемога за $_elapsedSec с!')
                        : l.t('Бум! Вы наткнулись на мину.',
                            'Boom! You hit a mine.'),
                    style:
                        TextStyle(fontWeight: FontWeight.w700, color: p.onBg),
                  ),
                ),
                FilledButton(
                    onPressed: _resetGame,
                    child: Text(l.t('Ещё раз', 'Play again'))),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Color _mineNumColor(int n) {
    switch (n) {
      case 1:
        return const Color(0xFF3B82F6);
      case 2:
        return const Color(0xFF10B981);
      case 3:
        return const Color(0xFFEF4444);
      case 4:
        return const Color(0xFF8B5CF6);
      default:
        return const Color(0xFFF59E0B);
    }
  }
}
