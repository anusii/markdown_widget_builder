/// Button widget.
///
// Time-stamp: <Tuesday 2024-12-03 07:28:21 +1100 Graham Williams>
///
/// Copyright (C) 2024, Software Innovation Institute, ANU.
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

import 'package:material_ui/material_ui.dart';

import 'package:markdown_widget_builder/src/logic/assignment.dart';
import 'package:markdown_widget_builder/src/logic/confirmation.dart';
import 'package:markdown_widget_builder/src/logic/review.dart';
import 'package:markdown_widget_builder/src/logic/value_template.dart';
import 'package:markdown_widget_builder/src/model/button_action.dart';
import 'package:markdown_widget_builder/src/model/survey_config.dart';
import 'package:markdown_widget_builder/src/model/survey_output.dart';
import 'package:markdown_widget_builder/src/model/survey_state.dart';
import 'package:markdown_widget_builder/src/utils/response_saver.dart';
import 'package:markdown_widget_builder/src/widgets/confirm_dialog.dart';
import 'package:markdown_widget_builder/src/widgets/content_width.dart';

/// How a button looks: given by its `style` parameter.

enum ButtonStyleName {
  primary,
  secondary,
  success,
  danger;

  /// The style named [text], or null for none or an unknown name.

  static ButtonStyleName? parse(String? text) {
    for (final style in values) {
      if (style.name == text?.trim()) return style;
    }
    return null;
  }
}

/// A button that checks the required inputs, asks its question if it has
/// one, gives the answers it lists, and then saves, submits or hands over
/// the responses.

class ButtonWidget extends StatelessWidget {
  final String label;
  final ButtonAction action;

  /// The file name to suggest when saving, the URL to submit to, or the
  /// action to tell the app of.

  final String? target;

  /// Inputs that must be answered before the action runs.

  final List<String> requiredNames;

  /// Answers to give when pressed, once the inputs are checked and the
  /// question answered.

  final List<Assignment> assignments;

  /// What to ask before going ahead, if anything.

  final Confirmation? confirmation;

  /// What to show for checking before acting, once the answers are given;
  /// the user may go back instead.

  final Review? review;

  /// What to tell the user once the button has acted, if anything.

  final ValueTemplate? message;

  /// How the button looks; null for the usual raised button.

  final ButtonStyleName? style;

  final SurveyState state;
  final SurveyConfig config;

  /// Called after validation so that error messages appear or disappear.

  final VoidCallback onValidated;

  const ButtonWidget({
    super.key,
    required this.label,
    required this.action,
    required this.requiredNames,
    required this.state,
    required this.config,
    required this.onValidated,
    this.assignments = const [],
    this.confirmation,
    this.review,
    this.message,
    this.style,
    this.target,
  });

  Future<void> _onPressed(BuildContext context) async {
    void show(String message) => showSnack(context, message);

    final missing = state.validate(requiredNames);
    onValidated();
    if (missing.isNotEmpty) {
      show(
        'Please fill in all required fields: '
        '${missing.map(state.describe).join(', ')}',
      );
      return;
    }

    // A button that only gives answers may be pressed whatever the state of
    // the survey; one that hands the answers on needs them in order.

    if (action != ButtonAction.set) {
      final problems = state.problems();
      if (problems.isNotEmpty) {
        show(problems.join(' '));
        return;
      }
    }

    final question = confirmation;
    if (question != null && question.appliesIn(state)) {
      if (!await askToConfirm(context, question)) return;
      if (!context.mounted) return;
    }

    if (assignments.isNotEmpty) {
      state.assign(assignments);
      onValidated();
    }

    if (review case final Review review) {
      final markdown = review.content.render(state);
      if (!await askToReview(context, review, markdown)) return;
      if (!context.mounted) return;
    }

    // The message is worked out from the answers as they were when the
    // button acted, before the app may change them.

    final done = message?.render(state);

    final responses = state.responses();
    final saver = ResponseSaver(context);
    switch (action) {
      case ButtonAction.save:
        // The app saves the answers itself, where and how it will, when it
        // takes them; otherwise they are saved as a JSON file.

        if (config.onSave case final SurveySaveHandler onSave) {
          final saved = await onSave(
            SurveyOutput(
              title: config.title,
              target: target,
              responses: responses,
              createdAt: DateTime.now(),
            ),
          );
          if (!saved || !context.mounted) return;
          break;
        }
        final name = target;
        await saver.saveAsJson(
          responses,
          name == null
              ? fileNameFor(config.title)
              : (name.endsWith('.json') ? name : '$name.json'),
        );
        if (!context.mounted) return;
      case ButtonAction.submit:
        final url = target ?? config.submitUrl;
        if (url == null || url.isEmpty) {
          show('No submission URL is set for this button');
          return;
        }
        await saver.submit(responses, url);
        if (!context.mounted) return;
      case ButtonAction.callback:
        final onAction = config.onAction;
        if (target != null && onAction != null) {
          onAction(target!, responses);
        } else {
          final onSubmit = config.onSubmit;
          if (onSubmit == null) {
            show('No onSubmit function is set for this survey');
            return;
          }
          onSubmit(responses);
        }
      case ButtonAction.set:
        if (target != null) config.onAction?.call(target!, responses);
    }
    if (done != null && done.trim().isNotEmpty && context.mounted) show(done);
  }

  Widget _button(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    void onPressed() => _onPressed(context);
    final text = Text(label, textAlign: TextAlign.center);
    const padding = EdgeInsets.symmetric(horizontal: 16, vertical: 14);
    return switch (style) {
      null => ElevatedButton(onPressed: onPressed, child: text),
      ButtonStyleName.primary => FilledButton(
        style: FilledButton.styleFrom(padding: padding),
        onPressed: onPressed,
        child: text,
      ),
      ButtonStyleName.secondary => OutlinedButton(
        style: OutlinedButton.styleFrom(padding: padding),
        onPressed: onPressed,
        child: text,
      ),
      ButtonStyleName.success => FilledButton(
        style: FilledButton.styleFrom(
          padding: padding,
          backgroundColor: const Color(0xFF2E7D32),
          foregroundColor: Colors.white,
        ),
        onPressed: onPressed,
        child: text,
      ),
      ButtonStyleName.danger => FilledButton(
        style: FilledButton.styleFrom(
          padding: padding,
          backgroundColor: scheme.error,
          foregroundColor: scheme.onError,
        ),
        onPressed: onPressed,
        child: text,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    // The whole document has been parsed by now, so every input is known.

    final unknown = [
      for (final name in requiredNames)
        if (state.typeOf(name) == null) name,
    ];

    // In a row, a button fills its item.

    final inRow = RowCellScope.maybeOf(context) != null;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: inRow
            ? CrossAxisAlignment.stretch
            : CrossAxisAlignment.center,
        children: [
          _button(context),
          if (unknown.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4.0),
              child: Text(
                'Required list names no input: ${unknown.join(', ')}',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      ),
    );
  }
}
