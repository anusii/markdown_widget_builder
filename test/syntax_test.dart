/// Tests of the command syntax: quotes, escapes, parameters and errors.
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

import 'package:flutter_test/flutter_test.dart';

import 'package:markdown_widget_builder/src/commands/registry.dart';
import 'package:markdown_widget_builder/src/model/survey_state.dart';
import 'package:markdown_widget_builder/src/parser/argument_binder.dart';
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

    test('single and double quotes may be mixed, each closed by its own '
        'kind', () {
      List<String> values(String source) => [
        for (final arg in tokenize(source).single.args) arg.value,
      ];

      expect(values('''%% Radio('Q', "1", 'Yes, "daily"', hidden="H")'''), [
        'Q',
        '1',
        'Yes, "daily"',
        'H',
      ]);
      expect(values('''%% Radio(Q, 2, "It's, um, complicated")'''), [
        'Q',
        '2',
        "It's, um, complicated",
      ]);
      expect(values(r'''%% InputSL(A, 'Don\'t', "Say \"hi\"")'''), [
        'A',
        "Don't",
        'Say "hi"',
      ]);
      expect(
        tokenize('''%% InputSL(A, "label')''').single.error,
        'Missing closing "',
      );

      final image = tokenize("%% Image('my photo.jpg', width='200')").single;
      expect(bindArguments(findCommand('Image').definition, image.args), {
        'file': 'my photo.jpg',
        'width': '200',
      });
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

  test('file names are read whole when quoted', () {
    Map<String, String> bind(String source) {
      final token = tokenize(source).single;
      return bindArguments(findCommand(token.name).definition, token.args);
    }

    expect(bind('%% Image("my  photo (1), final.jpg", 200)'), {
      'file': 'my  photo (1), final.jpg',
      'width': '200',
    });
    expect(bind("%% Video(file='a=b.mp4')"), {'file': 'a=b.mp4'});
    expect(bind('%% Audio("clips/intro.mp3")'), {'file': 'clips/intro.mp3'});
  });

  testWidgets('file names must be quoted', (tester) async {
    final r = await _parse(tester, '''
%% Image(clinic.jpg, width=400)
%% Video(file=intro.mp4)
%% Audio(question.mp3)
%% Image("")
%% Image("photos\\new.jpg")
''');
    expect(r.errors, [
      allOf(
        contains('Put "file" in quotes: "clinic.jpg"'),
        contains('Usage: %% Image("file", [width], [height])'),
      ),
      contains('Put "file" in quotes: file="intro.mp4"'),
      contains('Put "file" in quotes: "question.mp3"'),
      contains('"file" must not be empty'),
      contains('Separate folders with "/"'),
    ]);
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
