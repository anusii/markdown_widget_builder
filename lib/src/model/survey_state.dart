/// Responses and other state a survey keeps between rebuilds.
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

import 'package:markdown_widget_builder/src/model/input_type.dart';

/// Everything a survey remembers between rebuilds: the responses, which
/// hidden sections are open and which inputs are required or invalid.
///
/// One instance lives as long as its `MarkdownWidgetBuilder`. The content is
/// parsed again on every rebuild; [beginParse] clears what the parse
/// rebuilds, while responses are kept.

class SurveyState {
  // Responses keyed by input name. A text input holds a String, a slider a
  // double, a radio group or dropdown a String?, a checkbox group a
  // Set<String> and a calendar a DateTime?.

  final Map<String, Object?> _values = {};

  // Inputs the user has changed at least once.

  final Set<String> _touched = {};

  // Open state of each hidden section, keyed by its id.

  final Map<String, bool> _hiddenOpen = {};

  // Inputs found by the most recent parse, in document order, with the ids
  // of the hidden sections that enclose each of them (outermost first).

  final Map<String, InputType> _types = {};
  final Map<String, List<String>> _hiddenPaths = {};
  final Map<String, String> _labels = {};

  /// Names listed in any button block. These inputs show "(Required)".

  final Set<String> requiredNames = {};

  /// Names that failed the most recent validation.

  final Set<String> invalidNames = {};

  /// Clears what the parser rebuilds. Responses are kept.

  void beginParse() {
    requiredNames.clear();
    _types.clear();
    _hiddenPaths.clear();
    _labels.clear();
  }

  // Inputs.

  /// Records input [name] of [type], found inside the hidden sections in
  /// [hiddenPath] and shown with [label], if any. Its value starts as
  /// [initial] the first time it is seen.

  void register(
    String name,
    InputType type,
    List<String> hiddenPath, {
    Object? initial,
    String? label,
  }) {
    _types[name] = type;
    _hiddenPaths[name] = hiddenPath;
    if (label != null) _labels[name] = label;
    _values.putIfAbsent(name, () => initial);
  }

  /// How to refer to input [name] in messages: its label, or else its name.

  String describe(String name) => _labels[name] ?? name;

  /// The type of input [name], or null if the last parse did not find it.

  InputType? typeOf(String name) => _types[name];

  /// Names of all inputs found by the last parse, in document order.

  Iterable<String> get names => _types.keys;

  /// The current value of input [name].

  T? valueOf<T>(String name) => _values[name] as T?;

  /// Stores a value entered by the user. Returns true if this cleared a
  /// validation error, i.e. if the error message must be removed.

  bool update(String name, Object? value) {
    _values[name] = value;
    _touched.add(name);
    return invalidNames.remove(name);
  }

  bool isRequired(String name) => requiredNames.contains(name);

  bool isInvalid(String name) => invalidNames.contains(name);

  // Hidden sections.

  bool isOpen(String hiddenId) => _hiddenOpen[hiddenId] ?? false;

  void setOpen(String hiddenId, bool open) => _hiddenOpen[hiddenId] = open;

  /// Whether input [name] sits inside a hidden section that is closed. Such
  /// inputs are neither validated nor collected.

  bool isInactive(String name) =>
      (_hiddenPaths[name] ?? const []).any((id) => !isOpen(id));

  // Answers.

  /// Whether input [name] holds an answer.

  bool hasAnswer(String name) {
    final type = _types[name];
    if (type == null) return false;
    if (type.needsInteraction && !_touched.contains(name)) return false;
    return _response(_values[name]) != null;
  }

  /// Checks the [required] inputs and records the unanswered ones in
  /// [invalidNames]. Inputs inside closed hidden sections and names that
  /// match no input are skipped. Returns the unanswered names.

  List<String> validate(Iterable<String> required) {
    final missing = <String>[];
    for (final name in required) {
      if (typeOf(name) == null) continue;
      if (isInactive(name) || hasAnswer(name)) {
        invalidNames.remove(name);
      } else {
        invalidNames.add(name);
        missing.add(name);
      }
    }
    return missing;
  }

  /// The answers of all active inputs, keyed by name, in document order.
  /// Unanswered inputs are left out.

  Map<String, dynamic> responses() {
    return {
      for (final name in names)
        if (!isInactive(name) && _response(_values[name]) != null)
          name: _response(_values[name]),
    };
  }

  /// The JSON form of [value], or null when it is no answer.

  static Object? _response(Object? value) {
    return switch (value) {
      String text => text.trim().isEmpty ? null : text,
      Set<String> set => set.isEmpty ? null : set.toList(),
      DateTime date =>
        '${date.year}-${_twoDigits(date.month)}-'
            '${_twoDigits(date.day)}',
      _ => value,
    };
  }

  static String _twoDigits(int n) => n.toString().padLeft(2, '0');
}
