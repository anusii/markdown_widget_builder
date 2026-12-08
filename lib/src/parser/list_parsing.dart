/// Parsing of markdown lists used by commands.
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

/// Parses a list of names, one per line, with or without a leading `- `.
/// Blank lines are ignored.

List<String> parseNameList(String text) {
  return [
    for (final line in text.split('\n'))
      if (line.trim().isNotEmpty) _stripBullet(line.trim()),
  ];
}

/// Reads the `- item` lines at the start of [text]. Blank lines between them
/// are skipped. Returns the items and the length of text they occupy.

({List<String> items, int length}) parseLeadingList(String text) {
  final items = <String>[];
  int length = 0;

  for (final line in text.split('\n')) {
    final trimmed = line.trim();
    if (trimmed.startsWith('- ')) {
      items.add(_stripBullet(trimmed));
    } else if (trimmed.isNotEmpty) {
      break;
    }
    length += line.length + 1;
  }

  return (items: items, length: length.clamp(0, text.length));
}

String _stripBullet(String line) =>
    line.startsWith('- ') ? line.substring(2).trim() : line;
