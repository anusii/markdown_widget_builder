/// The answers a save button hands to the app.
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

import 'dart:convert';

/// The answers a `save` button hands to the app's `onSave`, once it has
/// checked them, asked its question and shown its review: the app then
/// saves them where it will, such as to a server, a Pod or a file, and in
/// what format it will.

class SurveyOutput {
  const SurveyOutput({
    required this.title,
    required this.responses,
    required this.createdAt,
    this.target,
  });

  /// The title of the survey.

  final String title;

  /// The button's `target`, if it has one, such as a file name to suggest.

  final String? target;

  /// The answers, as the output writes them: keyed by input name, in
  /// document order, each a value JSON can hold.

  final Map<String, dynamic> responses;

  /// When the button handed the answers over.

  final DateTime createdAt;

  /// The answers as JSON text, indented two spaces.

  String get json => const JsonEncoder.withIndent('  ').convert(responses);
}

/// Saves the answers a `save` button hands over, returning whether they
/// were saved: false, say, when the user cancelled, so that the button
/// does not say it has saved them.

typedef SurveySaveHandler = Future<bool> Function(SurveyOutput output);
