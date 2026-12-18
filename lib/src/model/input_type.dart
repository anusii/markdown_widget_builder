/// The kinds of input a survey can contain.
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

/// The kinds of input a survey can contain.

enum InputType {
  inputSL('InputSL'),
  inputML('InputML'),
  calendar('Calendar'),
  dropdown('Dropdown'),
  slider('Slider', needsInteraction: true),
  radio('Radio'),
  checkbox('Checkbox'),

  /// A time of day, written HH:MM and kept as HH:MM:SS.

  time('Time'),

  /// A table with a count for each row and column.

  counts('Counts'),

  /// A value set by rules, worked out from other answers or given by the
  /// app, rather than asked for. It is not shown.

  variable('Variable'),

  /// The state of a countdown timer, so that it carries on when the survey
  /// is shown again.

  timer('Timer'),

  /// A number typed in, kept as the text typed until it is output.

  number('Number'),

  /// A place on the earth: latitude and longitude, from the device or typed.

  location('Location'),

  /// Records of the same questions, each answered on its own.

  repeat('Repeat');

  const InputType(this.command, {this.needsInteraction = false});

  /// The command that creates this kind of input.

  final String command;

  /// Whether the input counts as answered only after the user has changed it.
  /// A slider always holds a value, so it must be moved at least once.

  final bool needsInteraction;
}
