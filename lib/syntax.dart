/// Reads and writes the markdown of forms without showing them.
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

// For tools, such as form designers, that read a form as the builder does
// and write markdown the builder reads back unchanged. Import this library
// separately from the widgets, as some of its names, such as `Comparator`,
// clash with `dart:core`.

export 'src/commands/command.dart'
    show CommandDefinition, CommandError, ParamSpec;
export 'src/commands/registry.dart'
    show CommandPart, commandDefinitions, findCommand;
export 'src/logic/assignment.dart' show ActionLine, readActionLine;
export 'src/logic/condition.dart'
    show AllOf, Answered, AnyOf, Comparator, Comparison, Condition, Not;
export 'src/logic/condition_parser.dart'
    show ConditionFormatException, conditionKeywords, parseCondition;
export 'src/logic/condition_writer.dart'
    show writeCondition, writeConditionValue;
export 'src/logic/value_template.dart' show ValueTemplate, builtInValues;
export 'src/model/cell_width.dart'
    show AutoWidth, CellWidth, PercentWidth, resolveWidths, tryParsePixels;
export 'src/parser/argument_binder.dart' show bindArguments;
export 'src/parser/command_scanner.dart' show Argument, CommandToken, tokenize;
export 'src/parser/list_parsing.dart'
    show parseGroupedList, parseItemFields, parseList;
export 'src/parser/syntax_tree.dart'
    show CommandNode, InvalidCommandNode, SyntaxNode, TextNode, parseDocument;
export 'src/parser/syntax_writer.dart'
    show writeActionLine, writeArgument, writeCommand, writeItemFields;
export 'src/utils/colour.dart' show parseColour;
export 'src/utils/identifier.dart' show isIdentifier;
export 'src/utils/parse_time_string.dart' show parseTimeString;
