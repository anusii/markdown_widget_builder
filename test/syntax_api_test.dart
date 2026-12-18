/// Tests of the public syntax library: reading forms and writing them back.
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

import 'package:markdown_widget_builder/src/parser/markdown_sections.dart';
import 'package:markdown_widget_builder/syntax.dart';

/// The one argument [text] holds, as the parser reads it.

Argument _argument(String text) => tokenize('%% X($text)').single.args.single;

void main() {
  group('writeArgument', () {
    const values = [
      'plain',
      'Yes (daily)',
      '',
      ' padded ',
      'a, b',
      'two  spaces',
      'line\nbreak',
      r'back\slash',
      '"quoted"',
      "it's",
      'both " and \'',
      'key=value',
      'a == b',
      '=equals',
      'open (',
      'close )',
      '100%% sure',
      'tab\there',
    ];
    for (final value in values) {
      test('reads back ${_show(value)}', () {
        final arg = _argument(writeArgument(value));
        expect(arg.key, isNull);
        expect(arg.value, value);
      });
    }

    test('quotes when asked', () {
      expect(writeArgument('photo.jpg', quoted: true), '"photo.jpg"');
    });
  });

  group('writeCommand', () {
    CommandDefinition definition(String name) => findCommand(name).definition;

    test('gives required values by position and others by name', () {
      final slider = definition('Slider');
      final text = writeCommand(slider, {
        'name': 'age',
        'min': '0',
        'max': '120',
        'step': null,
      });
      expect(text, '%% Slider(age, max=120)');
      final node = parseDocument(text).single as CommandNode;
      expect(node.arguments['max'], '120');
      expect(node.arguments['min'], '0');
    });

    test('writes a block with its body', () {
      final dropdown = definition('Dropdown-Begin');
      final text = writeCommand(dropdown, {
        'name': 'site',
        'label': 'Site, if known',
      }, body: '- North\n- South');
      final node = parseDocument(text).single as CommandNode;
      expect(node.arguments['label'], 'Site, if known');
      expect(parseList(node.body!), ['North', 'South']);
    });

    test('quotes a parameter that must be quoted', () {
      final image = definition('Image');
      final text = writeCommand(image, {'file': 'my photo.jpg'});
      final node = parseDocument(text).single as CommandNode;
      expect(node.arguments['file'], 'my photo.jpg');
    });

    test('refuses a parameter the command lacks', () {
      expect(
        () => writeCommand(definition('Slider'), {'name': 'a', 'colour': 'x'}),
        throwsArgumentError,
      );
    });
  });

  group('parseDocument', () {
    test('splits text, commands and blocks', () {
      const source =
          'Intro\n'
          '%% InputSL(name)\n'
          '%% Hidden-Begin(more)\n'
          '%% Hidden-Begin(inner)\n'
          'Deep\n'
          '%% Hidden-End\n'
          '%% Hidden-End\n'
          'Outro';
      final nodes = parseDocument(source);
      expect(nodes.map((node) => node.runtimeType), [
        TextNode,
        CommandNode,
        TextNode,
        CommandNode,
        TextNode,
      ]);
      final hidden = nodes[3] as CommandNode;
      expect(hidden.arguments['id'], 'more');
      expect(hidden.head, '%% Hidden-Begin(more)');
      expect(parseDocument(hidden.body!).whereType<CommandNode>().length, 1);
      expect(source.substring(hidden.start, hidden.end), hidden.raw);
    });

    test('keeps a command that cannot be read, with the reason', () {
      final nodes = parseDocument('%% Hidden-Begin(a)\ntext\n%% Slider()');
      final first = nodes.first as InvalidCommandNode;
      expect(first.message, contains('no matching'));
      expect(nodes.last, isA<InvalidCommandNode>());
    });
  });

  group('conditions', () {
    const sources = [
      'smoker == yes',
      'not smoker == yes',
      'age >= 18 and pet in (dog, "guinea pig")',
      'a or b and c',
      '(a or b) and not (c and d)',
      'notes contains "late, again"',
      'traps:count < 16',
      'plot == {last_plot}',
      'word == "and"',
    ];
    for (final source in sources) {
      test('writes back $source', () {
        final condition = parseCondition(source);
        final written = writeCondition(condition);
        expect(writeCondition(parseCondition(written)), written);
        expect(parseCondition(written).names, condition.names);
      });
    }

    test('keeps the grouping of joined tests', () {
      const condition = AllOf([
        AnyOf([Answered('a'), Answered('b')]),
        Not(AllOf([Answered('c'), Answered('d')])),
      ]);
      expect(writeCondition(condition), '(a or b) and not (c and d)');
    });
  });

  group('action lines', () {
    const lines = <ActionLine>[
      (name: 'site', value: null, when: null),
      (name: 'birds', value: '', when: null),
      (name: 'plot', value: '{plot} + 1', when: 'plot'),
      (name: 'note', value: 'when it rains', when: null),
      (name: 'quote', value: '"hi"', when: 'a == b'),
      (name: 'space', value: ' padded', when: null),
    ];
    for (final line in lines) {
      test('reads back ${line.name}', () {
        final text = writeActionLine(
          line.name,
          value: line.value,
          when: line.when,
        );
        expect(readActionLine(text), line);
      });
    }
  });

  test('item fields read back', () {
    final item = writeItemFields('North', {'label': 'North side', 'id': '7'});
    final (:text, :fields) = parseItemFields(item);
    expect(text, 'North');
    expect(fields, {'label': 'North side', 'id': '7'});
  });

  test('a menu item opens the section of its title', () {
    const document = '## One\nFirst\n\n## Two\nSecond\n### Part\nMore';
    expect(markdownSection(document, 'One'), 'First');
    expect(markdownSection(document, 'Two'), 'Second\n### Part\nMore');
    expect(markdownSection(document, 'Three'), '');
  });

  test('every command is listed', () {
    final names = commandDefinitions.map((definition) => definition.name);
    expect(names, containsAll(['InputSL', 'Dropdown', 'Repeat', 'Counts']));
  });
}

String _show(String value) => value.replaceAll('\n', r'\n');
