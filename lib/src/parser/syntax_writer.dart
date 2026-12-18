/// Writes commands, arguments and list items as the parser reads them.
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

import 'package:markdown_widget_builder/src/commands/command.dart';

/// The `%%` command of [definition] with [values], which the parser reads
/// back as the same values.
///
/// Required parameters before the first optional one are written by
/// position, and the others by name; an optional parameter that is null or
/// at its fallback is left out. For a block, [body] is written on the lines
/// between `-Begin` and `-End`.
///
/// Throws an [ArgumentError] if [values] names a parameter the command does
/// not have.

String writeCommand(
  CommandDefinition definition,
  Map<String, String?> values, {
  String body = '',
}) {
  for (final key in values.keys) {
    if (!definition.params.any((param) => param.name == key)) {
      throw ArgumentError.value(key, 'values', 'not a parameter');
    }
  }
  final args = <String>[];
  var byPosition = true;
  for (final param in definition.params) {
    final value = values[param.name];
    if (!param.required) byPosition = false;
    if (!param.required && (value == null || value == param.fallback)) {
      continue;
    }
    final text = writeArgument(value ?? '', quoted: param.quoted);
    args.add(byPosition ? text : '${param.name}=$text');
  }
  final name = definition.isBlock
      ? '${definition.name}-Begin'
      : definition.name;
  final head = args.isEmpty ? '%% $name' : '%% $name(${args.join(', ')})';
  if (!definition.isBlock) return head;
  return [
    head,
    if (body.isNotEmpty) body,
    '%% ${definition.name}-End',
  ].join('\n');
}

/// The line that `readActionLine` reads as [name] alone or, with a [value],
/// as setting [name] to that value, when the condition [when], if given,
/// holds. The value is quoted when it would otherwise be read
/// differently; a line break in it becomes a space.

String writeActionLine(String name, {String? value, String? when}) {
  if (value == null) return name;
  var text = _joinLines(value);
  final needsQuotes =
      text.isEmpty ||
      text.trim() != text ||
      text.startsWith('"') ||
      text.startsWith("'") ||
      RegExp(r'\bwhen\b').hasMatch(text);
  if (needsQuotes) {
    final quote = text.contains('"') ? "'" : '"';
    text = '$quote$text$quote';
  }
  final condition = when?.trim() ?? '';
  return condition.isEmpty ? '$name = $text' : '$name = $text when $condition';
}

/// [value] written as an argument of a command: as it is if the parser
/// reads it back unchanged, otherwise (or when [quoted]) in quotes, with
/// escapes.

String writeArgument(String value, {bool quoted = false}) {
  if (!quoted && !_needsQuotes(value)) return value;
  var text = value.replaceAll('\r\n', '\n').replaceAll(r'\', r'\\');
  final quote = text.contains('"') && !text.contains("'") ? "'" : '"';
  text = text.replaceAll('\n', r'\n');
  if (quote == '"') text = text.replaceAll('"', r'\"');
  return '$quote$text$quote';
}

/// A list item with [fields], written `text | key=value`, as
/// `parseItemFields` reads it. Line breaks become spaces. The text should
/// not itself hold ` | key=`, which would be read as a field.

String writeItemFields(String text, [Map<String, String> fields = const {}]) =>
    [
      _oneLine(text),
      for (final MapEntry(:key, :value) in fields.entries)
        '$key=${_oneLine(value)}',
    ].join(' | ');

// `word =`, which would be read as naming a parameter; `==` is not. A value
// that starts with `=` would join the `=` of `name=value` to make `==`.

final RegExp _namesParameter = RegExp(r'^(=|[A-Za-z][A-Za-z0-9_]*\s*=(?!=))');

// Text the scanner reads specially outside quotes, including runs of spaces,
// which it reads as one.

final RegExp _special = RegExp(r'[,\\\n\r\t]|%%|  ');

bool _needsQuotes(String value) {
  if (value.isEmpty || value.trim() != value) return true;
  if (value.startsWith('"') || value.startsWith("'")) return true;
  if (_special.hasMatch(value) || _namesParameter.hasMatch(value)) return true;
  var depth = 0;
  for (final c in value.split('')) {
    if (c == '(') depth++;
    if (c == ')') depth--;
    if (depth < 0) return true;
  }
  return depth != 0;
}

String _oneLine(String text) => _joinLines(text).trim();

String _joinLines(String text) => text.replaceAll(_lineBreak, ' ');

final RegExp _lineBreak = RegExp(r'\s*[\r\n]+\s*');
