/// What a button does when pressed.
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

/// What a button does when pressed.

enum ButtonAction {
  /// Hand the responses to the app's `onSave` to save, or without one,
  /// save them as a JSON file.

  save,

  /// Send the responses to a URL as JSON.

  submit,

  /// Pass the responses to the app's `onSubmit` function, or with a target,
  /// to its `onAction` function.

  callback,

  /// Only give the answers the button lists, and then, with a target, tell
  /// the app's `onAction` function.

  set;

  /// Parses a button type: `save`, `submit`, `callback` or `set`. Returns
  /// null for anything else.

  static ButtonAction? parse(String text) => switch (text.trim()) {
    'save' => save,
    'submit' => submit,
    'callback' => callback,
    'set' => set,
    _ => null,
  };
}
