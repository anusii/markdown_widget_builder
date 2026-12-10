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

import 'package:markdown_widget_builder/src/logic/condition.dart';
import 'package:markdown_widget_builder/src/logic/sections.dart';
import 'package:markdown_widget_builder/src/logic/set_rule.dart';
import 'package:markdown_widget_builder/src/model/input_info.dart';
import 'package:markdown_widget_builder/src/model/input_type.dart';
import 'package:markdown_widget_builder/src/model/input_value.dart';

/// Everything a survey remembers between rebuilds: the answers, and what the
/// latest parse found (inputs, sections, rules and required inputs).
///
/// One instance lives as long as its `MarkdownWidgetBuilder`. The content is
/// parsed again on every rebuild; [beginParse] clears what the parse
/// rebuilds, while answers are kept.
///
/// Nothing here is switched on or off by hand: whether a section is open,
/// and so whether its inputs count, is worked out from the answers whenever
/// it is asked. A change to one answer may change others through the rules
/// the parse found; see [update].

class SurveyState implements ConditionScope {
  // Answers keyed by input name; see `input_value.dart` for their types.

  final Map<String, Object?> _values = {};

  // Inputs the user (or a rule) has changed at least once.

  final Set<String> _touched = {};

  // Every input in the document and its type, found before rendering so
  // that commands may refer to inputs written further down.

  final Map<String, InputType> _declared = {};

  // Inputs rendered by the latest parse, in document order.

  final Map<String, InputInfo> _inputs = {};

  final Sections _sections = Sections();

  final List<SetRule> _rules = [];

  /// Names listed in any button block. These inputs show "(Required)".

  final Set<String> requiredNames = {};

  /// Names that failed the most recent validation.

  final Set<String> invalidNames = {};

  /// Clears what the parser rebuilds. Answers are kept.

  void beginParse() {
    requiredNames.clear();
    _declared.clear();
    _inputs.clear();
    _sections.clear();
    _rules.clear();
  }

  // Inputs.

  /// Records that the document contains input [name] of [type].

  void declare(String name, InputType type) => _declared[name] ??= type;

  /// The type of input [name] if the document contains it, rendered or not.

  InputType? declaredType(String name) => _declared[name];

  /// Names of all inputs in the document.

  Iterable<String> get declaredNames => _declared.keys;

  /// Records input [name] of [type], found inside the sections in
  /// [sectionPath] and shown with [label], if any. Its value starts as
  /// [initial] the first time it is seen. Options of one group register the
  /// same input, and share its record.

  InputInfo register(
    String name,
    InputType type,
    List<String> sectionPath, {
    Object? initial,
    String? label,
  }) {
    _values.putIfAbsent(name, () => initial);
    return _inputs[name] ??= InputInfo(type, sectionPath, label: label);
  }

  /// How to refer to input [name] in messages: its label, or else its name.

  String describe(String name) => _inputs[name]?.label ?? name;

  /// The type of input [name], or null if the last parse did not render it.

  InputType? typeOf(String name) => _inputs[name]?.type;

  /// Names of all inputs rendered by the last parse, in document order.

  Iterable<String> get names => _inputs.keys;

  /// The current value of input [name].

  T? valueOf<T>(String name) => _values[name] as T?;

  bool isRequired(String name) => requiredNames.contains(name);

  bool isInvalid(String name) => invalidNames.contains(name);

  // Sections and rules.

  /// Opens the `%% Hidden` section [id] while [condition] holds.

  void linkSection(String id, Condition condition) =>
      _sections.link(id, condition);

  /// Adds a `%% Show` section open while [condition] holds; returns its key.

  String addSection(Condition condition) => _sections.add(condition);

  /// Whether the section [id] is open.

  bool isOpen(String id) => _sections.isOpen(id, this);

  /// Whether every section in [sectionPath] is open.

  bool isPathOpen(List<String> sectionPath) => sectionPath.every(isOpen);

  /// Whether input [name] sits inside a closed section. Such inputs are
  /// neither validated nor collected, and count as unanswered in conditions.

  bool isInactive(String name) =>
      !isPathOpen(_inputs[name]?.sectionPath ?? const []);

  void addRule(SetRule rule) => _rules.add(rule);

  @override
  Object? activeValue(String name) => isInactive(name) ? null : _values[name];

  // Changes.

  /// Stores a value entered by the user, then applies what follows from it:
  /// [SetRule]s fill in other inputs and options that are no longer offered
  /// are cleared, which may in turn set off further rules.
  ///
  /// Returns true if the survey must be rebuilt to show the change: a
  /// validation error was cleared, another input changed, or something on
  /// the page depends on this input. A text box needs no rebuild otherwise,
  /// as it shows what was typed.

  bool update(String name, Object? value) {
    _touched.add(name);
    final clearedError = invalidNames.remove(name);
    if (!_assign(name, value)) return clearedError;

    final changed = _react(name);
    return clearedError || changed.isNotEmpty || _isWatched(name);
  }

  /// Stores [value] and returns whether it differs from the old value.

  bool _assign(String name, Object? value) {
    if (sameValue(_values[name], value)) return false;
    _values[name] = value;
    return true;
  }

  /// Applies the rules and options that depend on input [changed], and
  /// those that depend on what they change in turn. Each rule runs at most
  /// once, so rules that set each other cannot loop. Returns the names of
  /// the inputs changed.

  Set<String> _react(String changed) {
    final queue = [changed];
    final fired = <SetRule>{};
    final updated = <String>{};

    void set(String name, Object? value, {required bool byRule}) {
      if (!_assign(name, value)) return;
      if (byRule) _touched.add(name);
      invalidNames.remove(name);
      updated.add(name);
      queue.add(name);
    }

    while (queue.isNotEmpty) {
      final name = queue.removeAt(0);

      for (final rule in _rules) {
        if (fired.contains(rule) || !rule.triggers.contains(name)) continue;
        if (!isPathOpen(rule.sectionPath)) continue;
        if (!(rule.when?.holds(this) ?? true)) continue;
        fired.add(rule);
        final target = _inputs[rule.target];
        final next = target?.valueFrom(rule.value.render(this), this);
        if (next != null) set(rule.target, next.value, byRule: true);
      }

      for (final MapEntry(key: input, value: info) in _inputs.entries) {
        if (!info.choicesDependOn(name)) continue;
        final pruned = info.prune(_values[input], this);
        if (pruned != null) set(input, pruned.value, byRule: false);
      }
    }
    return updated;
  }

  /// Whether a section, rule or list of options depends on input [name].

  bool _isWatched(String name) =>
      _sections.dependOn(name) ||
      _rules.any((rule) => rule.triggers.contains(name)) ||
      _inputs.values.any((info) => info.choicesDependOn(name));

  // Answers.

  /// Whether input [name] holds an answer.

  bool hasAnswer(String name) {
    final type = typeOf(name);
    if (type == null) return false;
    if (type.needsInteraction && !_touched.contains(name)) return false;
    return responseOf(_values[name]) != null;
  }

  /// Checks the [required] inputs and records the unanswered ones in
  /// [invalidNames]. Inputs inside closed sections and names that match no
  /// input are skipped. Returns the unanswered names.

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
        if (!isInactive(name) && responseOf(_values[name]) != null)
          name: responseOf(_values[name]),
    };
  }
}
