/// Reads conditions written in the markdown.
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

import 'package:markdown_widget_builder/src/logic/condition.dart';
import 'package:markdown_widget_builder/src/utils/identifier.dart';

/// A condition that cannot be read.

class ConditionFormatException implements Exception {
  final String message;

  const ConditionFormatException(this.message);

  @override
  String toString() => message;
}

/// Reads a condition such as `smoker == yes and not (age < 18)`.
///
/// ```text
/// condition  := and ('or' and)*
/// and        := unary ('and' unary)*
/// unary      := 'not' unary | '(' condition ')' | test
/// test       := input
///             | input ('==' | '!=' | '<' | '<=' | '>' | '>=') value
///             | input 'in' '(' value (',' value)* ')'
///             | input 'contains' value
/// input      := name | name ':' format
/// format     := word | word '(' text ')'
/// value      := word | "quoted text" | 'quoted text' | {name}
/// ```
///
/// A name or word holds letters, digits, `_`, `-` and `.`, so numbers such
/// as `-2.5` and dates such as `2026-12-31` need no quotes. `name:format`
/// tests the answer written as `{name:format}` writes it, such as
/// `records:count` for the number of records of a repeat. `and` binds more
/// tightly than `or`. A value may refer to other inputs as `{name}`, alone
/// or within quoted text, and is compared with what they hold when the
/// condition is tested.
///
/// Throws a [ConditionFormatException] describing the first problem found.

Condition parseCondition(String source) {
  final tokens = _lex(source);
  if (tokens.length == 1) {
    throw const ConditionFormatException('The condition is empty.');
  }
  return _Parser(tokens).parse();
}

enum _Kind { word, text, op, open, close, comma, end }

class _Token {
  final _Kind kind;
  final String text;

  const _Token(this.kind, this.text);

  /// The token as written, for messages.

  String get shown => kind == _Kind.end ? 'the end' : '"$text"';
}

/// Words with a meaning of their own in a condition, so that a value
/// spelt like one must be quoted.

const Set<String> conditionKeywords = {'and', 'or', 'not', 'in', 'contains'};

final RegExp _wordChar = RegExp('[$nameChars]', unicode: true);

const Map<String, Comparator> _operators = {
  '==': Comparator.equal,
  '!=': Comparator.notEqual,
  '<=': Comparator.lessOrEqual,
  '>=': Comparator.greaterOrEqual,
  '<': Comparator.less,
  '>': Comparator.greater,
};

// Symbols from other languages, with what to write instead.

const Map<String, String> _misused = {
  '=': '"==" to compare',
  '!': '"not"',
  '&': '"and"',
  '|': '"or"',
};

List<_Token> _lex(String s) {
  final tokens = <_Token>[];
  int i = 0;

  while (i < s.length) {
    final c = s[i];

    if (c.trim().isEmpty) {
      i++;
    } else if (c == '(' || c == ')' || c == ',') {
      final kind = switch (c) {
        '(' => _Kind.open,
        ')' => _Kind.close,
        _ => _Kind.comma,
      };
      tokens.add(_Token(kind, c));
      i++;
    } else if (c == '"' || c == "'") {
      final close = s.indexOf(c, i + 1);
      if (close < 0) throw ConditionFormatException('Missing closing $c.');
      tokens.add(_Token(_Kind.text, s.substring(i + 1, close)));
      i = close + 1;
    } else if (c == '{') {
      // A reference to another input, kept whole to be worked out when the
      // condition is tested.
      final close = s.indexOf('}', i + 1);
      if (close < 0) throw const ConditionFormatException('Missing closing }.');
      tokens.add(_Token(_Kind.text, s.substring(i, close + 1)));
      i = close + 1;
    } else if (_wordChar.hasMatch(c)) {
      final start = i;
      while (i < s.length && _wordChar.hasMatch(s[i])) {
        i++;
      }

      // A format of the input's answer, such as `records:count` or
      // `records:distinct(trap)`, is part of the word.

      if (i + 1 < s.length && s[i] == ':' && _wordChar.hasMatch(s[i + 1])) {
        i++;
        while (i < s.length && _wordChar.hasMatch(s[i])) {
          i++;
        }
        if (i < s.length && s[i] == '(') {
          final close = s.indexOf(')', i);
          if (close < 0) {
            throw const ConditionFormatException(
              'Missing ")" after the format.',
            );
          }
          i = close + 1;
        }
      }
      tokens.add(_Token(_Kind.word, s.substring(start, i)));
    } else {
      final two = i + 1 < s.length ? s.substring(i, i + 2) : '';
      if (_operators.containsKey(two)) {
        tokens.add(_Token(_Kind.op, two));
        i += 2;
      } else if (_operators.containsKey(c)) {
        tokens.add(_Token(_Kind.op, c));
        i++;
      } else {
        final hint = _misused[c];
        throw ConditionFormatException(
          'Unexpected "$c"${hint == null ? '' : '. Write $hint'}.',
        );
      }
    }
  }

  tokens.add(const _Token(_Kind.end, ''));
  return tokens;
}

class _Parser {
  final List<_Token> _tokens;
  int _pos = 0;

  _Parser(this._tokens);

  _Token get _next => _tokens[_pos];

  Condition parse() {
    final condition = _or();
    if (_next.kind != _Kind.end) {
      throw ConditionFormatException(
        'Unexpected ${_next.shown}. Join tests with "and" or "or".',
      );
    }
    return condition;
  }

  Condition _or() {
    final parts = [_and()];
    while (_keyword('or')) {
      parts.add(_and());
    }
    return parts.length == 1 ? parts.single : AnyOf(parts);
  }

  Condition _and() {
    final parts = [_unary()];
    while (_keyword('and')) {
      parts.add(_unary());
    }
    return parts.length == 1 ? parts.single : AllOf(parts);
  }

  Condition _unary() {
    if (_keyword('not')) return Not(_unary());
    if (_take(_Kind.open)) {
      final inner = _or();
      _expect(_Kind.close, '")"');
      return inner;
    }
    return _test();
  }

  Condition _test() {
    final token = _next;
    if (token.kind != _Kind.word || conditionKeywords.contains(token.text)) {
      throw ConditionFormatException(
        'Expected the name of an input, not ${token.shown}.',
      );
    }
    _pos++;
    final colon = token.text.indexOf(':');
    final name = colon < 0 ? token.text : token.text.substring(0, colon);
    final format = colon < 0 ? null : token.text.substring(colon + 1);

    if (_next.kind == _Kind.op) {
      final op = _operators[_next.text]!;
      _pos++;
      return Comparison(name, op, [_value(op.symbol)], format: format);
    }

    if (_keyword('in')) {
      _expect(_Kind.open, '"(" after "in"');
      final values = [_value('in')];
      while (_take(_Kind.comma)) {
        values.add(_value(','));
      }
      _expect(_Kind.close, '")" to close the list after "in"');
      return Comparison(name, Comparator.oneOf, values, format: format);
    }

    if (_keyword('contains')) {
      return Comparison(name, Comparator.contains, [
        _value('contains'),
      ], format: format);
    }

    return Answered(name, format);
  }

  String _value(String after) {
    final token = _next;
    final isValue =
        token.kind == _Kind.text ||
        (token.kind == _Kind.word && !conditionKeywords.contains(token.text));
    if (!isValue) {
      throw ConditionFormatException(
        'Expected a value after "$after", not ${token.shown}. Quote a value '
        'that contains spaces or is one of: and, or, not, in, contains.',
      );
    }
    _pos++;
    return token.text;
  }

  bool _keyword(String word) {
    if (_next.kind != _Kind.word || _next.text != word) return false;
    _pos++;
    return true;
  }

  bool _take(_Kind kind) {
    if (_next.kind != kind) return false;
    _pos++;
    return true;
  }

  void _expect(_Kind kind, String what) {
    if (!_take(kind)) {
      throw ConditionFormatException('Expected $what, not ${_next.shown}.');
    }
  }
}
