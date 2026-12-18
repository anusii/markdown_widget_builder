/// Reads the lists that blocks such as dropdowns hold.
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

/// Parses the body of a list block (such as dropdown options or required
/// inputs): one item per line, with or without a leading `- `. Blank lines
/// are ignored.

List<String> parseList(String text) {
  return [
    for (final line in text.split('\n'))
      if (line.trim().isNotEmpty) _stripBullet(line.trim()),
  ];
}

/// Parses a list whose items may be grouped under headings, as the options
/// of a dropdown are under the values of its parent. A line starting with
/// `- ` is an item; any other line is a heading that starts a group, named
/// by the line without any trailing `:`. Items before the first heading
/// belong to no group. Blank lines are ignored.

List<({String? group, String item})> parseGroupedList(String text) {
  final items = <({String? group, String item})>[];
  String? group;
  for (final raw in text.split('\n')) {
    final line = raw.trim();
    if (line.isEmpty) continue;
    if (line.startsWith('- ')) {
      items.add((group: group, item: _stripBullet(line)));
    } else {
      group = line.endsWith(':')
          ? line.substring(0, line.length - 1).trim()
          : line;
    }
  }
  return items;
}

String _stripBullet(String line) =>
    line.startsWith('- ') ? line.substring(2).trim() : line;

/// The items of the list [body], each split into its text and fields (see
/// [parseItemFields]): grouped under headings when [grouped] (see
/// [parseGroupedList]), otherwise all in no group.

List<({String? group, String text, Map<String, String> fields})> parseListItems(
  String body, {
  bool grouped = false,
}) => [
  for (final (:group, :item)
      in grouped
          ? parseGroupedList(body)
          : [for (final item in parseList(body)) (group: null, item: item)])
    if (parseItemFields(item) case (:final text, :final fields))
      (group: group, text: text, fields: fields),
];

/// Splits a list item written `text | key=value | key=value` into its text
/// and its fields. A part that is not `key=value`, having no `=` or a key
/// that is empty or holds a space, stays in the text, so a ` | ` in the
/// text of an item is kept.

({String text, Map<String, String> fields}) parseItemFields(String item) {
  final parts = item.split(' | ');
  final text = <String>[parts.first];
  final fields = <String, String>{};
  for (final part in parts.skip(1)) {
    final equals = part.indexOf('=');
    final key = equals < 0 ? '' : part.substring(0, equals).trim();
    if (key.isEmpty || key.contains(' ')) {
      text.add(part);
    } else {
      fields[key] = part.substring(equals + 1).trim();
    }
  }
  return (text: text.join(' | ').trim(), fields: fields);
}
