/// The widget that shows a survey written in markdown, a page at a time.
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

import 'package:markdown_widget_builder/src/constants/pkg.dart' as pkg;
import 'package:markdown_widget_builder/src/model/survey_config.dart';
import 'package:markdown_widget_builder/src/model/survey_output.dart';
import 'package:markdown_widget_builder/src/model/survey_state.dart';
import 'package:markdown_widget_builder/src/parser/command_parser.dart';
import 'package:markdown_widget_builder/src/parser/page_accumulator.dart'
    show isPageShown;
import 'package:markdown_widget_builder/src/widgets/content_width.dart';

/// Sets the folder that images, audio and video are read from: a path under
/// `assets/` for bundled assets, otherwise a folder on disk.

void setMarkdownMediaPath(String newMediaPath) {
  pkg.setMediaPath(newMediaPath);
}

/// Renders markdown-like [content] with embedded `%%` commands as a survey.
///
/// Responses are kept for the lifetime of the widget, so they survive
/// rebuilds and changes to [content]. Content split by `%% PageBreak` is shown
/// one page at a time with a page navigation bar. A page that starts with
/// `%% PageBreak(when=...)` is skipped while its condition does not hold.

class MarkdownWidgetBuilder extends StatefulWidget {
  /// The markdown of the survey, with its `%%` commands.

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

  /// Answers the survey starts with, keyed by input name and written as the
  /// output writes them, e.g. responses kept from an earlier session:
  ///
  /// ```dart
  /// initialResponses: {'mood': 7, 'exercise': ['run', 'gym']},
  /// ```
  ///
  /// They are read once, when the widget is first built. To start again
  /// with other answers, give the widget a new key.

  final Map<String, dynamic>? initialResponses;

  /// Called with the responses, as a button would collect them, whenever an
  /// answer changes: as it is typed, chosen, or filled in by a rule. It is
  /// also called once when the survey is first built, with the answers it
  /// starts with.

  final void Function(Map<String, dynamic> responses)? onChanged;

  /// Widgets of the app's own, shown where the survey has `%% Slot(name)`,
  /// keyed by that name. A slot is as wide as the other content.

  final Map<String, Widget> slots;

  /// Called by `callback` and `set` buttons that name a `target`, with that
  /// target and the responses, so that one survey can have several buttons
  /// that the app tells apart:
  ///
  /// ```markdown
  /// %% Button(Save, callback, save)
  /// %% Button-Begin(Start again, set, restart)
  /// - comments = ""
  /// %% Button-End
  /// ```

  final void Function(String action, Map<String, dynamic> responses)? onAction;

  /// Answers the app gives while the survey runs, keyed by input name and
  /// written as the output writes them: most often for a `%% Variable` with
  /// `output=no` that holds something only the app knows, for conditions to
  /// test. Each is taken up whenever this map is replaced, and sets off
  /// rules and sections as an answer the user gave would. A list gives a
  /// variable a set of values, which a condition tests with `==` or
  /// `contains`:
  ///
  /// ```markdown
  /// %% Variable(saved_plots, output=no)
  /// %% Show-Begin(saved_plots contains {plot})
  /// This plot has already been saved.
  /// %% Show-End
  /// ```
  ///
  /// ```dart
  /// values: {'saved_plots': ['1', '3']},
  /// ```

  final Map<String, dynamic> values;

  /// Saves the answers `save` buttons hand over, once a button has checked
  /// them, asked its question and shown its review, so that the app decides
  /// where and in what format they are kept: e.g. asking whether to upload
  /// them to a server or save them on the device, and returning whether
  /// they were saved. Without it, a `save` button saves a JSON file.
  ///
  /// ```dart
  /// onSave: (output) async {
  ///   await File('survey.json').writeAsString(output.json);
  ///   return true;
  /// },
  /// ```

  final SurveySaveHandler? onSave;

  /// The fraction of the width that content takes outside rows, from more
  /// than 0 up to 1. Defaults to 0.6, leaving a margin on either side; give
  /// 1.0 when the app sets the width of the survey itself.

  final double? contentWidthFactor;

  const MarkdownWidgetBuilder({
    super.key,
    required this.content,
    required this.title,
    this.submitUrl,
    this.onMenuItemSelected,
    this.onSubmit,
    this.initialResponses,
    this.onChanged,
    this.slots = const {},
    this.onAction,
    this.values = const {},
    this.onSave,
    this.contentWidthFactor,
  }) : assert(
         contentWidthFactor == null ||
             (contentWidthFactor > 0 && contentWidthFactor <= 1),
         'contentWidthFactor must be more than 0 and at most 1.',
       );

  @override
  State<MarkdownWidgetBuilder> createState() => _MarkdownWidgetBuilderState();
}

class _MarkdownWidgetBuilderState extends State<MarkdownWidgetBuilder> {
  final SurveyState _state = SurveyState();

  // The page shown, counted among all pages, shown or not.

  int _currentPage = 0;

  // The top of the survey, scrolled to on moving to another page.

  final GlobalKey _top = GlobalKey();

  @override
  void initState() {
    super.initState();
    _state.preset(widget.initialResponses ?? const {});
    _state.give(widget.values);
    _state.onChanged = _reportChange;
  }

  @override
  void didUpdateWidget(MarkdownWidgetBuilder old) {
    super.didUpdateWidget(old);
    if (!identical(old.values, widget.values)) _state.give(widget.values);
  }

  /// Hands the responses to [MarkdownWidgetBuilder.onChanged]. Inputs in
  /// closed sections are registered too, so the responses are complete even
  /// before the survey is rebuilt to show the change.

  void _reportChange() => widget.onChanged?.call(_state.responses());

  // Whether the answers the survey starts with have been reported.

  bool _reportedStart = false;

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
        slots: widget.slots,
        onAction: widget.onAction,
        onSave: widget.onSave,
      ),
      rebuild: _rebuild,
    ).parse();
    return pages.isEmpty ? [[]] : pages;
  }

  /// Shows page [index] of all pages, from its top.

  void _goToPage(int index) {
    setState(() => _currentPage = index);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final top = _top.currentContext;
      if (top != null && top.mounted) {
        Scrollable.ensureVisible(
          top,
          duration: const Duration(milliseconds: 200),
        );
      }
    });
  }

  /// Builds a navigation bar for moving between the pages [shown], given
  /// by their positions among all pages.

  Widget _buildPageNavBar(BuildContext context, List<int> shown) {
    final colours = Theme.of(context).colorScheme;
    final at = shown.indexOf(_currentPage);

    final prevButton = TextButton(
      onPressed: at > 0 ? () => _goToPage(shown[at - 1]) : null,
      child: const Row(children: [Icon(Icons.chevron_left), Text('Previous')]),
    );

    final nextButton = TextButton(
      onPressed: at < shown.length - 1 ? () => _goToPage(shown[at + 1]) : null,
      child: const Row(children: [Text('Next'), Icon(Icons.chevron_right)]),
    );

    final numberButtons = List.generate(shown.length, (index) {
      final isSelected = index == at;
      return TextButton(
        onPressed: () => _goToPage(shown[index]),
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

    var pages = _buildPages();

    // Answers the app gave are taken up once their inputs are known, and
    // the survey parsed again to show what follows from them. The app hears
    // of the change after this build.

    if (_state.takeGiven()) {
      pages = _buildPages();
      if (_reportedStart) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _reportChange();
        });
      }
    }

    // Report the answers the survey starts with, including those given by
    // the survey itself, such as a date of {today} or a variable's value,
    // once they are all known.

    if (!_reportedStart) {
      _reportedStart = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _reportChange();
      });
    }

    // The content may have changed and now have fewer pages, and the
    // answers may have hidden the page shown, when the nearest page before
    // it is shown instead.

    _currentPage = _currentPage.clamp(0, pages.length - 1);
    final shown = [
      for (var i = 0; i < pages.length; i++)
        if (isPageShown(pages[i]) || i == 0) i,
    ];
    if (!shown.contains(_currentPage)) {
      _currentPage = shown.lastWhere(
        (index) => index < _currentPage,
        orElse: () => shown.first,
      );
    }
    final showPagination = shown.length > 1;

    final survey = Center(
      key: _top,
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
          if (showPagination) _buildPageNavBar(context, shown),
        ],
      ),
    );

    final factor = widget.contentWidthFactor;
    return factor == null
        ? survey
        : ContentWidthScope(factor: factor, child: survey);
  }
}
