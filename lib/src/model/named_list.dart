/// A list of items written once and used by other commands.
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

/// One item of a `%% List`: its text, and any fields written after it as
/// `| key=value`.

class ListItem {
  final String text;

  /// Extra values of the item, such as `id=5`, by key.

  final Map<String, String> fields;

  /// The value of the list's parent under which the item is grouped, or
  /// null for an item offered whatever the parent's answer.

  final String? group;

  const ListItem(this.text, {this.fields = const {}, this.group});
}

/// A `%% List-Begin(name, [parent])` block: items that other commands, such
/// as `%% Counts`, refer to by the list's name.
///
/// As with the options of a dropdown, the items may be grouped under the
/// values of a [parent] input, and a group is used while the parent has that
/// value. Items before the first group are always used.

class NamedList {
  final String name;
  final String? parent;
  final List<ListItem> items;

  const NamedList(this.name, this.items, {this.parent});

  /// The items in use for the answers in [scope], in order, each text once.

  List<ListItem> itemsIn(ConditionScope scope) {
    final seen = <String>{};
    return [
      for (final item in items)
        if ((item.group == null ||
                Comparison(parent!, Comparator.equal, [
                  item.group!,
                ]).holds(scope)) &&
            seen.add(item.text))
          item,
    ];
  }

  /// The text of every item, whatever the parent's answer.

  Set<String> get allTexts => {for (final item in items) item.text};
}
