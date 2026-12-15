/// The answer to a repeat: records of the same questions.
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

import 'package:markdown_widget_builder/src/model/survey_state.dart';

/// One record of a `%% Repeat`: the answers to its questions, kept in a
/// survey state of its own whose conditions may also read the answers of
/// the survey around it.

class RepeatRecord {
  /// Tells records apart, so that the widgets of one are never given to
  /// another.

  final int id;

  final SurveyState state;

  const RepeatRecord(this.id, this.state);

  /// Whether the user has answered anything in the record that is still
  /// answered. A record never touched, such as the blank one shown to
  /// begin with, or one whose answers have all been cleared, is not output.

  bool get isFilledIn => state.isTouched && state.responses().isNotEmpty;
}

/// The records of a `%% Repeat`, and which of them is shown.
///
/// The list is replaced, never changed in place, when records are added or
/// removed, so that a change shows as a new value. A change within a record
/// is reported by the record's state instead.

class RepeatValue {
  final List<RepeatRecord> records;

  /// The position of the record shown.

  final int current;

  const RepeatValue(this.records, {this.current = 0});

  /// The records the user has filled in, which are the ones output.

  List<RepeatRecord> get filledIn => [
    for (final record in records)
      if (record.isFilledIn) record,
  ];

  /// The record shown.

  RepeatRecord get shown => records[current.clamp(0, records.length - 1)];

  /// The value showing the record at [index].

  RepeatValue showing(int index) =>
      RepeatValue(records, current: index.clamp(0, records.length - 1));
}
