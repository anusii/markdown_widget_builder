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

import 'package:markdown_widget_builder/src/logic/assignment.dart';
import 'package:markdown_widget_builder/src/logic/condition.dart';
import 'package:markdown_widget_builder/src/logic/confirmation.dart';
import 'package:markdown_widget_builder/src/logic/review.dart';
import 'package:markdown_widget_builder/src/logic/sections.dart';
import 'package:markdown_widget_builder/src/logic/set_rule.dart';
import 'package:markdown_widget_builder/src/model/input_info.dart';
import 'package:markdown_widget_builder/src/model/input_type.dart';
import 'package:markdown_widget_builder/src/model/input_value.dart';
import 'package:markdown_widget_builder/src/model/named_list.dart';
import 'package:markdown_widget_builder/src/model/repeat_value.dart';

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
  /// A survey, or with [outer] one record of a `%% Repeat` in [outer].

  SurveyState({this.outer});

  /// For a record of a `%% Repeat`, the survey holding it. A name the
  /// record does not declare is looked up there, so that a question in a
  /// record may depend on an answer outside it, such as the site.

  final SurveyState? outer;

  // For a record, tells the survey holding it that an answer in the record
  // changed. Returns whether that needs the survey to be rebuilt.

  bool Function()? _onRecordChanged;

  // Numbers the records this survey makes, so that each has its own widgets.

  int _nextRecordId = 0;

  // Answers keyed by input name; see `input_value.dart` for their types.

  final Map<String, Object?> _values = {};

  // Inputs given an answer by the user, a rule, [preset] or [give].

  final Set<String> _touched = {};

  /// Whether the user, or a rule they set off, has changed any answer.
  /// Answers from [preset] and [give] count as the user's.

  bool get isTouched => _touched.isNotEmpty || _preset.isNotEmpty;

  // Inputs whose default has been given, which is done only once.

  final Set<String> _defaulted = {};

  // Inputs whose answers are shown elsewhere, as in a note or the title of
  // a record, so that a change to them must rebuild the survey.

  final Set<String> _watched = {};

  // Every input in the document and its type, found before rendering so
  // that commands may refer to inputs written further down.

  final Map<String, InputType> _declared = {};

  // Inputs rendered by the latest parse, in document order.

  final Map<String, InputInfo> _inputs = {};

  final Sections _sections = Sections();

  final List<SetRule> _rules = [];

  // `%% List` blocks, by name, and `%% Confirm` questions, by the input
  // they guard. Both are found by the parse.

  final Map<String, NamedList> _lists = {};
  final Map<String, List<Confirmation>> _confirmations = {};

  // `%% Review` blocks, by name, found before anything is rendered so that
  // a button may name one written further down.

  final Map<String, Review> _reviews = {};

  // How many times each input has been put back after a change the user
  // thought better of. Widgets that hold what was chosen themselves, such
  // as a dropdown, are keyed by it so that they show the answer again.

  final Map<String, int> _revisions = {};

  /// Names that a button requires, unless it says `mark=no`. These inputs
  /// show "(Required)".

  final Set<String> requiredNames = {};

  /// Names that failed the most recent validation.

  final Set<String> invalidNames = {};

  // Answers the survey starts with, given by the app as the output writes
  // them. Each is held here until the parse declares its input, and so says
  // what type of value it must become; see [preset].

  final Map<String, Object?> _preset = {};

  /// Called after any answer changes, whether the user changed it or a rule
  /// or a change of options did. It is not called for answers given by
  /// [preset] or taken up by [takeGiven].

  void Function()? onChanged;

  /// Starts the survey with [responses]: answers keyed by input name and
  /// written as the output writes them, e.g. the output of an earlier
  /// session. An answer is taken up when the parse first declares its
  /// input, unless the input already holds an answer by then, and counts as
  /// given by the user. Answers that match no input, or cannot be read as a
  /// value of their input, are ignored. Rules do not run for them.

  void preset(Map<String, Object?> responses) => _preset.addAll(responses);

  // Answers the app gives while the survey runs, waiting for their inputs
  // to be rendered; see [give].

  final Map<String, Object?> _given = {};

  /// Gives inputs answers from the app while the survey runs, written as
  /// the output writes them: e.g. a `%% Variable` holding what the app has
  /// already saved, for conditions to test. Each is taken up by
  /// [takeGiven], and sets off rules as an answer the user gave would.

  void give(Map<String, Object?> values) => _given.addAll(values);

  /// Takes up the answers [give] holds for inputs the last parse rendered.
  /// Returns whether any answer changed, in which case the survey must be
  /// parsed again to show it, and the app told.

  bool takeGiven() {
    var changed = false;
    for (final name in [..._given.keys]) {
      final info = _inputs[name];
      if (info == null) continue;
      final read = _read(name, info.type, _given.remove(name));
      if (read == null || !_assign(name, read.value)) continue;
      _touched.add(name);
      invalidNames.remove(name);
      _react(name);
      changed = true;
    }
    return changed;
  }

  /// Clears what the parser rebuilds. Answers are kept.

  void beginParse() {
    requiredNames.clear();
    _watched.clear();
    _declared.clear();
    _inputs.clear();
    _sections.clear();
    _rules.clear();
    _lists.clear();
    _confirmations.clear();
    _reviews.clear();
  }

  // Lists.

  /// Records the `%% List` [list], found before anything is rendered.

  void defineList(NamedList list) => _lists[list.name] ??= list;

  /// The `%% List` called [name], if the document has one.

  NamedList? listNamed(String name) => _lists[name];

  /// Names of all lists in the document.

  Iterable<String> get listNames => _lists.keys;

  // Reviews.

  /// Records the `%% Review` [review].

  void defineReview(Review review) => _reviews[review.name] ??= review;

  /// The `%% Review` called [name], if the document has one.

  Review? reviewNamed(String name) => _reviews[name];

  // Questions asked before a change.

  /// Asks [confirmation] before input [name] changes.

  void addConfirmation(String name, Confirmation confirmation) =>
      _confirmations.putIfAbsent(name, () => []).add(confirmation);

  /// The questions to ask, for the answers as they stand, before input
  /// [name] changes.

  List<Confirmation> confirmationsFor(String name) => [
    for (final each in _confirmations[name] ?? const <Confirmation>[])
      if (each.appliesIn(this)) each,
  ];

  /// Notes that a change to input [name] was not made, so that its widget
  /// shows the answer as it stands again.

  void revise(String name) => _revisions[name] = revisionOf(name) + 1;

  /// How many times input [name] has been put back; see [revise].

  int revisionOf(String name) => _revisions[name] ?? 0;

  // Inputs.

  /// Records that the document contains input [name] of [type].

  void declare(String name, InputType type) {
    _declared[name] ??= type;
    _takePreset(name, _declared[name]!);
  }

  /// Stores the answer [preset] gives input [name], if any, as a value of
  /// [type]. It is taken only once, so a later parse keeps what the user
  /// has entered since.

  void _takePreset(String name, InputType type) {
    if (!_preset.containsKey(name)) return;
    final response = _preset.remove(name);
    if (_values.containsKey(name)) return;
    final read = _read(name, type, response);
    if (read == null) return;
    _values[name] = read.value;
    _touched.add(name);
  }

  /// The value input [name] of [type] holds when given [response], an
  /// answer as the output writes it, or null when it cannot be read. The
  /// records of a repeat each become a survey state of their own.

  ({Object? value})? _read(String name, InputType type, Object? response) {
    if (type != InputType.repeat) return valueFromResponse(type, response);
    if (response == null || response is String && response.trim().isEmpty) {
      return (value: null);
    }
    if (response is! List) return null;
    return (
      value: RepeatValue([
        for (final each in response)
          if (each is Map) newRecord(name, Map<String, Object?>.from(each)),
      ]),
    );
  }

  /// A record of the `%% Repeat` [name], starting with the answers in
  /// [preset], if any. Its changes are passed on to this survey.

  RepeatRecord newRecord(String name, [Map<String, Object?>? preset]) {
    final state = SurveyState(outer: this);
    if (preset != null) state.preset(preset);
    state._onRecordChanged = () => _recordChanged(name);
    return RepeatRecord(_nextRecordId++, state);
  }

  /// The type of input [name] if the document contains it, rendered or not.
  /// A record looks for an input it does not have in the survey holding it.

  InputType? declaredType(String name) =>
      _declared[name] ?? outer?.declaredType(name);

  /// Gives input [name] the [value] it starts with, as `value=` or
  /// `checked=yes` asks, unless it already holds an answer. A default is
  /// given only once, so that the user may clear it.

  void applyDefault(String name, Object? value) {
    if (!_defaulted.add(name)) return;
    if (_touched.contains(name) || responseOf(_values[name]) != null) return;
    _values[name] = value;
  }

  /// Notes that the answers to [names] are shown, as in a note, so that a
  /// change to any of them rebuilds the survey.

  void watch(Iterable<String> names) => _watched.addAll(names);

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

  /// Whether this survey answers [name] itself, rather than a record
  /// leaving it to the survey holding it.

  bool _owns(String name) =>
      outer == null || _declared.containsKey(name) || _inputs.containsKey(name);

  @override
  Object? activeValue(String name) {
    if (!_owns(name)) return outer!.activeValue(name);
    if (isInactive(name)) return null;
    final compute = _inputs[name]?.compute;
    return compute == null ? _values[name] : compute(this);
  }

  @override
  String? format(String name, String format) {
    if (!_owns(name)) return outer!.format(name, format);
    return _inputs[name]?.format?.call(activeValue(name), format, this);
  }

  // Changes.

  /// Stores a value entered by the user, then applies what follows from it:
  /// [SetRule]s fill in other inputs and options that are no longer offered
  /// are cleared, which may in turn set off further rules.
  ///
  /// Returns true if the survey must be rebuilt to show the change: a
  /// validation error was cleared, another input changed, something on the
  /// page depends on this input, or, in a record, the survey holding it
  /// needs rebuilding. A text box needs no rebuild otherwise, as it shows
  /// what was typed.

  bool update(String name, Object? value) {
    _touched.add(name);
    final clearedError = invalidNames.remove(name);
    if (!_assign(name, value)) return clearedError;

    final changed = _react(name);
    final outerNeedsRebuild = _onRecordChanged?.call() ?? false;
    onChanged?.call();
    return clearedError ||
        changed.isNotEmpty ||
        _isWatched(name) ||
        outerNeedsRebuild;
  }

  /// An answer in a record of the repeat [name] changed: applies what
  /// follows from it here, and passes the change on. Returns whether the
  /// survey must be rebuilt.

  bool _recordChanged(String name) {
    _touched.add(name);
    final changed = _react(name);
    final outerNeedsRebuild = _onRecordChanged?.call() ?? false;
    onChanged?.call();
    return changed.isNotEmpty || _isWatched(name) || outerNeedsRebuild;
  }

  /// Applies, in a record, what follows from a change to input [name] of
  /// the survey holding it. Returns the names of the inputs changed.

  Set<String> _reactToOuter(String name) => _owns(name) ? {} : _react(name);

  /// The records of every repeat, for passing changes on.

  Iterable<RepeatRecord> get _records sync* {
    for (final value in _values.values) {
      if (value is RepeatValue) yield* value.records;
    }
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

      // Records may depend on the answer too, as a list of trees on the
      // site; a record that changes changes its repeat.

      for (final MapEntry(key: input, value: value) in [..._values.entries]) {
        if (value is! RepeatValue || input == name) continue;
        var recordChanged = false;
        for (final record in value.records) {
          if (record.state._reactToOuter(name).isNotEmpty) {
            recordChanged = true;
          }
        }
        if (recordChanged && updated.add(input)) queue.add(input);
      }
    }
    return updated;
  }

  /// Whether a change to input [name] must rebuild the survey: its answer
  /// is shown elsewhere, or a section, rule, list of options or record
  /// depends on it.
  ///
  /// A value worked out from [name], as `%% Variable(calculate=...)` is,
  /// changes with it, so what depends on that value counts too.

  bool _isWatched(String name) {
    final names = {
      name,
      for (final MapEntry(key: input, value: info) in _inputs.entries)
        if (info.dependsOn.contains(name)) input,
    };
    return names.any(
          (name) =>
              _watched.contains(name) ||
              _sections.dependOn(name) ||
              _rules.any((rule) => rule.triggers.contains(name)) ||
              _inputs.values.any((info) => info.choicesDependOn(name)),
        ) ||
        _records.any((record) => record.state._isWatched(name));
  }

  // Answers.

  /// Whether input [name] holds an answer.

  bool hasAnswer(String name) {
    final type = typeOf(name);
    if (type == null) return false;
    if (type.needsInteraction && !_touched.contains(name)) return false;

    // A time counts once it is complete.

    if (type == InputType.time) {
      return parseTime('${_values[name] ?? ''}') != null;
    }
    return responseOf(_values[name]) != null;
  }

  /// Gives each input its value in [assignments], worked out from the
  /// answers and the clock as they stand when called, as if the user had
  /// entered it, so that rules and options follow. An assignment whose
  /// condition does not hold, a value an input cannot take, or an input not
  /// rendered, is skipped. Values lose surrounding spaces.

  void assign(List<Assignment> assignments) {
    final now = DateTime.now();
    final texts = [
      for (final each in assignments)
        if (each.when?.holds(this) ?? true)
          (each.name, each.value.render(this, now: now).trim()),
    ];
    for (final (name, text) in texts) {
      final next = _inputs[name]?.valueFrom(text, this);
      if (next != null) update(name, next.value);
    }
  }

  /// Stores [value] for input [name] as it is, without setting off rules
  /// or telling the app: e.g. a value a widget has only tidied up.

  void replace(String name, Object? value) => _values[name] = value;

  /// What is wrong with the answers of active inputs, beyond inputs left
  /// unanswered, in document order: e.g. a row added to a table of counts
  /// without a count.

  List<String> problems() => [
    for (final MapEntry(key: name, value: info) in _inputs.entries)
      if (!isInactive(name))
        if (info.problem?.call(_values[name]) case final String problem)
          problem,
  ];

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
    final responses = <String, dynamic>{};
    for (final MapEntry(key: name, value: info) in _inputs.entries) {
      if (isInactive(name)) continue;
      final value = info.compute?.call(this) ?? _values[name];
      final response = info.toResponse == null
          ? responseOf(value)
          : info.toResponse!(value, this);
      if (response != null) responses[name] = response;
    }
    return responses;
  }
}
