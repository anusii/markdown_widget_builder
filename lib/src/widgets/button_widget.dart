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

import 'package:markdown_widget_builder/src/model/button_action.dart';
import 'package:markdown_widget_builder/src/model/survey_config.dart';
import 'package:markdown_widget_builder/src/model/survey_state.dart';
import 'package:markdown_widget_builder/src/utils/response_saver.dart';

/// A button that checks the required inputs and then saves, submits or hands
/// over the responses.

class ButtonWidget extends StatelessWidget {
  final String label;
  final ButtonAction action;

  /// The file name to suggest when saving, or the URL to submit to.

  final String? target;

  /// Inputs that must be answered before the action runs.

  final List<String> requiredNames;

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
    this.target,
  });

  Future<void> _onPressed(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    void show(String message) =>
        messenger.showSnackBar(SnackBar(content: Text(message)));

    final missing = state.validate(requiredNames);
    onValidated();
    if (missing.isNotEmpty) {
      show(
        'Please fill in all required fields: '
        '${missing.map(state.describe).join(', ')}',
      );
      return;
    }

    final responses = state.responses();
    final saver = ResponseSaver(context);

    switch (action) {
      case ButtonAction.save:
        final name = target;
        await saver.saveAsJson(
          responses,
          name == null
              ? fileNameFor(config.title)
              : (name.endsWith('.json') ? name : '$name.json'),
        );
      case ButtonAction.submit:
        final url = target ?? config.submitUrl;
        if (url == null || url.isEmpty) {
          show('No submission URL is set for this button');
          return;
        }
        await saver.submit(responses, url);
      case ButtonAction.callback:
        final onSubmit = config.onSubmit;
        if (onSubmit == null) {
          show('No onSubmit function is set for this survey');
          return;
        }
        onSubmit(responses);
    }
  }

  @override
  Widget build(BuildContext context) {
    // The whole document has been parsed by now, so every input is known.

    final unknown = [
      for (final name in requiredNames)
        if (state.typeOf(name) == null) name,
    ];

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ElevatedButton(
            onPressed: () => _onPressed(context),
            child: Text(label),
          ),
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
