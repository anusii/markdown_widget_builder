/// Hosts the command parser in widget tests.
///
/// Copyright (C) 2026, Software Innovation Institute, ANU.
///
/// Licensed under the MIT License (the "License").
///
/// License: https://choosealicense.com/licenses/mit/.
///
/// Authors: Tony Chen

library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:markdown_widget_builder/src/model/survey_config.dart';
import 'package:markdown_widget_builder/src/model/survey_state.dart';
import 'package:markdown_widget_builder/src/parser/command_parser.dart';

/// Hosts a parser the same way MarkdownWidgetBuilder does, without media
/// initialisation, and shows every page one after another.

class TestHost extends StatefulWidget {
  final String content;
  final SurveyState state;
  final void Function(Map<String, dynamic>)? onSubmit;
  final void Function(List<List<Widget>> pages)? onPages;
  final Map<String, Widget> slots;

  const TestHost({
    super.key,
    required this.content,
    required this.state,
    this.onSubmit,
    this.onPages,
    this.slots = const {},
  });

  @override
  State<TestHost> createState() => _TestHostState();
}

class _TestHostState extends State<TestHost> {
  @override
  Widget build(BuildContext context) {
    final pages = CommandParser(
      context: context,
      content: widget.content,
      state: widget.state,
      config: SurveyConfig(
        title: 'Test Survey',
        fullContent: widget.content,
        onSubmit: widget.onSubmit,
        slots: widget.slots,
      ),
      rebuild: () => setState(() {}),
    ).parse();
    widget.onPages?.call(pages);
    return Column(children: [for (final p in pages) ...p]);
  }
}

Future<void> pump(
  WidgetTester tester,
  String content,
  SurveyState state, {
  void Function(Map<String, dynamic>)? onSubmit,
  void Function(List<List<Widget>> pages)? onPages,
  Map<String, Widget> slots = const {},
}) async {
  tester.view.physicalSize = const Size(1600, 4000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: TestHost(
            content: content,
            state: state,
            onSubmit: onSubmit,
            onPages: onPages,
            slots: slots,
          ),
        ),
      ),
    ),
  );
}
