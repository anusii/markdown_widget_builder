/// Tests for the commands a field survey needs.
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
import 'package:markdown_widget_builder/src/model/input_value.dart';
import 'package:markdown_widget_builder/src/widgets/command_error_box.dart';

const String _survey = '''
%% Dropdown-Begin(region, label=Region)
- North
- South
%% Dropdown-End

%% List-Begin(rows, parent=region)
North:
- Galah
- Emu
South:
- Penguin
%% List-End

%% List-Begin(pool, parent=region)
North:
- Galah
- Emu
- Ibis
South:
- Penguin
- Gull
%% List-End

%% List-Begin(bands)
- Near | id=1 | description=Under 25 m
- Far | id=2 | description=Over 25 m
%% List-End

%% Counts(birds, rows=rows, columns=bands, add=pool, label=Species, unit=spp, warn=5, other=Type a name)

%% Confirm(region, "Changing the region clears the counts. Continue?", birds, title=Change region?, yes=Change)

%% Calendar(day, label=Day, value=2026-12-01)
%% Time(start, label=Start, date=day, value=07:30)

%% Show-Begin(start >= "12:00")
Afternoon!
%% Show-End

%% Variable(code, 99)
%% Set(code, 1, region == North)
%% Set(code, 2, region == South)

%% Button-Begin(Clear, set, cleared, confirm=Clear the counts?, when=birds, yes=Clear)
- birds = ""
- start = 06:00
%% Button-End

%% Button-Begin(Save, callback, save, style=primary, mark=no)
- region
%% Button-End

%% Timer-Begin(clock, 1m, label=Go, running=Going, title=Left, done=Done!, notice=All done., message=Choose a region first.)
- region
- start = {now}
%% Timer-End

%% Popup-Begin(?, About, Got it)
Some **help**.
%% Popup-End
''';

class _Host {
  final Map<String, dynamic> answers = {};
  final List<String> actions = [];
}

Future<_Host> _pump(
  WidgetTester tester, {
  String content = _survey,
  Map<String, dynamic>? initial,
}) async {
  tester.view.physicalSize = const Size(1200, 4000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final host = _Host();
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: MarkdownWidgetBuilder(
            content: content,
            title: 'Field survey',
            contentWidthFactor: 1.0,
            initialResponses: initial,
            onChanged: (responses) => host.answers
              ..clear()
              ..addAll(responses),
            onAction: (action, responses) => host.actions.add(action),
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

/// The first count cell of [row]: its name sits in a row of its own, inside
/// the row of the table.

Finder _cell(String row) => find
    .descendant(
      of: find.ancestor(of: find.text(row), matching: find.byType(Row)).at(1),
      matching: find.byType(TextField),
    )
    .first;

void main() {
  testWidgets('the commands render and report their starting answers', (
    tester,
  ) async {
    final host = await _pump(tester);
    expect(find.byType(CommandErrorBox), findsNothing);
    expect(host.answers['day'], '2026-12-01');
    expect(host.answers['start'], '07:30:00');
    expect(host.answers['code'], '99');
    expect(find.text('Afternoon!'), findsNothing);
    expect(find.text('Near'), findsOneWidget);
    expect(find.text('Galah'), findsNothing);
  });

  testWidgets('a table follows the lists of its parent', (tester) async {
    final host = await _pump(tester);
    await _choose(tester, 'Region', 'North');
    expect(host.answers['code'], '1');
    expect(find.text('Galah'), findsOneWidget);
    expect(find.text('Penguin'), findsNothing);

    await tester.enterText(_cell('Emu'), '7');
    await tester.pump();
    expect(host.answers['birds'], {
      'columns': [
        {'label': 'Near', 'id': '1', 'description': 'Under 25 m'},
        {'label': 'Far', 'id': '2', 'description': 'Over 25 m'},
      ],
      'added': <String>[],
      'unlisted': <String>[],
      'counts': [
        {'row': 'Emu', 'column': 'Near', 'count': 7},
      ],
    });
    expect(find.text('1 spp'), findsOneWidget);
    expect(find.textContaining('Emu (7)'), findsOneWidget);

    // A row typed in is unlisted, and must have a count before saving.

    final typed = find.ancestor(
      of: find.text('Type a new name…'),
      matching: find.byType(TextField),
    );
    await tester.enterText(typed, 'Mystery');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.text('Mystery ✱'), findsOneWidget);
    expect(find.text('Added rows'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(host.actions, isEmpty);
    expect(
      find.text('Enter a count for Mystery, or remove it.'),
      findsOneWidget,
    );
    await tester.enterText(_cell('Mystery ✱'), '1');
    await tester.pump();
    expect((host.answers['birds'] as Map)['unlisted'], ['Mystery']);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(host.actions, ['save']);

    // Changing the region asks first, as there are counts.

    await _choose(tester, 'Region', 'South');
    expect(find.text('Change region?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(host.answers['region'], 'North');
    expect(find.text('Galah'), findsOneWidget);

    await _choose(tester, 'Region', 'South');
    await tester.tap(find.text('Change'));
    await tester.pumpAndSettle();
    expect(host.answers['region'], 'South');
    expect(host.answers['code'], '2');
    expect(host.answers['birds'], isNull);
    expect(find.text('Penguin'), findsOneWidget);
  });

  testWidgets('a set button asks, gives its answers and tells the app', (
    tester,
  ) async {
    final host = await _pump(tester);
    await _choose(tester, 'Region', 'North');
    await tester.enterText(_cell('Galah'), '2');
    await tester.pump();

    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    expect(find.text('Clear the counts?'), findsOneWidget);
    await tester.tap(find.text('Clear').last);
    await tester.pumpAndSettle();
    expect(host.answers['birds'], isNull);
    expect(host.answers['start'], '06:00:00');
    expect(host.actions, ['cleared']);

    // With no counts, it does not ask.

    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    expect(find.text('Clear the counts?'), findsNothing);
    expect(host.actions, ['cleared', 'cleared']);
  });

  testWidgets('a time is typed as digits and compared as a time', (
    tester,
  ) async {
    final host = await _pump(tester);
    final field = find.ancestor(
      of: find.text('Start'),
      matching: find.byType(TextField),
    );
    await tester.enterText(field, '1305');
    await tester.pumpAndSettle();
    expect(host.answers['start'], '13:05:00');
    expect(find.text('13:05'), findsOneWidget);
    expect(find.text('Afternoon!'), findsOneWidget);

    await tester.enterText(field, '9');
    await tester.pumpAndSettle();
    expect(find.text('Enter a 24 hour time, such as 07:30'), findsOneWidget);

    await tester.tap(find.byTooltip('Set to now'));
    await tester.pumpAndSettle();
    expect(host.answers['start'], matches(RegExp(r'^\d\d:\d\d:\d\d$')));
    expect(host.answers['day'], formatDate(DateTime.now()));
  });

  testWidgets('a countdown waits for its inputs, then runs', (tester) async {
    final host = await _pump(tester);
    await tester.tap(find.text('Go'));
    await tester.pump();
    expect(find.text('Choose a region first.'), findsOneWidget);
    expect(host.answers['clock'], isNull);
    await tester.pump(const Duration(seconds: 5));

    await _choose(tester, 'Region', 'North');
    await tester.tap(find.text('Go'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Going'), findsOneWidget);
    expect(find.text('1:00'), findsOneWidget);
    await tester.pump(const Duration(seconds: 61));
    await tester.pumpAndSettle();
    expect(find.text('Done!'), findsWidgets);
    expect(find.text('All done.'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(host.answers['clock'], isNull);
  });

  testWidgets('a pop-up shows its markdown', (tester) async {
    await _pump(tester);
    await tester.tap(find.byTooltip('About'));
    await tester.pumpAndSettle();
    expect(find.text('Got it'), findsOneWidget);
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(find.text('Got it'), findsNothing);
  });

  testWidgets('mistakes in the new commands are explained', (tester) async {
    await _pump(
      tester,
      content: '''
%% Counts(table, rows=missing, columns=missing)

%% Button(Go, set, style=loud)

%% Timer-Begin(clock, soon)
%% Timer-End

%% Calendar(day, value={now})

%% Variable(code)
%% Button-Begin(Go, set)
- code = {nothing}
%% Button-End
''',
    );
    expect(find.byType(CommandErrorBox), findsNWidgets(5));
    expect(find.textContaining('No list is named "missing"'), findsOneWidget);
    expect(find.textContaining('Unknown button style "loud"'), findsOneWidget);
    expect(find.textContaining('Invalid time "soon"'), findsOneWidget);
    expect(find.textContaining('Cannot start %% Calendar'), findsOneWidget);
    expect(find.textContaining('No input is named "nothing"'), findsOneWidget);
  });

  test('times of day compare as times', () {
    final scope = _Scope({'start': '09:05:00'});
    bool holds(String op, String value) => Comparison(
      'start',
      switch (op) {
        '<' => Comparator.less,
        '>=' => Comparator.greaterOrEqual,
        _ => Comparator.equal,
      },
      [value],
    ).holds(scope);
    expect(holds('<', '12:00'), isTrue);
    expect(holds('>=', '9:05'), isTrue);
    expect(holds('==', '09:05'), isTrue);
    expect(normaliseTime('7:3'), isNull);
    expect(normaliseTime('7:30'), '07:30:00');
  });
}

class _Scope implements ConditionScope {
  _Scope(this.values);

  final Map<String, Object?> values;

  @override
  Object? activeValue(String name) => values[name];

  @override
  String? format(String name, String format) => null;
}
