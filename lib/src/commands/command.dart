/// The building blocks of a command definition.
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

import 'package:flutter/widgets.dart';

import 'package:markdown_widget_builder/src/logic/condition.dart';
import 'package:markdown_widget_builder/src/logic/condition_parser.dart';
import 'package:markdown_widget_builder/src/model/cell_width.dart';
import 'package:markdown_widget_builder/src/model/input_info.dart';
import 'package:markdown_widget_builder/src/model/input_type.dart';
import 'package:markdown_widget_builder/src/model/input_value.dart';
import 'package:markdown_widget_builder/src/model/survey_config.dart';
import 'package:markdown_widget_builder/src/model/survey_state.dart';
import 'package:markdown_widget_builder/src/parser/page_accumulator.dart';
import 'package:markdown_widget_builder/src/utils/colour.dart';
import 'package:markdown_widget_builder/src/utils/identifier.dart';
import 'package:markdown_widget_builder/src/utils/parse_time_string.dart';
import 'package:markdown_widget_builder/src/widgets/confirm_dialog.dart';

export 'package:markdown_widget_builder/src/utils/identifier.dart'
    show isIdentifier;

/// A problem with a command, shown to the author next to its source.

class CommandError implements Exception {
  final String message;

  const CommandError(this.message);

  @override
  String toString() => message;
}

/// One parameter of a command.

class ParamSpec {
  final String name;
  final bool required;

  /// The value used when the parameter is omitted.

  final String? fallback;

  /// Whether the value must be written in quotes. File names are, so that
  /// spaces, commas, brackets and `=` in them are always read as part of
  /// the name.

  final bool quoted;

  const ParamSpec(
    this.name, {
    this.required = false,
    this.fallback,
    this.quoted = false,
  });

  /// How the parameter is written in [CommandDefinition.usage].

  String get usage {
    final text = quoted ? '"$name"' : name;
    return required ? text : '[$text]';
  }
}

final RegExp _notIdentifier = RegExp('[^$nameChars]+', unicode: true);

/// The `yes` or `no` in parameter [key] of [call] as a bool, or false when
/// it is omitted.

bool yesOrNo(Invocation call, String key) =>
    call.choice(key, const {'yes': true, 'no': false}) ?? false;

/// The widgets of [pages], the parsed body of the block named [block]. A
/// block cannot be split across pages, so a page break in it is a
/// [CommandError].

List<Widget> onePage(List<List<Widget>> pages, String block) {
  if (pages.length > 1) {
    throw CommandError(
      '"%% PageBreak" cannot be used between "%% $block-Begin" and '
      '"%% $block-End".',
    );
  }
  return pages.isEmpty ? const [] : pages.single;
}

/// Throws a [CommandError] for the first of [names] that names no input
/// known to [state], suggesting a name that differs only in case, if any.

void requireNames(SurveyState state, Iterable<String> names) {
  for (final name in names) {
    if (state.declaredType(name) != null) continue;
    final similar = sameButCase(name, state.declaredNames);
    throw CommandError(
      'No input is named "$name".'
      '${similar == null ? '' : ' Did you mean "$similar"?'}'
      ' Names are case-sensitive.',
    );
  }
}

/// Checks that [parent], the parent of the list or dropdown [name], is
/// another input of the document. [what], such as `dropdown`, names the
/// command in the error message.

void requireParent(
  CommandContext ctx,
  String name,
  String parent, {
  required String what,
}) {
  if (parent == name) throw CommandError('A $what cannot be its own parent.');
  ctx.requireInputs([parent]);
}

/// [words] joined as a list in a sentence: `a, b or c`.

String wordList(Iterable<String> words) {
  final list = words.toList();
  return list.length < 2
      ? list.join()
      : '${list.sublist(0, list.length - 1).join(', ')} or ${list.last}';
}

/// Renders one use of a command into [CommandContext.page].

typedef CommandRenderer = void Function(CommandContext ctx, Invocation call);

/// Everything the parser needs to know about one command.
///
/// To add a command, create a definition and add it to one of the lists
/// that `registry.dart` gathers. Nothing else needs to change.

class CommandDefinition {
  /// The name written after `%%`. For a block this is the name without the
  /// `-Begin` and `-End` suffixes.

  final String name;

  /// Parameters in positional order.

  final List<ParamSpec> params;

  /// Whether the command is a block written as `Name-Begin` ... `Name-End`.
  ///
  /// A command is a block when it wraps something that does not fit in its
  /// arguments: several lines of content (a description or conditional
  /// section) or a list (menu items, dropdown options or required inputs).
  /// Anything that fits on one line, such as a heading, is a one-line
  /// command.

  final bool isBlock;

  /// Whether the body of a block holds commands that are run, as in a
  /// section or a row, rather than text or a list, whose `%%` lines are
  /// never commands.

  final bool parsesBody;

  /// The kind of input the command creates, if any. The input's name is its
  /// `name` parameter. Every input is known before anything is rendered, so
  /// that a condition or rule may refer to an input further down.

  final InputType? input;

  /// Runs for each use of the command before anything in the document is
  /// rendered, for example to learn which inputs are required.

  final void Function(SurveyState state, Invocation call)? prepare;

  final CommandRenderer render;

  const CommandDefinition(
    this.name, {
    this.params = const [],
    this.input,
    this.prepare,
    required this.render,
  }) : isBlock = false,
       parsesBody = false;

  const CommandDefinition.block(
    this.name, {
    this.params = const [],
    this.parsesBody = false,
    this.input,
    this.prepare,
    required this.render,
  }) : isBlock = true;

  /// How the command is written, e.g. `%% Slider(name, [min], ...)` or
  /// `%% Image("file", [width], [height])`.

  String get usage {
    final suffix = isBlock ? '-Begin' : '';
    final list = params.map((p) => p.usage);
    return '%% $name$suffix(${list.join(', ')})';
  }
}

/// One use of a command in the markdown, with its arguments bound to the
/// command's parameters.

class Invocation {
  final Map<String, String> args;

  /// The text between `-Begin` and `-End`, for a block.

  final String body;

  const Invocation(this.args, {this.body = ''});

  /// The value of [key], or null when it is omitted and has no fallback.

  String? operator [](String key) => args[key];

  /// The value of [key], trimmed, which must not be blank.

  String text(String key) {
    final value = args[key]?.trim() ?? '';
    if (value.isEmpty) throw CommandError('"$key" must not be empty.');
    return value;
  }

  /// The name or id in [key]. It may contain only letters, digits, `_`, `-`
  /// and `.`, so that it never needs quotes and is safe as a JSON key.

  String identifier(String key) {
    final value = text(key);
    if (isIdentifier(value)) return value;

    final suggestion = value
        .replaceAll(_notIdentifier, '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    throw CommandError(
      '"$key" may contain only letters, digits, "_", "-" and ".", '
      'not "$value".'
      '${suggestion.isEmpty ? '' : ' Try "$suggestion".'}',
    );
  }

  /// The value of [options] named by the word in [key], or null when it is
  /// omitted. An unknown word is reported as an unknown [what], when given,
  /// such as "button type".

  T? choice<T>(String key, Map<String, T> options, {String? what}) {
    final raw = args[key];
    if (raw == null) return null;
    final word = raw.trim();
    if (options.containsKey(word)) return options[word];
    final words = wordList(options.keys);
    throw CommandError(
      what == null
          ? '"$key" must be $words, not "$word".'
          : 'Unknown $what "$word". Use $words.',
    );
  }

  /// The value in [values] whose name is the word in [key], or null when it
  /// is omitted. See [choice].

  T? named<T extends Enum>(String key, List<T> values, {String? what}) =>
      choice(key, values.asNameMap(), what: what);

  /// The number in [key], or null when it is omitted.

  double? number(String key) {
    final raw = args[key];
    if (raw == null) return null;
    final value = double.tryParse(raw.trim());
    if (value == null || !value.isFinite) {
      throw CommandError('"$key" must be a number, not "$raw".');
    }
    return value;
  }

  /// The whole number, 0 or more, in [key], or null when it is omitted.

  int? wholeNumber(String key) {
    final raw = args[key];
    if (raw == null) return null;
    final value = int.tryParse(raw.trim());
    if (value == null || value < 0) {
      throw CommandError('"$key" must be a whole number, not "$raw".');
    }
    return value;
  }

  /// The colour in [key], or null when it is omitted.

  Color? colour(String key) {
    final raw = args[key];
    if (raw == null) return null;
    return parseColour(raw) ??
        (throw CommandError(
          '"$key" must be a colour written as #rrggbb, #rgb or #aarrggbb, '
          'such as #eef7ec, not "$raw".',
        ));
  }

  /// The length of time in [key], in seconds, or null when it is omitted.

  int? duration(String key) {
    final raw = args[key];
    if (raw == null) return null;
    return parseTimeString(raw) ??
        (throw CommandError(
          'Invalid time "$raw". Write it like 1h30m, 45m, 30s or 90.',
        ));
  }

  /// The number in [key], which must be greater than 0 when given.

  double? positiveNumber(String key) {
    final value = number(key);
    if (value != null && value <= 0) {
      throw CommandError('"$key" must be greater than 0.');
    }
    return value;
  }

  /// The width in [key], written as `50%`, `200px`, `200` or `auto`, or
  /// null when it is omitted.

  CellWidth? width(String key) {
    final raw = args[key];
    if (raw == null) return null;
    return CellWidth.tryParse(raw) ??
        (throw CommandError(
          'Invalid $key "$raw". Write it like 50%, 200px or auto; a '
          'percentage may be at most 100%.',
        ));
  }

  /// The condition in [key], such as `smoker == yes`, or null when it is
  /// omitted. See `condition_parser.dart` for how conditions are written.

  Condition? condition(String key) {
    final raw = args[key];
    if (raw == null) return null;
    try {
      return parseCondition(raw);
    } on ConditionFormatException catch (e) {
      throw CommandError('Invalid condition "$raw" in "$key": ${e.message}');
    }
  }

  /// The length in logical pixels in [key], written as `16` or `16px`, or
  /// null when it is omitted.

  double? pixels(String key) {
    final raw = args[key];
    if (raw == null) return null;
    return tryParsePixels(raw) ??
        (throw CommandError(
          '"$key" must be a number of pixels, such as 16 or 16px, '
          'not "$raw".',
        ));
  }
}

/// Parses content nested inside a command and returns its pages. The
/// content belongs to the section [sectionId], if given, and sits directly
/// in a row if [inRow] is true.

typedef NestedParser = List<List<Widget>> Function(
  String content, {
  String? sectionId,
  bool inRow,
});

/// Parses [content] as one record of a `%% Repeat`, answered in [state],
/// and returns its pages.

typedef RecordParser = List<List<Widget>> Function(
  String content,
  SurveyState state,
);

/// What a command can see and do while it is rendered.

class CommandContext {
  final BuildContext context;
  final SurveyState state;
  final SurveyConfig config;

  /// Rebuilds the survey so that it reflects the latest state.

  final VoidCallback rebuild;

  /// Ids of the sections (`%% Hidden` or `%% Show`) enclosing the command,
  /// outermost first.

  final List<String> sectionPath;

  /// Where rendered widgets go.

  final PageAccumulator page;

  /// Whether the command is in the document itself rather than nested in
  /// a block such as a section or a row.

  final bool isTopLevel;

  /// Whether the command sits directly in a row (`%% Row-Begin` ...
  /// `%% Row-End`), where each widget becomes one item of the row.

  final bool inRow;

  /// Parses content nested inside the command, such as the body of a
  /// section, a row or a cell.

  final NestedParser parseNested;

  /// Parses the body of a `%% Repeat` for one of its records.

  final RecordParser parseRecord;

  bool _stopped = false;

  CommandContext({
    required this.context,
    required this.state,
    required this.config,
    required this.rebuild,
    required this.sectionPath,
    required this.page,
    required this.parseNested,
    required this.parseRecord,
    this.isTopLevel = true,
    this.inRow = false,
  });

  /// Whether a command asked to ignore the rest of the content.

  bool get stopped => _stopped;

  /// Ignores the rest of the content.

  void stop() => _stopped = true;

  /// Registers input [name] of [type] and returns its record. A name may be
  /// reused only by the same type of input, e.g. by the options of one radio
  /// group.

  InputInfo registerInput(
    String name,
    InputType type, {
    Object? initial,
    String? label,
  }) {
    final existing = state.typeOf(name);
    if (existing != null && existing != type) {
      throw CommandError(
        'The name "$name" is already used by "%% ${existing.command}".',
      );
    }
    return state.register(
      name,
      type,
      sectionPath,
      initial: initial,
      label: label,
    );
  }

  /// Checks that each of [names] is the name of an input in the document.

  void requireInputs(Iterable<String> names) => requireNames(state, names);

  /// Stores a value entered by the user and rebuilds. With [always] false,
  /// as a text field passes, it rebuilds only when that clears an error
  /// message.

  void update(String name, Object? value, {bool always = true}) {
    final clearedError = state.update(name, value);
    if (always || clearedError) rebuild();
  }

  /// Stores a value chosen by the user, as [update] does, after asking any
  /// `%% Confirm` question that guards input [name]. If the user declines,
  /// the answer stays as it was and the input shows it again.

  Future<void> change(String name, Object? value) async {
    if (!sameValue(state.valueOf<Object?>(name), value)) {
      for (final confirmation in state.confirmationsFor(name)) {
        if (!context.mounted) return;
        if (!await askToConfirm(context, confirmation)) {
          state.revise(name);
          rebuild();
          return;
        }
      }
    }
    update(name, value);
  }

  /// A key for the widget of input [name] that changes when a change to it
  /// is undone, so that a widget holding what was chosen shows the answer
  /// again.

  Key inputKey(String name) =>
      ValueKey<String>('$name#${state.revisionOf(name)}');
}
