/// When each conditional section is open.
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

/// The conditions under which each section is open.
///
/// A `%% Hidden` section is open while any option linked to it with
/// `hidden=` is chosen; each link adds one condition. A `%% Show` section
/// has one condition of its own and a generated key that cannot clash with
/// an id, as ids never contain `#`.
///
/// Whether a section is open is worked out from the answers each time it is
/// asked, so it always agrees with them.

class Sections {
  final Map<String, List<Condition>> _conditions = {};

  // Sections whose state is being worked out, to stop a section that depends
  // on an input inside itself from looping.

  final Set<String> _resolving = {};

  int _showCount = 0;

  /// Forgets every section, before the content is parsed again.

  void clear() {
    _conditions.clear();
    _showCount = 0;
  }

  /// Opens section [id] while [condition] holds, or while any other
  /// condition linked to it does.

  void link(String id, Condition condition) =>
      (_conditions[id] ??= []).add(condition);

  /// Adds a section that is open while [condition] holds and returns its key.

  String add(Condition condition) {
    final key = '#${++_showCount}';
    link(key, condition);
    return key;
  }

  /// Whether section [id] is open for the answers in [scope]. A section with
  /// nothing linked to it stays closed, and so does one whose condition
  /// depends on an input inside it.

  bool isOpen(String id, ConditionScope scope) {
    if (!_resolving.add(id)) return false;
    try {
      return _conditions[id]?.any((c) => c.holds(scope)) ?? false;
    } finally {
      _resolving.remove(id);
    }
  }

  /// Whether the state of any section depends on input [name].

  bool dependOn(String name) =>
      _conditions.values.any((list) => list.any((c) => c.names.contains(name)));
}
