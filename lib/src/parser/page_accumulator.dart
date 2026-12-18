/// Collects rendered widgets into pages and option groups.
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

import 'package:flutter/widgets.dart';

import 'package:markdown_widget_builder/src/model/group_option.dart';

/// The first widget of a page that is shown only under a condition, as
/// started by `%% PageBreak(when=...)`. It shows nothing itself.

class PageGate extends StatelessWidget {
  final bool Function() isShown;

  const PageGate({super.key, required this.isShown});

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// Whether [page] is shown for the answers as they stand.

bool isPageShown(List<Widget> page) => switch (page.firstOrNull) {
  PageGate(:final isShown) => isShown(),
  _ => true,
};

/// Builds the widget of a group from all its options.

typedef GroupBuilder = Widget Function(List<GroupOption> options);

/// Collects rendered widgets into pages.
///
/// Consecutive options with the same group key (e.g. the `%% Radio` lines of
/// one question) are buffered and emitted as one widget. Anything else (a
/// different group, a widget, markdown text or a page break) closes the open
/// group first, so the order of widgets always matches the markdown.

class PageAccumulator {
  final List<List<Widget>> _pages = [];
  List<Widget> _current = [];

  String? _groupKey;
  GroupBuilder? _groupBuilder;
  final List<GroupOption> _groupOptions = [];

  /// Adds [widget] to the current page.

  void add(Widget widget) {
    _closeGroup();
    _current.add(widget);
  }

  /// Adds [option] to the group identified by [key], opening the group if it
  /// is not the open one. [build] creates the group's widget once all its
  /// options are known.

  void addToGroup(String key, GroupOption option, GroupBuilder build) {
    if (_groupKey != key) {
      _closeGroup();
      _groupKey = key;
      _groupBuilder = build;
    }
    _groupOptions.add(option);
  }

  /// Starts a new page. With [isShown], the page is shown only while it
  /// returns true, and begins with a [PageGate] holding it. The page closed
  /// is dropped if it is empty.

  void pageBreak({bool Function()? isShown}) {
    _closeGroup();
    if (_current.isNotEmpty) _pages.add(_current);
    _current = [if (isShown != null) PageGate(isShown: isShown)];
  }

  /// Closes the last page and returns all pages.

  List<List<Widget>> finish() {
    pageBreak();
    return _pages;
  }

  void _closeGroup() {
    final build = _groupBuilder;
    if (build == null) return;
    _current.add(build(List.unmodifiable(_groupOptions)));
    _groupKey = null;
    _groupBuilder = null;
    _groupOptions.clear();
  }
}
