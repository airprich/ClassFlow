import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import '../theme/palettes.dart';

/// Renders Markdown with dedicated formula cards for `$$...$$` / `\[...\]`
/// (supporting stacked `\frac{a}{b}`, `\sqrt{}`, superscripts/subscripts,
/// Greek letters, and operators) and clean inline math conversion.
class MathMarkdownBody extends StatelessWidget {
  const MathMarkdownBody({
    super.key,
    required this.data,
    required this.palette,
    required this.fontSize,
  });

  final String data;
  final ThemePalette palette;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final segments = _splitDisplayMath(data);
    if (segments.length == 1 && !segments.first.isMath) {
      return _buildMarkdown(_formatInlineMath(segments.first.content));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < segments.length; i++)
          if (segments[i].isMath)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: _FormulaCard(
                latex: segments[i].content,
                palette: palette,
                fontSize: fontSize,
              ),
            )
          else if (segments[i].content.trim().isNotEmpty)
            _buildMarkdown(_formatInlineMath(segments[i].content)),
      ],
    );
  }

  Widget _buildMarkdown(String text) {
    return MarkdownBody(
      data: text,
      selectable: true,
      // ignore: deprecated_member_use
      imageBuilder: (Uri uri, String? title, String? alt) {
        final scheme = uri.scheme.toLowerCase();
        if (scheme != 'http' && scheme != 'https') {
          return const SizedBox.shrink();
        }
        final altText = (alt ?? '').trim();
        return Text(
          altText.isEmpty
              ? '[изображение скрыто]'
              : '[изображение скрыто: $altText]',
          style: TextStyle(color: palette.muted, fontSize: fontSize * 0.9),
        );
      },
      onTapLink: (String text, String? href, String title) {
        // Links are intentionally not opened automatically.
      },
      styleSheet: MarkdownStyleSheet(
        p: TextStyle(color: palette.onBg, fontSize: fontSize, height: 1.45),
        listBullet: TextStyle(
          color: palette.readableAccent,
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
        ),
        strong: TextStyle(
          color: palette.onBg,
          fontWeight: FontWeight.w700,
        ),
        h1: TextStyle(
          color: palette.onBg,
          fontSize: fontSize + 5,
          fontWeight: FontWeight.w800,
        ),
        h2: TextStyle(
          color: palette.onBg,
          fontSize: fontSize + 3,
          fontWeight: FontWeight.w700,
        ),
        h3: TextStyle(
          color: palette.onBg,
          fontSize: fontSize + 1.5,
          fontWeight: FontWeight.w700,
        ),
        code: TextStyle(
          fontFamily: 'ClassFlowMono',
          backgroundColor: palette.inset,
          color: palette.readableAccent,
        ),
      ),
    );
  }

  static List<({bool isMath, String content})> _splitDisplayMath(String input) {
    final re = RegExp(r'\$\$([\s\S]+?)\$\$|\\\[([\s\S]+?)\\\]');
    final out = <({bool isMath, String content})>[];
    var last = 0;
    for (final m in re.allMatches(input)) {
      if (m.start > last) {
        out.add((isMath: false, content: input.substring(last, m.start)));
      }
      final math = (m.group(1) ?? m.group(2) ?? '').trim();
      if (math.isNotEmpty) {
        out.add((isMath: true, content: math));
      }
      last = m.end;
    }
    if (last < input.length) {
      out.add((isMath: false, content: input.substring(last)));
    }
    if (out.isEmpty) {
      out.add((isMath: false, content: input));
    }
    return out;
  }

  static String _formatInlineMath(String text) {
    // Convert $...$ and \(...\) to clean readable Unicode math
    var res = text.replaceAllMapped(
      RegExp(r'\$([^$\n]+?)\$|\\\((.+?)\\\)'),
      (m) => _latexToUnicode(m.group(1) ?? m.group(2) ?? ''),
    );
    return res;
  }
}

class _FormulaCard extends StatelessWidget {
  const _FormulaCard({
    required this.latex,
    required this.palette,
    required this.fontSize,
  });

  final String latex;
  final ThemePalette palette;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final baseStyle = TextStyle(
      fontSize: fontSize + 3.5,
      fontWeight: FontWeight.w500,
      color: palette.onBg,
      letterSpacing: 0.2,
      height: 1.2,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: palette.inset,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.borderSubtle),
      ),
      child: Center(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: _MathExprWidget(
            expr: latex,
            style: baseStyle,
            lineColor: palette.onBg.withValues(alpha: 0.78),
          ),
        ),
      ),
    );
  }
}

class _MathExprWidget extends StatelessWidget {
  const _MathExprWidget({
    required this.expr,
    required this.style,
    required this.lineColor,
  });

  final String expr;
  final TextStyle style;
  final Color lineColor;

  @override
  Widget build(BuildContext context) {
    final parts = _parseTopLevelFractions(expr);
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        for (final part in parts)
          if (part.isFrac)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: IntrinsicWidth(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: _MathExprWidget(
                        expr: part.num,
                        style: style.copyWith(
                          fontSize: (style.fontSize ?? 17) * 0.88,
                        ),
                        lineColor: lineColor,
                      ),
                    ),
                    Container(
                      height: 1.3,
                      margin: const EdgeInsets.symmetric(vertical: 3),
                      color: lineColor,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: _MathExprWidget(
                        expr: part.den,
                        style: style.copyWith(
                          fontSize: (style.fontSize ?? 17) * 0.88,
                        ),
                        lineColor: lineColor,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            SelectableText(
              _latexToUnicode(part.text),
              style: style,
            ),
      ],
    );
  }

  static List<({bool isFrac, String text, String num, String den})>
      _parseTopLevelFractions(String s) {
    final out = <({bool isFrac, String text, String num, String den})>[];
    var i = 0;
    var textStart = 0;

    while (i < s.length) {
      if (s.startsWith(r'\frac', i) || s.startsWith(r'\dfrac', i)) {
        final cmdLen = s.startsWith(r'\dfrac', i) ? 6 : 5;
        var pos = i + cmdLen;
        while (pos < s.length && s[pos] == ' ') {
          pos++;
        }
        final numRes = _readBraced(s, pos);
        if (numRes != null) {
          var pos2 = numRes.next;
          while (pos2 < s.length && s[pos2] == ' ') {
            pos2++;
          }
          final denRes = _readBraced(s, pos2);
          if (denRes != null) {
            if (i > textStart) {
              out.add((
                isFrac: false,
                text: s.substring(textStart, i),
                num: '',
                den: ''
              ));
            }
            out.add((
              isFrac: true,
              text: '',
              num: numRes.content,
              den: denRes.content,
            ));
            i = denRes.next;
            textStart = i;
            continue;
          }
        }
      }
      i++;
    }
    if (textStart < s.length) {
      out.add((
        isFrac: false,
        text: s.substring(textStart),
        num: '',
        den: '',
      ));
    }
    return out;
  }

  static ({String content, int next})? _readBraced(String s, int start) {
    if (start >= s.length) return null;
    if (s[start] != '{') {
      return (content: s[start], next: start + 1);
    }
    var depth = 0;
    for (var i = start; i < s.length; i++) {
      if (s[i] == '{') depth++;
      if (s[i] == '}') {
        depth--;
        if (depth == 0) {
          return (content: s.substring(start + 1, i), next: i + 1);
        }
      }
    }
    return null;
  }
}

String _latexToUnicode(String raw) {
  var s = raw.trim();
  const replacements = <String, String>{
    r'\cdot': ' · ',
    r'\times': ' × ',
    r'\div': ' ÷ ',
    r'\pm': ' ± ',
    r'\mp': ' ∓ ',
    r'\leq': ' ≤ ',
    r'\le': ' ≤ ',
    r'\geq': ' ≥ ',
    r'\ge': ' ≥ ',
    r'\neq': ' ≠ ',
    r'\ne': ' ≠ ',
    r'\approx': ' ≈ ',
    r'\equiv': ' ≡ ',
    r'\to': ' → ',
    r'\rightarrow': ' → ',
    r'\Rightarrow': ' ⇒ ',
    r'\Leftrightarrow': ' ⇔ ',
    r'\infty': '∞',
    r'\pi': 'π',
    r'\alpha': 'α',
    r'\beta': 'β',
    r'\gamma': 'γ',
    r'\delta': 'δ',
    r'\Delta': 'Δ',
    r'\theta': 'θ',
    r'\lambda': 'λ',
    r'\mu': 'μ',
    r'\sigma': 'σ',
    r'\phi': 'φ',
    r'\varphi': 'φ',
    r'\omega': 'ω',
    r'\Omega': 'Ω',
    r'\degree': '°',
    r'\circ': '°',
    r'\sin': 'sin',
    r'\cos': 'cos',
    r'\tan': 'tg',
    r'\tg': 'tg',
    r'\cot': 'ctg',
    r'\ctg': 'ctg',
    r'\ln': 'ln',
    r'\log': 'log',
    r'\lim': 'lim',
    r'\sum': '∑',
    r'\prod': '∏',
    r'\int': '∫',
    r'\in': ' ∈ ',
    r'\notin': ' ∉ ',
    r'\subset': ' ⊂ ',
    r'\cup': ' ∪ ',
    r'\cap': ' ∩ ',
    r'\forall': '∀',
    r'\exists': '∃',
    r'\left(': '(',
    r'\right)': ')',
    r'\left[': '[',
    r'\right]': ']',
    r'\left|': '|',
    r'\right|': '|',
    r'\{': '{',
    r'\}': '}',
    r'\,': ' ',
    r'\;': ' ',
    r'\quad': '  ',
  };

  // Sort longer keys first to avoid partial prefix replacement (e.g. \neq vs \ne)
  final keys = replacements.keys.toList()
    ..sort((a, b) => b.length.compareTo(a.length));
  for (final k in keys) {
    s = s.replaceAll(k, replacements[k]!);
  }

  // \sqrt{x} -> √(x) or √x
  s = s.replaceAllMapped(RegExp(r'\\sqrt\{([^}]+)\}'), (m) {
    final inner = m.group(1) ?? '';
    return inner.length <= 2 ? '√$inner' : '√($inner)';
  });
  s = s.replaceAll(r'\sqrt', '√');

  // \text{...} / \mathrm{...} -> ...
  s = s.replaceAllMapped(
    RegExp(r'\\(?:text|mathrm|mathbf)\{([^}]+)\}'),
    (m) => m.group(1) ?? '',
  );

  // \frac{a}{b} fallback for inline math
  s = s.replaceAllMapped(
    RegExp(r'\\d?frac\{([^}]+)\}\{([^}]+)\}'),
    (m) => '(${m.group(1)})/(${m.group(2)})',
  );

  // Superscripts & subscripts
  const supMap = {
    '0': '⁰',
    '1': '¹',
    '2': '²',
    '3': '³',
    '4': '⁴',
    '5': '⁵',
    '6': '⁶',
    '7': '⁷',
    '8': '⁸',
    '9': '⁹',
    '+': '⁺',
    '-': '⁻',
    '=': '⁼',
    '(': '⁽',
    ')': '⁾',
    'n': 'ⁿ',
    'i': 'ⁱ',
  };
  const subMap = {
    '0': '₀',
    '1': '₁',
    '2': '₂',
    '3': '₃',
    '4': '₄',
    '5': '₅',
    '6': '₆',
    '7': '₇',
    '8': '₈',
    '9': '₉',
    '+': '₊',
    '-': '₋',
    '=': '₌',
    '(': '₍',
    ')': '₎',
    'a': 'ₐ',
    'e': 'ₑ',
    'x': 'ₓ',
    'n': 'ₙ',
    'i': 'ᵢ',
    'k': 'ₖ',
  };

  s = s.replaceAllMapped(RegExp(r'\^\{([^}]+)\}|\^([0-9n+-])'), (m) {
    final val = m.group(1) ?? m.group(2) ?? '';
    final converted = val.split('').map((c) => supMap[c] ?? c).join();
    return converted;
  });
  s = s.replaceAllMapped(RegExp(r'_\{([^}]+)\}|_([0-9aexnik])'), (m) {
    final val = m.group(1) ?? m.group(2) ?? '';
    final converted = val.split('').map((c) => subMap[c] ?? c).join();
    return converted;
  });

  s = s.replaceAll('{', '').replaceAll('}', '');
  s = s.replaceAll(RegExp(r'\s{2,}'), ' ').trim();
  return s;
}
