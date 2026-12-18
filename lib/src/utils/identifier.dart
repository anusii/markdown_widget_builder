/// The characters that names of inputs, lists, sections and reviews may hold.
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

/// The characters a name may hold, for use inside a character class:
/// letters of any script, digits, `_`, `-` and `.`.

const String nameChars = r'\p{L}\p{N}_.\-';

final RegExp _identifier = RegExp('^[$nameChars]+\$', unicode: true);

/// Whether [text] is a valid name: of an input, a list, a hidden section or
/// a review.

bool isIdentifier(String text) => _identifier.hasMatch(text);

/// The first of [candidates] spelt as [name] but for case, or null: the
/// name probably meant, as names are case-sensitive.

String? sameButCase(String name, Iterable<String> candidates) {
  final lower = name.toLowerCase();
  for (final candidate in candidates) {
    if (candidate.toLowerCase() == lower) return candidate;
  }
  return null;
}
