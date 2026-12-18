/// Dialogues that ask a question or tell the user something.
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

import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:material_ui/material_ui.dart';

import 'package:markdown_widget_builder/src/logic/confirmation.dart';
import 'package:markdown_widget_builder/src/logic/review.dart';

/// Asks [confirmation] and returns whether the user went ahead.
///
/// Dialogues open on the navigator nearest the survey, as its menus do, so
/// that an app hosting the survey under a navigator of its own shows them
/// there.

Future<bool> askToConfirm(
  BuildContext context,
  Confirmation confirmation,
) async {
  final scheme = Theme.of(context).colorScheme;
  final answer = await showDialog<bool>(
    context: context,
    useRootNavigator: false,
    builder: (context) => AlertDialog(
      icon: Icon(
        confirmation.destructive ? Icons.restart_alt : Icons.help_outline,
      ),
      title: Text(confirmation.title, textAlign: TextAlign.center),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Text(confirmation.message, textAlign: TextAlign.center),
      ),
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowDirection: VerticalDirection.down,
      actionsOverflowButtonSpacing: 8,
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(confirmation.no),
        ),
        FilledButton(
          style: confirmation.destructive
              ? FilledButton.styleFrom(
                  backgroundColor: scheme.error,
                  foregroundColor: scheme.onError,
                )
              : null,
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(confirmation.yes),
        ),
      ],
    ),
  );
  return answer ?? false;
}

/// Shows [review], its content already worked out as [markdown], and
/// returns whether the user chose to go ahead.

Future<bool> askToReview(
  BuildContext context,
  Review review,
  String markdown,
) async {
  final theme = Theme.of(context);
  final answer = await showDialog<bool>(
    context: context,
    useRootNavigator: false,
    builder: (context) => AlertDialog(
      icon: const Icon(Icons.fact_check_outlined, size: 48),
      title: Text(review.title, textAlign: TextAlign.center),
      content: SizedBox(
        width: 640,
        child: SingleChildScrollView(
          child: MarkdownBody(
            data: markdown,
            styleSheet: MarkdownStyleSheet(
              p: const TextStyle(fontSize: 15, height: 1.5),
              tableBody: const TextStyle(fontSize: 15),
              tableHead: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
              tableBorder: TableBorder(
                horizontalInside: BorderSide(
                  color: theme.colorScheme.outlineVariant,
                ),
                bottom: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
              tableCellsPadding: const EdgeInsets.symmetric(
                horizontal: 6,
                vertical: 8,
              ),
              tableColumnWidth: const FlexColumnWidth(),
            ),
          ),
        ),
      ),
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowDirection: VerticalDirection.down,
      actionsOverflowButtonSpacing: 8,
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(review.no),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(review.yes),
        ),
      ],
    ),
  );
  return answer ?? false;
}

/// Shows [message] under [title], with a button to close it.

Future<void> tellUser(
  BuildContext context, {
  required String title,
  required String message,
  IconData icon = Icons.info_outline,
  String close = 'OK',
}) {
  return showDialog<void>(
    context: context,
    useRootNavigator: false,
    builder: (context) => AlertDialog(
      icon: Icon(icon, size: 48),
      title: Text(title, textAlign: TextAlign.center),
      content: Text(message, textAlign: TextAlign.center),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(close),
        ),
      ],
    ),
  );
}

/// Shows [message] in a snack bar, if the survey is under a scaffold.

void showSnack(BuildContext context, String message) {
  ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
