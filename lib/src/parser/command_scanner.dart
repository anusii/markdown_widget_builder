/// Finds `%%` commands and splits their arguments.
///
/// Copyright (C) 2026, Software Innovation Institute, ANU.
///
/// Licensed under the MIT License (the "License").
///
/// License: https://choosealicense.com/licenses/mit/.
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in
// all copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
// SOFTWARE.
///
/// Authors: Tony Chen

library;

/// One argument of a command: `value` or `key=value`.

class Argument {
  /// The parameter name for a named argument, or null for a positional one.

  final String? key;

  /// The value with quotes removed and escapes resolved.

  final String value;

  /// Whether the value was written in quotes. An empty unquoted value means
  /// "use the default"; an empty quoted value is an explicit empty string.

  final bool quoted;

  const Argument(this.key, this.value, {this.quoted = false});
}

/// A `%%` command found in the source.

class CommandToken {
  /// The command name exactly as written, e.g. `Slider` or `Hidden-Begin`.

  final String name;

  final List<Argument> args;

  /// Offsets of the command in the source; [end] is exclusive.

  final int start;
  final int end;

  /// The command's source text, shown when the command cannot be rendered.

  final String raw;

  /// A syntax error, or null if the command was scanned successfully.

  final String? error;

  const CommandToken({
    required this.name,
    required this.args,
    required this.start,
    required this.end,
    required this.raw,
    this.error,
  });
}

/// Escape sequences recognised in arguments. Any other backslash is kept as
/// written, so `\d` stays `\d`.

const Map<String, String> escapeSequences = {
  r'\': r'\',
  ',': ',',
  '(': '(',
  ')': ')',
  '"': '"',
  "'": "'",
  '=': '=',
  '%': '%',
  'n': '\n',
};

// `%%`, optional spaces or tabs, then a command name such as `Slider`,
// `Hidden-Begin` or `Hidden-End`.

final RegExp _commandStart = RegExp(
  r'%%[ \t]*([A-Za-z][A-Za-z0-9]*(?:-[A-Za-z]+)?)',
);

final RegExp _identifier = RegExp(r'^[A-Za-z][A-Za-z0-9_]*$');

/// Finds every `%%` command in [source], in order.
///
/// A `%%` written as `\%%` is not a command. A command whose arguments cannot
/// be scanned is returned with an [CommandToken.error]; its span then runs to
/// the first `)` on the same line, or to the end of the line.

List<CommandToken> tokenize(String source) {
  final tokens = <CommandToken>[];
  int pos = 0;

  while (true) {
    final match = _firstCommand(source, pos);
    if (match == null) break;

    final name = match.group(1)!;
    final open = match.end;

    if (open < source.length && source[open] == '(') {
      final scan = _ArgumentScanner(source, open + 1).scan();
      final end = scan.error == null ? scan.end : _errorEnd(source, open);
      tokens.add(
        CommandToken(
          name: name,
          args: scan.args,
          start: match.start,
          end: end,
          raw: source.substring(match.start, end),
          error: scan.error,
        ),
      );
      pos = end;
    } else {
      tokens.add(
        CommandToken(
          name: name,
          args: const [],
          start: match.start,
          end: match.end,
          raw: source.substring(match.start, match.end),
        ),
      );
      pos = match.end;
    }
  }

  return tokens;
}

RegExpMatch? _firstCommand(String source, int from) {
  for (final m in _commandStart.allMatches(source, from)) {
    if (m.start > 0 && source[m.start - 1] == r'\') continue;
    return m;
  }
  return null;
}

/// End of a command that failed to scan: just past the first `)` on the
/// line, or the end of the line.

int _errorEnd(String source, int from) {
  final newline = source.indexOf('\n', from);
  final lineEnd = newline < 0 ? source.length : newline;
  final close = source.indexOf(')', from);
  return close >= 0 && close < lineEnd ? close + 1 : lineEnd;
}

/// Splits an argument list into [Argument]s.
///
/// - Arguments are separated by commas.
/// - Brackets may be nested, so `Yes (daily)` needs no escaping.
/// - A value may be quoted with `"` or `'`, but only when the quote is its
///   first character; `Don't know` needs no escaping.
/// - Unquoted values are trimmed, and runs of spaces and line breaks in
///   them become one space. In quotes, spaces are kept as written, but a
///   run that holds a line break becomes one space.
/// - `key=value` names a parameter when `key` is a plain identifier. `==`
///   never does, so a condition such as `smoker == yes` needs no quotes.
/// - The list may span lines but not a blank line or another `%%` command.

class _ArgumentScanner {
  final String s;
  int i;

  final List<Argument> args = [];

  String? _key;
  final StringBuffer _value = StringBuffer();
  String _space = '';
  bool _started = false;
  bool _quoted = false;
  bool _closedQuote = false;

  _ArgumentScanner(this.s, this.i);

  ({List<Argument> args, int end, String? error}) scan() {
    int depth = 0;
    String? quote;

    while (i < s.length) {
      final c = s[i];

      if (_atBlankLine()) {
        return _fail(quote != null ? 'Missing closing $quote' : 'Missing ")"');
      }

      if (c == r'\' && i + 1 < s.length) {
        if (_closedQuote) return _fail('Unexpected text after a quote');
        final next = s[i + 1];
        _append(escapeSequences[next] ?? '\\$next');
        i += 2;
        continue;
      }

      if (quote != null) {
        if (c == quote) {
          quote = null;
          _closedQuote = true;
          _flushSpace();
        } else if (_isSpace(c)) {
          _space += c;
        } else {
          _flushSpace();
          _value.write(c);
        }
        i++;
        continue;
      }

      if (c == '%' && i + 1 < s.length && s[i + 1] == '%') {
        return _fail('Missing ")" before the next %% command');
      }

      if (_isSpace(c)) {
        _space += c;
      } else if ((c == '"' || c == "'") && !_started) {
        quote = c;
        _quoted = true;
        _started = true;
        _space = '';
      } else if (c == ',' && depth == 0) {
        _finishArgument();
      } else if (c == ')' && depth == 0) {
        _finishArgument();
        // `Command()` has no arguments rather than one empty argument.

        final only = args.length == 1 ? args.single : null;
        if (only != null &&
            only.key == null &&
            only.value.isEmpty &&
            !only.quoted) {
          args.clear();
        }
        return (args: args, end: i + 1, error: null);
      } else if (c == '=' &&
          depth == 0 &&
          _key == null &&
          !_quoted &&
          !_nextIs('=') &&
          _identifier.hasMatch(_value.toString())) {
        _key = _value.toString();
        _resetValue();
      } else {
        if (_closedQuote) return _fail('Unexpected text after a quote');
        if (c == '(') depth++;
        if (c == ')') depth--;
        _append(c);
      }
      i++;
    }

    return _fail(quote != null ? 'Missing closing $quote' : 'Missing ")"');
  }

  ({List<Argument> args, int end, String? error}) _fail(String message) =>
      (args: const <Argument>[], end: i, error: message);

  bool _nextIs(String c) => i + 1 < s.length && s[i + 1] == c;

  bool _isSpace(String c) => c == ' ' || c == '\t' || c == '\n' || c == '\r';

  /// Whether the scanner is at a line break followed by an empty or
  /// whitespace-only line.

  bool _atBlankLine() {
    if (s[i] != '\n') return false;
    for (int j = i + 1; j < s.length; j++) {
      if (s[j] == '\n') return true;
      if (s[j] != ' ' && s[j] != '\t' && s[j] != '\r') return false;
    }
    return false;
  }

  void _append(String text) {
    _flushSpace();
    _value.write(text);
    _started = true;
  }

  /// Writes pending whitespace. Inside quotes it is kept as written unless
  /// it contains a line break; elsewhere it becomes a single space. Leading
  /// whitespace of an unquoted value is dropped.

  void _flushSpace() {
    if (_space.isEmpty) return;
    if (_quoted) {
      _value.write(_space.contains('\n') ? ' ' : _space);
    } else if (_started) {
      _value.write(' ');
    }
    _space = '';
  }

  void _finishArgument() {
    args.add(Argument(_key, _value.toString(), quoted: _quoted));
    _key = null;
    _resetValue();
  }

  void _resetValue() {
    _value.clear();
    _space = '';
    _started = false;
    _quoted = false;
    _closedQuote = false;
  }
}
