/// Tests for what a survey checks with the user and learns from the app.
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
import 'package:material_ui/material_ui.dart';

import 'package:markdown_widget_builder/markdown_widget_builder.dart';
import 'package:markdown_widget_builder/src/logic/condition.dart';
import 'package:markdown_widget_builder/src/logic/condition_parser.dart';
import 'package:markdown_widget_builder/src/logic/value_template.dart';
import 'package:markdown_widget_builder/src/widgets/command_error_box.dart';

const String _survey = '''
%% Dropdown-Begin(region, label=Region)
- North
- South
%% Dropdown-End

%% Calendar(day, label=Day, value=2026-12-01)

%% List-Begin(rows)
- Galah
- Emu
%% List-End

%% List-Begin(bands)
- Near
- Far
%% List-End

%% Counts(birds, rows=rows, columns=bands, label=Species)

%% InputML(comments, label=Comments)

%% Variable(saved, output=no)

%% Show-Begin(saved contains "{region}|{day}")
Already saved for this region and day.
%% Show-End

%% Button-Begin(Save, callback, save, review=check, confirm=Nothing seen?, when=not birds, yes=Save anyway)
- region
- comments = "{comments} Nothing seen" when not birds and not comments contains "nothing seen"
%% Button-End

%% Button-Begin(Clear, set, cleared, message=Cleared {region}.)
- birds = ""
%% Button-End

%% Review-Begin(check, title=Check it, yes=Confirm and save, no=Go back)
{region|?} – {day} — {birds:rows} spp, {birds:total} total

{birds:table|No birds recorded}
%% Review-End
''';

class _Host {
  final Map<String, dynamic> answers = {};
  final List<String> actions = [];
}

Widget _app(_Host host, Map<String, dynamic> values) => MaterialApp(
  home: Scaffold(
    body: SingleChildScrollView(
      child: MarkdownWidgetBuilder(
        content: _survey,
        title: 'Review survey',
        contentWidthFactor: 1.0,
        values: values,
        onChanged: (responses) => host.answers
          ..clear()
          ..addAll(responses),
        onAction: (action, responses) => host.actions.add(action),
      ),
    ),
  ),
);

Future<_Host> _pump(
  WidgetTester tester, {
  Map<String, dynamic> values = const {},
}) async {
  tester.view.physicalSize = const Size(1200, 3000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final host = _Host();
  await tester.pumpWidget(_app(host, values));
  await tester.pumpAndSettle();
  return host;
}

Future<void> _choose(WidgetTester tester, String label, String option) async {
  final field = find.ancestor(
    of: find.text(label).first,
    matching: find.byType(DropdownButtonFormField<String>),
  );
  await tester.tap(field.first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(option).last);
  await tester.pumpAndSettle();
}

Finder _cell(String row) => find
    .descendant(
      of: find.ancestor(of: find.text(row), matching: find.byType(Row)).at(1),
      matching: find.byType(TextField),
    )
    .first;

class _Scope implements ConditionScope {
  _Scope(this.values);

  final Map<String, Object?> values;

  @override
  Object? activeValue(String name) => values[name];

  @override
  String? format(String name, String format) =>
      format == 'shout' ? '${values[name]}'.toUpperCase() : null;
}

void main() {
  testWidgets('a review shows the answers before the button acts', (
    tester,
  ) async {
    final host = await _pump(tester);
    expect(find.byType(CommandErrorBox), findsNothing);
    await _choose(tester, 'Region', 'North');
    await tester.enterText(_cell('Emu'), '3');
    await tester.pump();

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing seen?'), findsNothing);
    expect(find.text('Check it'), findsOneWidget);
    expect(find.text('North – 2026-12-01 — 1 spp, 3 total'), findsOneWidget);
    Finder inDialog(String text) => find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text(text),
    );
    expect(inDialog('Species'), findsOneWidget);
    expect(inDialog('Near'), findsOneWidget);
    expect(inDialog('Emu'), findsOneWidget);
    expect(inDialog('Galah'), findsNothing);
    expect(inDialog('3'), findsOneWidget);
    expect(inDialog('–'), findsOneWidget);

    // Going back leaves the answers to be changed.

    await tester.tap(find.text('Go back'));
    await tester.pumpAndSettle();
    expect(host.actions, isEmpty);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm and save'));
    await tester.pumpAndSettle();
    expect(host.actions, ['save']);
    expect(host.answers['comments'], isNull);
  });

  testWidgets('an answer given only when its condition holds', (tester) async {
    final host = await _pump(tester);
    await _choose(tester, 'Region', 'South');

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing seen?'), findsOneWidget);
    await tester.tap(find.text('Save anyway'));
    await tester.pumpAndSettle();
    expect(find.text('No birds recorded'), findsOneWidget);
    expect(find.text('South – 2026-12-01 — 0 spp, 0 total'), findsOneWidget);
    await tester.tap(find.text('Go back'));
    await tester.pumpAndSettle();
    expect(host.answers['comments'], 'Nothing seen');

    // Asked again, the note is not added twice.

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save anyway'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm and save'));
    await tester.pumpAndSettle();
    expect(host.answers['comments'], 'Nothing seen');
    expect(host.actions, ['save']);
  });

  testWidgets('a button tells the user what it did', (tester) async {
    final host = await _pump(tester);
    await _choose(tester, 'Region', 'North');
    await tester.enterText(_cell('Galah'), '2');
    await tester.pump();
    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    expect(find.text('Cleared North.'), findsOneWidget);
    expect(host.answers['birds'], isNull);
    expect(host.actions, ['cleared']);
  });

  testWidgets('values the app gives are tested but not output', (tester) async {
    final host = await _pump(tester, values: {'saved': <String>[]});
    await _choose(tester, 'Region', 'North');
    expect(find.text('Already saved for this region and day.'), findsNothing);

    await tester.pumpWidget(
      _app(host, {
        'saved': ['South|2026-12-01', 'North|2026-12-01'],
      }),
    );
    await tester.pumpAndSettle();
    expect(find.text('Already saved for this region and day.'), findsOneWidget);
    expect(host.answers.containsKey('saved'), isFalse);
    expect(host.answers['region'], 'North');

    await tester.pumpWidget(
      _app(host, {
        'saved': ['South|2026-12-01'],
      }),
    );
    await tester.pumpAndSettle();
    expect(find.text('Already saved for this region and day.'), findsNothing);
  });

  testWidgets('mistakes in reviews and answers are explained', (tester) async {
    tester.view.physicalSize = const Size(1200, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: MarkdownWidgetBuilder(
              title: 'Mistakes',
              content: '''
%% InputSL(name, label=Name)
%% Variable(code, output=maybe)
%% Button(Go, set, review=missing)
%% Review-Begin(sum)
{name:total}
%% Review-End
%% Button-Begin(Set, set)
- name = x when name ==
%% Button-End
''',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(CommandErrorBox), findsNWidgets(4));
    expect(find.textContaining('"output" must be yes or no'), findsOneWidget);
    expect(find.textContaining('No %% Review is named'), findsOneWidget);
    expect(find.textContaining('"name" has no format "total"'), findsOneWidget);
    expect(
      find.textContaining('Invalid condition in the list'),
      findsOneWidget,
    );
  });

  test('conditions and templates refer to other inputs', () {
    final scope = _Scope({
      'site': 'Hill',
      'plot': '2',
      'done': {'Hill|2', 'Vale|1'},
      'notes': 'Nothing Recorded today',
      'blank': '',
    });
    bool holds(String condition) => parseCondition(condition).holds(scope);

    expect(holds('done contains "{site}|{plot}"'), isTrue);
    expect(holds('done == "{site}|{plot}"'), isTrue);
    expect(holds('done contains "Vale|{plot}"'), isFalse);
    expect(holds('notes contains "nothing recorded"'), isTrue);
    expect(holds('plot == {plot}'), isTrue);
    expect(holds('site != {plot}'), isTrue);
    expect(parseCondition('done contains "{site}|{plot}"').names, {
      'done',
      'site',
      'plot',
    });

    expect(
      ValueTemplate('{blank|none} {site:shout} {plot:shout}').render(scope),
      'none HILL 2',
    );
    expect(ValueTemplate('{site:shout|x}').formats, {
      'site': {'shout'},
    });
  });
}
