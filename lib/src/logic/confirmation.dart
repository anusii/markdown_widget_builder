/// A question asked before a change is made.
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

/// A question to ask before something happens, such as `%% Confirm` asks
/// before an answer changes and a button with `confirm` asks before it acts.
/// If the user says no, nothing happens.

class Confirmation {
  /// The question.

  final String message;

  /// When to ask, or null for always. It is checked before the change.

  final Condition? when;

  final String title;

  /// Text of the button that goes ahead.

  final String yes;

  /// Text of the button that goes back.

  final String no;

  /// Whether going ahead loses something, so that its button is red.

  final bool destructive;

  const Confirmation({
    required this.message,
    this.when,
    this.title = 'Are you sure?',
    this.yes = 'Continue',
    this.no = 'Cancel',
    this.destructive = false,
  });

  /// Whether to ask, for the answers in [scope].

  bool appliesIn(ConditionScope scope) => when?.holds(scope) ?? true;
}
