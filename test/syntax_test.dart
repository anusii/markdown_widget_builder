/// Tests of the command syntax: spacing, quotes, escapes, named parameters,
/// defaults and error display.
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

import 'package:markdown_widget_builder/src/model/survey_state.dart';
import 'package:markdown_widget_builder/src/parser/command_scanner.dart';
import 'package:markdown_widget_builder/src/widgets/command_error_box.dart';
import 'package:markdown_widget_builder/src/widgets/radio_group.dart';

import 'test_host.dart';

/// Parses [md] and returns the state and the messages of any error boxes.

Future<({SurveyState state, List<String> errors})> _parse(
  WidgetTester tester,
  String md,
) async {
  final state = SurveyState();
  await pump(tester, md, state);
  expect(tester.takeException(), isNull);
  final errors = tester
      .widgetList<CommandErrorBox>(find.byType(CommandErrorBox))
      .map((e) => e.message)
      .toList();
  return (state: state, errors: errors);
}

List<String> _labels(WidgetTester tester) => tester
    .widgetList<RadioGroupField>(find.byType(RadioGroupField))
    .expand((r) => r.options.map((o) => o.label))
    .toList();

void main() {
  group('scanner', () {
    test('splits, unquotes and unescapes arguments', () {
      final args = tokenize(
        r'''%% Radio( Q , 1 , "Yes, (daily)" , hidden = H\=1 )''',
      ).single.args;
      expect(args.map((a) => a.key), [null, null, null, 'hidden']);
      expect(args.map((a) => a.value), ['Q', '1', 'Yes, (daily)', 'H=1']);
    });

    test('joins wrapped lines and keeps apostrophes', () {
      final args = tokenize("%% Radio(Q,1,Don't\n   know)").single.args;
      expect(args.last.value, "Don't know");
    });

    test('recognises every escape sequence', () {
      final args = tokenize(r'''%% InputSL(a\,b\(c\)\"\'\=\%\\\n)''')
          .single
          .args;
      expect(args.single.value, 'a,b(c)"\'=%\\\n');
    });

    test('accepts any spacing after %% but not an escaped %%', () {
      expect(tokenize('%%InputSL(A) %%   InputSL(B)').length, 2);
      expect(tokenize(r'\%% InputSL(A)'), isEmpty);
    });

    test('reports a missing bracket at a blank line', () {
      final token = tokenize('%% InputSL(A\n\nNext paragraph').single;
      expect(token.error, contains('Missing ")"'));
      expect(token.raw, '%% InputSL(A');
    });
  });

  testWidgets('labels accept spaces, quotes and brackets', (tester) async {
    final r = await _parse(tester, '''
%% InputSL(full_name, label=Your full name)
%% InputSL("quoted")
%% InputSL(心情)
%% Radio(Q,1,Yes please)
%% Radio(Q,2,'Single quoted')
%% Radio(Q,3,Yes (daily))
%% Radio(Q,4)
''');
    expect(r.errors, isEmpty);
    expect(r.state.names, ['full_name', 'quoted', '心情', 'Q']);
    expect(find.text('Your full name'), findsOneWidget);
    expect(_labels(tester), [
      'Yes please',
      'Single quoted',
      'Yes (daily)',
      '4',
    ]);
  });

  testWidgets('names and ids must be identifiers', (tester) async {
    final r = await _parse(tester, '''
%% InputSL(Last Visit)
%% Calendar("a,b")
%% Radio(Q, 1, Yes, hidden=Follow up)
%% Hidden-Begin(Follow up)
%% Hidden-End
''');
    expect(r.errors, [
      contains('Try "Last_Visit"'),
      contains('Try "a_b"'),
      contains('"hidden" may contain only'),
      contains('"id" may contain only'),
    ]);
  });

  testWidgets('named parameters may come in any order and defaults apply', (
    tester,
  ) async {
    final r = await _parse(tester, '''
%% Slider(step=2, max=10, name=Mood, value=4)
%% Slider(Pain,,10)
%% Slider( Spaced , 0 , 10 , 5 , 1 )
''');
    expect(r.errors, isEmpty);
    expect(
      {for (final n in r.state.names) n: r.state.valueOf<double>(n)},
      {'Mood': 4, 'Pain': 0, 'Spaced': 5},
    );
  });

  testWidgets('mistakes are shown with their source and a reason', (
    tester,
  ) async {
    final r = await _parse(tester, '''
%% inputSL(A)
%% Slider(Mood, scale=1)
%% Slider(name=Mood, 0)
%% Slider(Mood, min=1, min=2)
%% Slider(Mood, 0, 10, 50)
%% InputSL(A, B, C)
%% Calendar
%% Timer(soon)
%% Button(Go, sav)
%% Button(Go, 1)
%% Dropdown-Begin(Empty)
%% Dropdown-End
%% InputSL(Same)
%% Slider(Same)
%% Hidden-Begin(H)
%% Menu-End
''');
    expect(r.errors, [
      contains('Did you mean "InputSL"'),
      contains('Unknown parameter "scale"'),
      contains('Positional value "0" after a named parameter'),
      contains('"min" is given twice'),
      contains('"value" must be between'),
      contains('Too many values'),
      contains('Missing parameter "name"'),
      contains('Invalid time "soon"'),
      contains('Unknown button type "sav"'),
      contains('Unknown button type "1"'),
      contains('A dropdown needs its options'),
      contains('already used by "%% InputSL"'),
      contains('no matching "%% Hidden-End"'),
      contains('no matching "%% Menu-Begin"'),
    ]);
    expect(find.text('%% Slider(Mood, scale=1)'), findsOneWidget);
  });

  testWidgets('commands written in the wrong form say how to write them', (
    tester,
  ) async {
    final r = await _parse(tester, '''
%% H2-Begin About you %% H2-End
%% H3Center-Begin Part 1 %% H3-End
%% AlignRight(Thank you)
%% Dropdown(D)
%% Hidden(H)
%% Slider-Begin(S)
%% Align(Text, middle)
%% Align(Text)
''');
    expect(r.errors, [
      contains('"%% H2" is a one-line command'),
      contains('"%% H2" is a one-line command'),
      contains('Write the alignment as a parameter: %% H3(text, center)'),
      contains('"%% H3" is a one-line command'),
      contains('Write the alignment as a parameter: %% Align(text, right)'),
      contains('"%% Dropdown" is a block. Usage: %% Dropdown-Begin'),
      contains('"%% Hidden" is a block. Usage: %% Hidden-Begin(id)'),
      contains('"%% Slider" is a one-line command'),
      contains('Unknown alignment "middle"'),
      contains('Missing parameter "align"'),
    ]);
  });

  testWidgets('a button warns about required names that match no input', (
    tester,
  ) async {
    await _parse(tester, '%% Button-Begin(Go)\n- Ghost\n%% Button-End');
    expect(find.textContaining('names no input: Ghost'), findsOneWidget);
  });
}
