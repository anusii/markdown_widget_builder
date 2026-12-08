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

import 'package:markdown_widget_builder/src/model/input_type.dart';
import 'package:markdown_widget_builder/src/model/survey_config.dart';
import 'package:markdown_widget_builder/src/model/survey_state.dart';
import 'package:markdown_widget_builder/src/parser/page_accumulator.dart';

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

  const ParamSpec(this.name, {this.required = false, this.fallback});
}

// Names and ids: letters (of any script), digits, `_`, `-` and `.`.

final RegExp _identifier = RegExp(r'^[\p{L}\p{N}_.\-]+$', unicode: true);
final RegExp _notIdentifier = RegExp(r'[^\p{L}\p{N}_.\-]+', unicode: true);

/// Whether [text] is a valid input name or hidden-section id.

bool isIdentifier(String text) => _identifier.hasMatch(text);

/// Renders one use of a command into [CommandContext.page].

typedef CommandRenderer = void Function(CommandContext ctx, Invocation call);

/// Everything the parser needs to know about one command.
///
/// To add a command, create a definition and add it to the registry in
/// `registry.dart`. Nothing else needs to change.

class CommandDefinition {
  /// The name written after `%%`. For a block this is the name without the
  /// `-Begin` and `-End` suffixes.

  final String name;

  /// Parameters in positional order.

  final List<ParamSpec> params;

  /// Whether the command is a block written as `Name-Begin` ... `Name-End`.

  final bool isBlock;

  /// Blocks with the same kind close each other. By default this is [name];
  /// all heading blocks of one level share a kind, so `%% H1Left-Begin` may
  /// be closed by `%% H1-End`.

  final String blockKind;

  /// Whether the command reads the `- item` lines directly below it, which
  /// then arrive in [Invocation.listBelow].

  final bool readsListBelow;

  /// Runs over the whole document before anything is rendered, e.g. to learn
  /// which inputs are required.

  final void Function(SurveyState state, Invocation call)? prepare;

  final CommandRenderer render;

  const CommandDefinition(
    this.name, {
    this.params = const [],
    this.readsListBelow = false,
    this.prepare,
    required this.render,
  }) : isBlock = false,
       blockKind = name;

  const CommandDefinition.block(
    this.name, {
    this.params = const [],
    String? blockKind,
    this.prepare,
    required this.render,
  }) : isBlock = true,
       blockKind = blockKind ?? name,
       readsListBelow = false;

  /// How the command is written, e.g. `%% Slider(name, [min], ...)`.

  String get usage {
    final suffix = isBlock ? '-Begin' : '';
    final list = params.map((p) => p.required ? p.name : '[${p.name}]');
    return '%% $name$suffix(${list.join(', ')})';
  }
}

/// One use of a command in the markdown, with its arguments bound to the
/// command's parameters.

class Invocation {
  final Map<String, String> args;

  /// The text between `-Begin` and `-End`, for a block.

  final String body;

  /// The `- item` lines below the command, if it reads them.

  final List<String> listBelow;

  const Invocation(this.args, {this.body = '', this.listBelow = const []});

  /// The value of [key], or null when it is omitted and has no fallback.

  String? operator [](String key) => args[key];

  /// The value of [key], which must not be blank.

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

  /// The number in [key], which must be greater than 0 when given.

  double? positiveNumber(String key) {
    final value = number(key);
    if (value != null && value <= 0) {
      throw CommandError('"$key" must be greater than 0.');
    }
    return value;
  }
}

/// What a command can see and do while it is rendered.

class CommandContext {
  final BuildContext context;
  final SurveyState state;
  final SurveyConfig config;

  /// Rebuilds the survey so that it reflects the latest state.

  final VoidCallback rebuild;

  /// Ids of the hidden sections enclosing the command, outermost first.

  final List<String> hiddenPath;

  /// Where rendered widgets go.

  final PageAccumulator page;

  /// Parses the content of a hidden section and returns its widgets.

  final List<Widget> Function(String hiddenId, String content) parseHidden;

  bool _stopped = false;

  CommandContext({
    required this.context,
    required this.state,
    required this.config,
    required this.rebuild,
    required this.hiddenPath,
    required this.page,
    required this.parseHidden,
  });

  bool get isTopLevel => hiddenPath.isEmpty;

  /// Whether a command asked to ignore the rest of the content.

  bool get stopped => _stopped;

  /// Ignores the rest of the content.

  void stop() => _stopped = true;

  /// Registers input [name] of [type]. A name may be reused only by the same
  /// type of input, e.g. by the options of one radio group.

  void registerInput(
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
    state.register(name, type, hiddenPath, initial: initial, label: label);
  }

  /// Stores a value entered by the user and rebuilds. A text field passes
  /// [always] false, so that it rebuilds only to clear an error message.

  void update(String name, Object? value, {bool always = true}) {
    final clearedError = state.update(name, value);
    if (always || clearedError) rebuild();
  }
}
