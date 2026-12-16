import 'dart:math';

// ---------------------------------------------------------------
// Крестики-нолики
// ---------------------------------------------------------------
enum Mark {
  x('X'),
  o('O');

  const Mark(this.label);
  final String label;

  Mark get other => this == Mark.x ? Mark.o : Mark.x;
}

class TttResult {
  const TttResult({required this.winner, required this.line, required this.full});

  final Mark? winner;
  final List<int>? line;
  final bool full;
}

class Ttt {
  static const List<List<int>> _lines = [
    [0, 1, 2],
    [3, 4, 5],
    [6, 7, 8],
    [0, 3, 6],
    [1, 4, 7],
    [2, 5, 8],
    [0, 4, 8],
    [2, 4, 6],
  ];

  static TttResult evaluate(List<Mark?> board) {
    for (final l in _lines) {
      final a = board[l[0]];
      if (a != null && a == board[l[1]] && a == board[l[2]]) {
        return TttResult(winner: a, line: l, full: false);
      }
    }
    return TttResult(
        winner: null, line: null, full: board.every((e) => e != null));
  }

  static List<int> emptyCells(List<Mark?> board) => [
        for (var i = 0; i < board.length; i++)
          if (board[i] == null) i
      ];

  static int randomMove(List<Mark?> board, [Random? rnd]) {
    final empty = emptyCells(board);
    if (empty.isEmpty) return -1;
    return empty[(rnd ?? Random()).nextInt(empty.length)];
  }

  static int bestMove(List<Mark?> board, Mark me) {
    var best = -1;
    var bestScore = -1000000;
    for (final m in emptyCells(board)) {
      final next = List<Mark?>.from(board);
      next[m] = me;
      final s = _score(next, me.other, me, 1);
      if (s > bestScore) {
        bestScore = s;
        best = m;
      }
    }
    return best;
  }

  static int _score(List<Mark?> board, Mark turn, Mark me, int depth) {
    final r = evaluate(board);
    if (r.winner == me) return 10 - depth;
    if (r.winner != null) return depth - 10;
    if (r.full) return 0;
    var best = turn == me ? -1000000 : 1000000;
    for (final m in emptyCells(board)) {
      final next = List<Mark?>.from(board);
      next[m] = turn;
      final s = _score(next, turn.other, me, depth + 1);
      best = turn == me ? max(best, s) : min(best, s);
    }
    return best;
  }
}

// ---------------------------------------------------------------
// Memory
// ---------------------------------------------------------------
class MemoryLogic {
  static const List<String> _faces = [
    '🍎',
    '🚀',
    '🎸',
    '🐱',
    '🌵',
    '🍕',
    '⚽',
    '🎲',
    '🌙',
    '🔥',
  ];

  static List<String> deck(int pairs, [Random? rnd]) {
    final r = rnd ?? Random();
    final pool = List<String>.from(_faces)..shuffle(r);
    final chosen = pool.take(pairs.clamp(2, _faces.length)).toList();
    return [...chosen, ...chosen]..shuffle(r);
  }
}

// ---------------------------------------------------------------
// Quick Math
// ---------------------------------------------------------------
class MathProblem {
  const MathProblem({
    required this.text,
    required this.options,
    required this.correctIndex,
  });

  final String text;
  final List<int> options;
  final int correctIndex;
}

class MathLogic {
  static MathProblem generate(int level, [Random? rnd]) {
    final r = rnd ?? Random();
    final maxVal = 9 + level.clamp(0, 10) * 8;
    final op = level < 2 ? r.nextInt(2) : r.nextInt(3);
    late final int a;
    late final int b;
    late final int answer;
    late final String sign;

    switch (op) {
      case 0:
        a = 2 + r.nextInt(maxVal - 1);
        b = 2 + r.nextInt(maxVal - 1);
        answer = a + b;
        sign = '+';
      case 1:
        a = 3 + r.nextInt(maxVal - 2);
        b = 1 + r.nextInt(a - 1);
        answer = a - b;
        sign = '−';
      default:
        a = 2 + r.nextInt(2 + level.clamp(0, 8));
        b = 2 + r.nextInt(8);
        answer = a * b;
        sign = '×';
    }

    final options = <int>{answer};
    var attempts = 0;
    while (options.length < 4 && attempts < 50) {
      attempts++;
      final delta = r.nextInt(21) - 10;
      final candidate = answer + delta;
      if (candidate >= 0) options.add(candidate);
    }
    var fallback = 1;
    while (options.length < 4) {
      options.add(answer + fallback++);
    }
    final list = options.toList()..shuffle(r);
    return MathProblem(
      text: '$a $sign $b',
      options: list,
      correctIndex: list.indexOf(answer),
    );
  }
}
