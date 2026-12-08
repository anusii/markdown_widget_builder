/// Markdown widget builder.
///
// Time-stamp: <Thursday 2024-11-14 21:33:15 +1100 Graham Williams>
///
/// Copyright (C) 2024, Software Innovation Institute, ANU.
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

import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';

import 'package:markdown_widget_builder/src/constants/pkg.dart' as pkg;
import 'package:markdown_widget_builder/src/model/survey_config.dart';
import 'package:markdown_widget_builder/src/model/survey_state.dart';
import 'package:markdown_widget_builder/src/parser/command_parser.dart';

/// Sets the media path inside the package.

void setMarkdownMediaPath(String newMediaPath) {
  pkg.setMediaPath(newMediaPath);
}

/// Renders markdown-like [content] with embedded `%%` commands as a survey.
///
/// Responses are kept for the lifetime of the widget, so they survive
/// rebuilds and changes to [content]. Content split by `%% PageBreak` is shown
/// one page at a time with a page navigation bar.

class MarkdownWidgetBuilder extends StatefulWidget {
  /// The markdown content containing custom commands to render.

  final String content;

  /// The survey title. Used to name the saved JSON file.

  final String title;

  /// The URL used by `submit` buttons that do not give their own URL.

  final String? submitUrl;

  /// Called when a menu item is selected, with the item title and the content
  /// of the matching `## Title` section.

  final void Function(String title, String content)? onMenuItemSelected;

  /// Called by `callback` buttons with the collected responses, e.g.
  ///
  /// ```dart
  /// onSubmit: (responses) => debugPrint(responses.toString()),
  /// ```

  final void Function(Map<String, dynamic> responses)? onSubmit;

  const MarkdownWidgetBuilder({
    super.key,
    required this.content,
    required this.title,
    this.submitUrl,
    this.onMenuItemSelected,
    this.onSubmit,
  });

  @override
  State<MarkdownWidgetBuilder> createState() => _MarkdownWidgetBuilderState();
}

class _MarkdownWidgetBuilderState extends State<MarkdownWidgetBuilder> {
  final SurveyState _state = SurveyState();

  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    MediaKit.ensureInitialized();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  /// Parses the content into pages. There is always at least one page.

  List<List<Widget>> _buildPages() {
    final pages = CommandParser(
      context: context,
      content: widget.content,
      state: _state,
      config: SurveyConfig(
        title: widget.title,
        fullContent: widget.content,
        submitUrl: widget.submitUrl,
        onSubmit: widget.onSubmit,
        onMenuItemSelected: widget.onMenuItemSelected,
      ),
      rebuild: _rebuild,
    ).parse();
    return pages.isEmpty ? [[]] : pages;
  }

  void _goToPage(int index) => setState(() => _currentPage = index);

  /// Builds a navigation bar for moving between pages.

  Widget _buildPageNavBar(BuildContext context, int totalPages) {
    final colours = Theme.of(context).colorScheme;

    final prevButton = TextButton(
      onPressed: _currentPage > 0 ? () => _goToPage(_currentPage - 1) : null,
      child: const Row(children: [Icon(Icons.chevron_left), Text('Previous')]),
    );

    final nextButton = TextButton(
      onPressed: _currentPage < totalPages - 1
          ? () => _goToPage(_currentPage + 1)
          : null,
      child: const Row(children: [Text('Next'), Icon(Icons.chevron_right)]),
    );

    final numberButtons = List.generate(totalPages, (index) {
      final isSelected = index == _currentPage;
      return TextButton(
        onPressed: () => _goToPage(index),
        style: TextButton.styleFrom(
          backgroundColor: isSelected ? colours.primary : null,
          shape: const CircleBorder(),
        ),
        child: Text(
          '${index + 1}',
          style: TextStyle(
            color: isSelected ? colours.onPrimary : colours.onSurface,
          ),
        ),
      );
    });

    return Center(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [prevButton, ...numberButtons, nextButton],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Parse on every build so the widgets reflect the latest responses.

    final pages = _buildPages();

    // The content may have changed and now have fewer pages.

    _currentPage = _currentPage.clamp(0, pages.length - 1);
    final showPagination = pages.length > 1;

    return Center(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // The key gives each page its own widget states, so that a page
          // never inherits the state of a widget at the same position on
          // another page (e.g. an image or a timer).

          KeyedSubtree(
            key: ValueKey<int>(_currentPage),
            child: Column(children: pages[_currentPage]),
          ),
          if (showPagination) const SizedBox(height: 20),
          if (showPagination) _buildPageNavBar(context, pages.length),
        ],
      ),
    );
  }
}
