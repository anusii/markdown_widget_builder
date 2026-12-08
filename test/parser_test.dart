/// Widget tests for the markdown command parser.
///
/// Copyright (C) 2026, Software Innovation Institute, ANU.
///
/// Licensed under the MIT License (the "License").
///
/// License: https://choosealicense.com/licenses/mit/.
///
/// Authors: Tony Chen

library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide RadioGroup;

import 'package:markdown_widget_builder/src/commands/registry.dart';
import 'package:markdown_widget_builder/src/model/input_type.dart';
import 'package:markdown_widget_builder/src/model/survey_state.dart';
import 'package:markdown_widget_builder/src/parser/argument_binder.dart';
import 'package:markdown_widget_builder/src/parser/command_scanner.dart';
import 'package:markdown_widget_builder/src/widgets/checkbox_group.dart';
import 'package:markdown_widget_builder/src/widgets/command_error_box.dart';
import 'package:markdown_widget_builder/src/widgets/radio_group.dart';

import 'test_host.dart';

void main() {
  testWidgets('consecutive options with the same name form one group', (
    tester,
  ) async {
    const md = '''
%% Radio(Q1,1,"A")
%% Radio(Q1,2,"B")
%% Radio(Q2,1,"C")
%% Checkbox(Q3,1,"D")
%% Checkbox(Q3,2,"E \\(x\\)")
''';
    await pump(tester, md, SurveyState());

    final radios = tester.widgetList<RadioGroupField>(
      find.byType(RadioGroupField),
    );
    expect(radios.map((r) => r.options.length), [2, 1]);
    expect(find.byType(CheckboxGroup), findsOneWidget);
    expect(find.text('E (x)'), findsOneWidget);
  });

  testWidgets('dropdown consumes its list and keeps the following text', (
    tester,
  ) async {
    const md = '''
%% Dropdown(D)
- One
- Two

After the list.
''';
    final state = SurveyState();
    await pump(tester, md, state);

    expect(state.typeOf('D'), InputType.dropdown);
    expect(find.text('After the list.'), findsOneWidget);
    expect(find.text('- One'), findsNothing);
  });

  testWidgets('page breaks split the content into pages', (tester) async {
    late List<List<Widget>> pages;
    await pump(
      tester,
      'Page one\n%% PageBreak\nPage two\n%% PageBreak\n',
      SurveyState(),
      onPages: (p) => pages = p,
    );
    expect(pages.length, 2);
  });

  testWidgets('nested hidden sections follow their options', (tester) async {
    const md = '''
%% Radio(Q,1,"Yes",Outer)
%% Radio(Q,2,"No")

%% Hidden-Begin(Outer)
%% Checkbox(Why,a,"Reason",Inner)
%% Hidden-Begin(Inner)
%% InputSL(Detail)
%% Hidden-End
%% Hidden-End
''';
    final state = SurveyState();
    await pump(tester, md, state);

    expect(state.isInactive('Why'), isTrue);
    expect(find.text('Reason'), findsNothing);

    await tester.tap(find.text('Yes'));
    await tester.pump();
    expect(state.isInactive('Why'), isFalse);
    expect(state.isInactive('Detail'), isTrue);
    expect(find.text('Reason'), findsOneWidget);

    await tester.tap(find.text('Reason'));
    await tester.pump();
    expect(state.isInactive('Detail'), isFalse);
  });

  testWidgets('required widgets are validated and collected responses skip '
      'unanswered and hidden widgets', (tester) async {
    const md = '''
%% InputSL(Name)
%% Slider(Score,-5,5,0,0.5)
%% Radio(Q,1,"Yes",H)
%% Radio(Q,2,"No")
%% Hidden-Begin(H)
%% InputSL(Extra)
%% Hidden-End
%% Button-Begin(Send,callback)
- Name
- Score
- Extra
- Missing
%% Button-End
''';
    final state = SurveyState();
    Map<String, dynamic>? sent;
    await pump(tester, md, state, onSubmit: (r) => sent = r);

    expect(find.text('(Required)'), findsNWidgets(2));

    await tester.tap(find.text('Send'));
    await tester.pump();
    expect(sent, isNull);
    expect(state.invalidNames, {'Name', 'Score'});
    expect(find.text('This field is required.'), findsNWidgets(2));

    await tester.enterText(find.byType(TextField).first, 'Ann');
    // Do what the slider's onChanged does.

    state.update('Score', 1.5);
    await tester.tap(find.text('No'));
    await tester.pump();
    expect(find.text('This field is required.'), findsNothing);

    await tester.tap(find.text('Send'));
    await tester.pump();
    expect(sent, {'Name': 'Ann', 'Score': 1.5, 'Q': '2'});
  });

  testWidgets(
    'a callback button without onSubmit reports instead of crashing',
    (tester) async {
      await pump(tester, '%% Button(Go,callback)', SurveyState());
      await tester.tap(find.text('Go'));
      await tester.pump();
      expect(find.textContaining('No onSubmit function'), findsOneWidget);
    },
  );

  testWidgets('an invalid slider shows its source instead of crashing', (
    tester,
  ) async {
    final state = SurveyState();
    await pump(tester, '%% Slider(S,5,1,3,1)', state);
    expect(state.typeOf('S'), isNull);
    expect(tester.takeException(), isNull);
    expect(find.byType(CommandErrorBox), findsOneWidget);
  });

  testWidgets('the example surveys without media parse cleanly', (
    tester,
  ) async {
    for (final entry in _exampleSections().entries) {
      if (entry.key == 'Media' || entry.key == 'Retired Syntax') continue;
      final state = SurveyState();
      await pump(tester, entry.value, state);
      expect(tester.takeException(), isNull, reason: entry.key);
      expect(state.names, isNotEmpty, reason: entry.key);
      expect(find.byType(CommandErrorBox), findsNothing, reason: entry.key);
    }
  });

  testWidgets('the retired syntax example shows an error for each form', (
    tester,
  ) async {
    await pump(tester, _exampleSections()['Retired Syntax']!, SurveyState());
    final messages = tester
        .widgetList<CommandErrorBox>(find.byType(CommandErrorBox))
        .map((box) => box.message)
        .toList();
    expect(messages, [
      contains('Did you mean "InputSL"'),
      contains('Try "Your_Name"'),
      contains('"hidden" may contain only'),
      contains('"id" may contain only'),
      contains('Unknown button type "0"'),
      contains('Invalid time "soon"'),
    ]);
  });

  test('every command in the example binds without error', () {
    final sections = _exampleSections()..remove('Retired Syntax');
    for (final section in sections.values) {
      for (final token in tokenize(section)) {
        expect(token.error, isNull, reason: token.raw);
        expect(
          () {
            final found = findCommand(token.name);
            if (found.part == CommandPart.end) return;
            bindArguments(found.definition, token.args);
          },
          returnsNormally,
          reason: token.raw,
        );
      }
    }
  });
}

/// The example survey's `## ` sections, keyed by title.

Map<String, String> _exampleSections() {
  final source = File('example/assets/markdown/surveys.md').readAsStringSync();
  return {
    for (final section
        in source.split(RegExp(r'^## ', multiLine: true)).skip(1))
      section.substring(0, section.indexOf('\n')).trim(): section,
  };
}
