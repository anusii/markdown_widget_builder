/// Settings that apply to the whole survey.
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

import 'package:flutter/widgets.dart' show Widget;

import 'package:markdown_widget_builder/src/model/survey_output.dart';

/// Settings that apply to the whole survey and stay the same while it is
/// parsed.

class SurveyConfig {
  /// The survey title. Used to name the saved JSON file.

  final String title;

  /// The complete markdown document. Menu items open sections of it.

  final String fullContent;

  /// The URL used by `submit` buttons that do not give their own.

  final String? submitUrl;

  /// Receives the responses from `callback` buttons.

  final void Function(Map<String, dynamic> responses)? onSubmit;

  /// Called with the title and content of the section a menu item opens.

  final void Function(String title, String content)? onMenuItemSelected;

  /// Widgets given by the app, keyed by the name `%% Slot(name)` shows them
  /// under.

  final Map<String, Widget> slots;

  /// Called by `callback` and `set` buttons that name a `target`, with that
  /// target and the responses.

  final void Function(String action, Map<String, dynamic> responses)? onAction;

  /// Saves what `save` buttons hand over, in place of the package saving a
  /// JSON file itself.

  final SurveySaveHandler? onSave;

  const SurveyConfig({
    required this.title,
    required this.fullContent,
    this.submitUrl,
    this.onSubmit,
    this.onMenuItemSelected,
    this.slots = const {},
    this.onAction,
    this.onSave,
  });
}
