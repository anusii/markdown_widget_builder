/// Tests for starting a survey with answers, reporting changes and slots.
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
import 'package:material_ui/material_ui.dart' hide RadioGroup;

import 'package:markdown_widget_builder/src/model/survey_state.dart';
import 'package:markdown_widget_builder/src/widgets/command_error_box.dart';
import 'package:markdown_widget_builder/src/widgets/slot_widget.dart';

import 'test_host.dart';

const String _survey = '''
%% InputSL(full_name, label=Full name)

%% Dropdown-Begin(country, label=Country)
- Australia
- New Zealand
%% Dropdown-End

%% Dropdown-Begin(region, label=Region, parent=country)
Australia:
- Victoria
New Zealand:
- Auckland
%% Dropdown-End

%% Slider(mood, 0, 10)

%% Checkbox(exercise, run, Running)
%% Checkbox(exercise, "swim, pool", Swimming)

%% Calendar(last_visit)

%% Show-Begin(country == Australia)
%% InputSL(postcode, label=Postcode)
%% Show-End
''';

void main() {
  testWidgets('a survey starts with the answers it is given', (tester) async {
    final state = SurveyState()
      ..preset({
        'full_name': 'Alex Lee',
        'country': 'Australia',
        'region': 'Victoria',
        'mood': 7,
        'exercise': ['run', 'swim, pool'],
        'last_visit': '2026-11-30',
        'postcode': '2600',
        'no_such_input': 'ignored',
      });
    await pump(tester, _survey, state);

    expect(find.text('Alex Lee'), findsOneWidget);
    expect(find.text('Victoria'), findsOneWidget);
    expect(state.responses(), {
      'full_name': 'Alex Lee',
      'country': 'Australia',
      'region': 'Victoria',
      'mood': 7.0,
      'exercise': ['run', 'swim, pool'],
      'last_visit': '2026-11-30',
      'postcode': '2600',
    });

    // A slider given a value counts as moved, so it may be required.

    expect(state.hasAnswer('mood'), isTrue);
  });

  testWidgets('an answer that cannot be read is ignored', (tester) async {
    final state = SurveyState()
      ..preset({'mood': 'lots', 'last_visit': '2026-02-30'});
    await pump(tester, _survey, state);

    expect(state.responses().containsKey('last_visit'), isFalse);
    expect(state.hasAnswer('mood'), isFalse);
  });

  testWidgets('a preset is taken once, and what the user enters is kept', (
    tester,
  ) async {
    final state = SurveyState()..preset({'full_name': 'Alex Lee'});
    await pump(tester, _survey, state);

    await tester.enterText(find.byType(TextField).first, 'Sam Kim');
    await pump(tester, _survey, state);

    expect(state.responses()['full_name'], 'Sam Kim');
  });

  testWidgets('every change is reported with the responses', (tester) async {
    final reported = <Map<String, dynamic>>[];
    final state = SurveyState()
      ..preset({'country': 'Australia', 'region': 'Victoria'});

    // Report what the survey itself collects, as the widget does.

    state.onChanged = () => reported.add(state.responses());
    await pump(tester, _survey, state);
    expect(reported, isEmpty, reason: 'Presets are not changes.');

    await tester.enterText(find.byType(TextField).first, 'Alex');
    expect(reported.last['full_name'], 'Alex');

    // Choosing another country clears the region it no longer offers, and
    // closes the section holding the postcode: one change, reported once.

    state.update('country', 'New Zealand');
    expect(reported.last['country'], 'New Zealand');
    expect(reported.last.containsKey('region'), isFalse);
  });

  testWidgets('a slot shows the widget the app gives', (tester) async {
    const md = '''
Before the slot.

%% Slot(grid)

%% Row-Begin
%% Slot(grid)
%% InputSL(note)
%% Row-End
''';
    await pump(
      tester,
      md,
      SurveyState(),
      slots: {'grid': const Text('The app grid')},
    );

    expect(find.byType(SlotWidget), findsNWidgets(2));
    expect(find.text('The app grid'), findsNWidgets(2));
    expect(find.byType(CommandErrorBox), findsNothing);
  });

  testWidgets('a slot the app does not give is reported', (tester) async {
    await pump(
      tester,
      '%% Slot(grid)\n',
      SurveyState(),
      slots: {'timer': const SizedBox()},
    );

    expect(find.byType(CommandErrorBox), findsOneWidget);
    expect(
      find.textContaining('no widget for the slot "grid"'),
      findsOneWidget,
    );
    expect(find.textContaining('It gives: timer.'), findsOneWidget);
  });
}
