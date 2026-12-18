/// Tests of rows, cells and spacers.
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

import 'package:markdown_widget_builder/src/model/cell_width.dart';
import 'package:markdown_widget_builder/src/model/survey_state.dart';
import 'package:markdown_widget_builder/src/utils/justify_text.dart';
import 'package:markdown_widget_builder/src/widgets/command_error_box.dart';
import 'package:markdown_widget_builder/src/widgets/content_width.dart';
import 'package:markdown_widget_builder/src/widgets/row_layout.dart';

import 'test_host.dart';

// The test view is 1600 pixels wide and content takes 60% of it.

const double _rowWidth = 960;

/// The widths of the row cells on screen, in order.

List<double> _cellWidths(WidgetTester tester) => [
  for (final scope in tester.widgetList<RowCellScope>(
    find.byType(RowCellScope),
  ))
    scope.width,
];

List<String> _errors(WidgetTester tester) => [
  for (final box in tester.widgetList<CommandErrorBox>(
    find.byType(CommandErrorBox),
  ))
    box.message,
];

void main() {
  group('widths', () {
    test('are read as percentages, pixels or auto', () {
      expect(CellWidth.tryParse('50%'), isA<PercentWidth>());
      expect((CellWidth.tryParse(' 12.5 % ') as PercentWidth).percent, 12.5);
      expect((CellWidth.tryParse('200px') as PixelWidth).pixels, 200);
      expect((CellWidth.tryParse('200') as PixelWidth).pixels, 200);
      expect(CellWidth.tryParse('AUTO'), isA<AutoWidth>());
      for (final bad in ['0', '0%', '150%', '-5px', 'wide', '']) {
        expect(CellWidth.tryParse(bad), isNull, reason: bad);
      }
    });

    test('auto items share what pixels and percentages leave', () {
      expect(
        resolveWidths(const [
          PercentWidth(25),
          PixelWidth(100),
          AutoWidth(),
          AutoWidth(),
        ], 1000),
        [250, 100, 325, 325],
      );
    });

    test('are scaled down when they do not fit', () {
      expect(
        resolveWidths(const [
          PixelWidth(600),
          PercentWidth(60),
          AutoWidth(),
        ], 1000),
        [500, 500, 0],
      );
    });
  });

  testWidgets('each widget in a row is one item of equal width', (
    tester,
  ) async {
    const md = '''
%% Row-Begin
Your name:
%% InputSL(first_name, label=First)
%% InputSL(last_name, label=Last)
%% Row-End
''';
    final state = SurveyState();
    await pump(tester, md, state);

    expect(_errors(tester), isEmpty);
    expect(find.byType(RowLayout), findsOneWidget);
    final share = (_rowWidth - 2 * 16) / 3;
    expect(_cellWidths(tester), [share, share, share]);
    expect(state.names, ['first_name', 'last_name']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cells and spacers set their own widths', (tester) async {
    const md = '''
%% Row-Begin(gap=0, align=center)
%% Cell-Begin(25%)
%% H3(Mood)
How do you feel?
%% Cell-End
%% Spacer(40px)
%% Cell-Begin(width=200)
%% Slider(mood, 0, 10)
%% Cell-End
%% Spacer
%% Row-End
''';
    await pump(tester, md, SurveyState());

    expect(_errors(tester), isEmpty);
    expect(_cellWidths(tester), [240, 200]);
    final layout = tester.widget<RowLayout>(find.byType(RowLayout));
    expect(layout.align, CrossAxisAlignment.center);
    expect(layout.items.map((i) => i.child == null), [
      false,
      true,
      false,
      true,
    ]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('rows can be nested inside cells', (tester) async {
    const md = '''
%% Row-Begin(gap=0)
%% Cell-Begin(50%)
%% Row-Begin(gap=0)
%% H3(A)
%% H3(B)
%% Row-End
%% Cell-End
C
%% Row-End
''';
    await pump(tester, md, SurveyState());

    expect(_errors(tester), isEmpty);
    // The outer cell, the inner row's two cells, then the outer `C`.

    expect(_cellWidths(tester), [480, 240, 240, 480]);
  });

  testWidgets('a closed hidden section takes no room in a row', (tester) async {
    const md = '''
%% Radio(more, yes, Yes, hidden=extra)
%% Radio(more, no, No)

%% Row-Begin(gap=0)
%% InputSL(always)
%% Hidden-Begin(extra)
%% InputSL(sometimes)
%% Hidden-End
%% Row-End
''';
    final state = SurveyState();
    await pump(tester, md, state);
    expect(_cellWidths(tester), [_rowWidth]);

    await tester.tap(find.text('Yes'));
    await tester.pump();
    expect(_cellWidths(tester), [_rowWidth / 2, _rowWidth / 2]);
    expect(state.isInactive('sometimes'), isFalse);
  });

  testWidgets('a spacer outside a row is vertical space', (tester) async {
    await pump(tester, '%% Spacer(24px)\n%% Spacer', SurveyState());
    expect(_errors(tester), isEmpty);
    final heights = tester
        .widgetList<SizedBox>(
          find.descendant(
            of: find.byType(TestHost),
            matching: find.byType(SizedBox),
          ),
        )
        .map((box) => box.height)
        .toList();
    expect(heights, contains(24));
    expect(find.byType(RowSpacer), findsNothing);
  });

  testWidgets('layout mistakes are reported', (tester) async {
    const md = '''
%% Cell-Begin(50%)
Not in a row
%% Cell-End

%% Row-Begin
%% Cell-Begin(60%)
A
%% Cell-End
%% Cell-Begin(50%)
B
%% Cell-End
%% Row-End

%% Row-Begin
A
%% PageBreak
B
%% Row-End

%% Row-Begin
%% Row-End

%% Row-Begin(align=middle)
A
%% Row-End

%% Row-Begin
%% Cell-Begin(wide)
A
%% Cell-End
%% Row-End

%% Spacer(50%)
''';
    await pump(tester, md, SurveyState());

    expect(_errors(tester), [
      contains('only directly inside a row'),
      contains('add up to 110%'),
      contains('"%% PageBreak" cannot be used'),
      contains('needs at least one widget'),
      contains('Use top, center or bottom'),
      contains('Invalid width "wide"'),
      contains('Percentages and auto work only inside a row'),
    ]);
  });

  test('a justified line of words fills the width', () {
    const style = TextStyle(fontSize: 14);
    const width = 300.0;
    final line = justifyText('one two three', style, width).single;
    var total = 0.0;
    for (final part in line.children!) {
      if (part case WidgetSpan(child: SizedBox(:final width?))) {
        total += width;
      } else if (part case TextSpan(:final text?)) {
        final painter = TextPainter(
          textDirection: TextDirection.ltr,
          text: TextSpan(text: text, style: style),
        )..layout();
        total += painter.width;
        painter.dispose();
      }
    }
    expect(total, closeTo(width, 0.5));
  });
}
