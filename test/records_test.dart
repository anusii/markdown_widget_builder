/// Tests for repeats, numbers, locations, notes, groups and conditional pages.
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

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:markdown_widget_builder/markdown_widget_builder.dart';
import 'package:markdown_widget_builder/src/widgets/command_error_box.dart';
import 'package:markdown_widget_builder/src/widgets/number_field.dart';
import 'package:markdown_widget_builder/src/widgets/search_field.dart';

const String _survey = '''
%% Dropdown-Begin(site, label=Site)
- A
- B
%% Dropdown-End

%% Variable(mode, 1)

%% Group-Begin(title=Site {site|?}, colour=#eef7ec)
%% Number(cover, label=Percent cover, max=100)
%% Number(traps, label=Traps, value=10, spinner=yes)
%% Group-End

%% Repeat-Begin(trees, label=Tree {tree|new}, add=Add a tree, colour=#fdf8e1)
%% Dropdown-Begin(tree, label=Tree, parent=site)
A:
- A-1 | label=Tree A one | height=40
- A-2 | label=Tree A two | height=12
B:
- B-1 | label=Tree B one
%% Dropdown-End
%% Variable(height)
%% Set(height, "{tree:height}")
%% Number(count, label=Count)
%% Show-Begin(site == A)
%% InputSL(note, label=Note on A)
%% Show-End
%% Repeat-End

%% Variable(tree_list, calculate="{trees:unique(tree)}")

%% RepeatTable-Begin(trees, empty=No trees yet.)
- tree | heading=Tree | width=2
- count | heading=# | missing=0
%% RepeatTable-End

%% Note-Begin(style=error)
Trees: {trees:count}, distinct {trees:distinct(tree)}: {trees:unique(tree)|none}
%% Note-End

%% Show-Begin(trees:count < 2)
Fewer than two trees.
%% Show-End

%% Radio(sure, Yes, horizontal=yes)
%% Radio(sure, No, checked=yes)

%% Dropdown-Begin(species, label=Species, search=yes, value=Nil)
- Nil
- Galah | label=Galah (Eolophus roseicapilla)
%% Dropdown-End

%% Location(where, label=Where)

%% PageBreak(when=site == B)

Only for site B.
''';

class _Host {
  final Map<String, dynamic> answers = {};
}

Future<_Host> _pump(
  WidgetTester tester, {
  String content = _survey,
  Map<String, dynamic>? initial,
}) async {
  tester.view.physicalSize = const Size(1200, 5000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final host = _Host();
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: MarkdownWidgetBuilder(
            content: content,
            title: 'Records',
            contentWidthFactor: 1.0,
            initialResponses: initial,
            onChanged: (responses) => host.answers
              ..clear()
              ..addAll(responses),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return host;
}

Future<void> _choose(WidgetTester tester, String label, String option) async {
  final field = find.ancestor(
    of: find.text(label).first,
    matching: find.byType(DropdownButtonFormField<String>),
  );
  await tester.ensureVisible(field.first);
  await tester.tap(field.first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(option).last);
  await tester.pumpAndSettle();
}

Finder _numberBox(String label) => find.descendant(
  of: find.ancestor(of: find.text(label), matching: find.byType(NumberField)),
  matching: find.byType(TextField),
);

void main() {
  testWidgets('the new commands render with their defaults', (tester) async {
    final host = await _pump(tester);
    expect(find.byType(CommandErrorBox), findsNothing);
    expect(find.text('Site ?'), findsOneWidget);
    expect(host.answers['traps'], 10);
    expect(host.answers['sure'], 'No');
    expect(host.answers['species'], 'Nil');
    expect(host.answers.containsKey('trees'), isFalse);
    expect(find.text('No trees yet.'), findsOneWidget);
    expect(find.text('Fewer than two trees.'), findsOneWidget);
    expect(find.textContaining('Trees: 0, distinct 0: none'), findsOneWidget);

    // The page for site B is skipped, so there is only one page.

    expect(find.text('Next'), findsNothing);
  });

  testWidgets('records are answered on their own and output as a list', (
    tester,
  ) async {
    final host = await _pump(tester);
    await _choose(tester, 'Site', 'A');
    expect(find.text('Site A'), findsOneWidget);

    await _choose(tester, 'Tree', 'Tree A one');
    expect(find.text('Tree A-1'), findsWidgets);
    await tester.enterText(_numberBox('Count'), '3');
    await tester.pump();
    expect(host.answers['trees'], [
      {'tree': 'A-1', 'height': '40', 'count': 3},
    ]);

    await tester.tap(find.text('Add a tree'));
    await tester.pumpAndSettle();
    expect(find.text('2 of 2'), findsOneWidget);
    await _choose(tester, 'Tree', 'Tree A two');
    await tester.enterText(find.byType(TextField).last, 'Leaning');
    await tester.pump();
    expect(host.answers['trees'], [
      {'tree': 'A-1', 'height': '40', 'count': 3},
      {'tree': 'A-2', 'height': '12', 'note': 'Leaning'},
    ]);
    expect(find.textContaining('Trees: 2, distinct 2: A-1, A-2'), findsOne);
    expect(host.answers['tree_list'], 'A-1, A-2');
    expect(find.text('Fewer than two trees.'), findsNothing);

    // The table lists both, with the missing count filled in.

    expect(find.text('A-2'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);

    // A question in a record may depend on an answer outside it, and the
    // options of a record follow it: a new site clears the trees.

    await _choose(tester, 'Site', 'B');
    expect(host.answers['trees'], [
      {'count': 3},
    ]);
  });

  testWidgets('records are read back and the shown one may be deleted', (
    tester,
  ) async {
    final host = await _pump(
      tester,
      initial: {
        'site': 'A',
        'trees': [
          {'tree': 'A-1', 'count': 1},
          {'tree': 'A-2', 'count': 2},
        ],
      },
    );
    expect(find.text('1 of 2'), findsOneWidget);
    expect(host.answers['trees'], hasLength(2));

    await tester.tap(find.byTooltip('Next record'));
    await tester.pumpAndSettle();
    expect(find.text('2 of 2'), findsOneWidget);
    await tester.tap(find.byTooltip('Delete this record'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(host.answers['trees'], [
      {'tree': 'A-1', 'count': 1},
    ]);
  });

  testWidgets('numbers are checked and output as numbers', (tester) async {
    final host = await _pump(tester);
    await tester.enterText(_numberBox('Percent cover'), '120');
    await tester.pump();
    expect(find.text('Percent cover must be at most 100.'), findsOneWidget);
    await tester.enterText(_numberBox('Percent cover'), '45');
    await tester.pump();
    expect(host.answers['cover'], 45);

    await tester.tap(find.byIcon(Icons.add).first);
    await tester.pump();
    expect(host.answers['traps'], 11);
  });

  testWidgets('a search field narrows its options', (tester) async {
    final host = await _pump(tester);
    await tester.tap(find.byType(SearchField));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'eolo');
    await tester.pumpAndSettle();
    final options = find.byType(ListTile);
    expect(
      find.descendant(of: options, matching: find.text('Nil')),
      findsNothing,
    );
    await tester.tap(find.text('Galah (Eolophus roseicapilla)'));
    await tester.pumpAndSettle();
    expect(host.answers['species'], 'Galah');
  });

  testWidgets('a page needed only for some answers is skipped', (tester) async {
    await _pump(tester);
    await _choose(tester, 'Site', 'B');
    expect(find.text('Next'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Only for site B.'), findsOneWidget);
  });

  test('the fields of a survey are listed in order', () {
    final fields = surveyFields(_survey);
    expect(fields.map((field) => '$field').toList(), [
      'site',
      'mode',
      'cover',
      'traps',
      'trees(tree, height, count, note)',
      'tree_list',
      'sure',
      'species',
      'where',
    ]);
  });

  testWidgets('a kept repeat outputs its blank record, as Survey123 sends it', (
    tester,
  ) async {
    final host = await _pump(
      tester,
      content: '''
%% Repeat-Begin(plots, keep=yes)
%% Variable(plot_number, P1)
%% InputSL(species, label=Species)
%% Repeat-End

%% Repeat-Begin(extra, keep=yes)
%% InputSL(note, label=Note)
%% Repeat-End

%% Location(survey_location, label=Survey location, auto=yes, show=no)
''',
    );
    expect(find.byType(CommandErrorBox), findsNothing);
    expect(host.answers['plots'], [
      {'plot_number': 'P1'},
    ]);
    expect(host.answers['extra'], [<String, dynamic>{}]);

    // The location is not drawn; where it cannot be found, as here, it is
    // left empty.

    expect(find.text('Survey location'), findsNothing);
    expect(host.answers.containsKey('survey_location'), isFalse);
  });

  testWidgets('a save button hands the answers to the app to save', (
    tester,
  ) async {
    final outputs = <SurveyOutput>[];
    var accept = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: MarkdownWidgetBuilder(
              title: 'Trees',
              contentWidthFactor: 1.0,
              onSave: (output) async {
                outputs.add(output);
                return accept;
              },
              content: '''
%% InputSL(site, label=Site)
%% Repeat-Begin(trees, keep=yes)
%% Number(count, label=Count)
%% Repeat-End
%% Button-Begin(Save, save, message=Saved {site}.)
- site
%% Button-End
''',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Required answers are checked before anything is handed over.

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(outputs, isEmpty);

    await tester.enterText(find.byType(TextField).first, 'A');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(outputs.single.title, 'Trees');
    expect(outputs.single.responses, {
      'site': 'A',
      'trees': [<String, dynamic>{}],
    });
    expect(jsonDecode(outputs.single.json), outputs.single.responses);

    // The button says it has saved only when the app did.

    expect(find.text('Saved A.'), findsNothing);
    accept = true;
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Saved A.'), findsOneWidget);
  });
}
