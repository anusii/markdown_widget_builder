/// The required label and error message around an input.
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

import 'package:material_ui/material_ui.dart';

import 'package:markdown_widget_builder/src/model/survey_state.dart';
import 'package:markdown_widget_builder/src/widgets/content_width.dart';

/// Wraps an input with a "(Required)" label above it when it is required, and
/// an error message below it when it failed validation.

class RequiredField extends StatelessWidget {
  final bool isRequired;
  final bool hasError;
  final Widget child;

  const RequiredField({
    super.key,
    required this.isRequired,
    required this.hasError,
    required this.child,
  });

  /// Decorates the input called [name] according to [state].

  RequiredField.of(
    SurveyState state,
    String name, {
    super.key,
    required this.child,
  }) : isRequired = state.isRequired(name),
       hasError = state.isInvalid(name);

  @override
  Widget build(BuildContext context) {
    if (!isRequired && !hasError) return child;

    final error = Theme.of(context).colorScheme.error;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isRequired) ...[
          _contentWidth(
            context,
            Text(
              '(Required)',
              style: TextStyle(color: error, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 4.0),
        ],
        child,
        if (hasError)
          _contentWidth(
            context,
            Text('This field is required.', style: TextStyle(color: error)),
          ),
      ],
    );
  }

  Widget _contentWidth(BuildContext context, Widget child) => Center(
    child: FractionallySizedBox(
      widthFactor: contentFactorOf(context),
      child: child,
    ),
  );
}
