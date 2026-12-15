/// Commands for media, timers, spacing and page breaks.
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

import 'package:flutter/widgets.dart';

import 'package:markdown_widget_builder/src/commands/command.dart';
import 'package:markdown_widget_builder/src/commands/logic_commands.dart';
import 'package:markdown_widget_builder/src/model/cell_width.dart';
import 'package:markdown_widget_builder/src/model/input_type.dart';
import 'package:markdown_widget_builder/src/model/timer_value.dart';
import 'package:markdown_widget_builder/src/utils/parse_time_string.dart';
import 'package:markdown_widget_builder/src/widgets/audio_widget.dart';
import 'package:markdown_widget_builder/src/widgets/confirm_dialog.dart';
import 'package:markdown_widget_builder/src/widgets/countdown_widget.dart';
import 'package:markdown_widget_builder/src/widgets/image_widget.dart';
import 'package:markdown_widget_builder/src/widgets/row_layout.dart';
import 'package:markdown_widget_builder/src/widgets/slot_widget.dart';
import 'package:markdown_widget_builder/src/widgets/timer_widget.dart';
import 'package:markdown_widget_builder/src/widgets/video_widget.dart';

/// A file in the media folder, written in quotes, e.g. `"clinic.jpg"` or
/// `"photos/clinic.jpg"`.

const ParamSpec _file = ParamSpec('file', required: true, quoted: true);

/// Media, timers, the app's own widgets, spacing and page breaks.

final List<CommandDefinition> contentCommands = [
  CommandDefinition(
    'Image',
    params: const [_file, ParamSpec('width'), ParamSpec('height')],
    render: (ctx, call) => ctx.page.add(
      ImageWidget(
        filename: _fileName(call),
        width: call.positiveNumber('width'),
        height: call.positiveNumber('height'),
      ),
    ),
  ),
  CommandDefinition(
    'Video',
    params: const [_file],
    render: (ctx, call) => ctx.page.add(VideoWidget(filename: _fileName(call))),
  ),
  CommandDefinition(
    'Audio',
    params: const [_file],
    render: (ctx, call) => ctx.page.add(AudioWidget(filename: _fileName(call))),
  ),
  const CommandDefinition(
    'Timer',
    params: [ParamSpec('time', required: true)],
    render: _renderTimer,
  ),
  const CommandDefinition.block(
    'Timer',
    params: [
      ParamSpec('name', required: true),
      ParamSpec('time', required: true),
      ParamSpec('label', fallback: 'Start'),
      ParamSpec('running', fallback: 'Running…'),
      ParamSpec('title', fallback: 'Time left'),
      ParamSpec('done', fallback: "Time's up!"),
      ParamSpec('notice', fallback: 'The time is up.'),
      ParamSpec('message'),
      ParamSpec('alarm', fallback: 'yes'),
    ],
    input: InputType.timer,
    render: _renderCountdown,
  ),
  const CommandDefinition(
    'Slot',
    params: [ParamSpec('name', required: true)],
    render: _renderSlot,
  ),
  CommandDefinition(
    'EmptyLine',
    render: (ctx, call) => ctx.page.add(SizedBox(height: _lineHeight(ctx))),
  ),
  const CommandDefinition(
    'Spacer',
    params: [ParamSpec('size')],
    render: _renderSpacer,
  ),
  const CommandDefinition(
    'PageBreak',
    params: [ParamSpec('when')],
    render: _renderPageBreak,
  ),
];

/// A new page, shown only while `when` holds, if given: a page that is not
/// needed for the answers given is skipped.

void _renderPageBreak(CommandContext ctx, Invocation call) {
  final when = call.condition('when');
  if (when == null) {
    ctx.page.pageBreak();
    return;
  }
  ctx.requireInputs(when.names);
  final state = ctx.state;
  ctx.page.pageBreak(isShown: () => when.holds(state));
}

/// The file name in `file`. It may not contain a line break, which is what
/// `\n` in a Windows-style path such as `photos\new.jpg` becomes.

String _fileName(Invocation call) {
  final name = call.text('file');
  if (name.contains('\n')) {
    throw const CommandError(
      '"file" may not contain a line break. Separate folders with "/", '
      'not "\\".',
    );
  }
  return name;
}

/// The height of one line of text, used by `EmptyLine`.

double _lineHeight(CommandContext ctx) =>
    DefaultTextStyle.of(ctx.context).style.fontSize ?? 16;

/// Blank space. In a row it is horizontal, [size] wide (a percentage, pixels
/// or `auto`, the default); elsewhere it is vertical, [size] pixels high
/// (one line by default).

void _renderSpacer(CommandContext ctx, Invocation call) {
  if (ctx.inRow) {
    ctx.page.add(RowSpacer(width: call.width('size') ?? const AutoWidth()));
    return;
  }

  final raw = call['size'];
  if (raw == null) {
    ctx.page.add(SizedBox(height: _lineHeight(ctx)));
    return;
  }
  final height = tryParsePixels(raw);
  if (height == null) {
    throw CommandError(
      'Outside a row, a spacer is vertical space and "size" must be a '
      'number of pixels, such as 24 or 24px, not "$raw". Percentages and '
      'auto work only inside a row.',
    );
  }
  ctx.page.add(SizedBox(height: height));
}

/// The widget the app gave for slot `name`, through
/// `MarkdownWidgetBuilder.slots`.

void _renderSlot(CommandContext ctx, Invocation call) {
  final name = call.identifier('name');
  final child = ctx.config.slots[name];
  if (child == null) {
    final known = ctx.config.slots.keys;
    throw CommandError(
      'The app gives no widget for the slot "$name". '
      '${known.isEmpty ? 'It gives none at all.' : 'It gives: ${known.join(', ')}.'}',
    );
  }
  ctx.page.add(SlotWidget(name: name, child: child));
}

void _renderTimer(CommandContext ctx, Invocation call) {
  final seconds = parseTimeString(call['time']!);
  if (seconds == null) {
    throw CommandError(
      'Invalid time "${call['time']}". '
      'Write it like 1h30m0s, 45m, 30s or 90.',
    );
  }
  ctx.page.add(TimerWidget(totalSeconds: seconds));
}

/// `%% Timer-Begin(name, time, ...)`: a button that starts a countdown once
/// the inputs listed are answered, giving the answers listed as
/// `- name = value` as it starts.

void _renderCountdown(CommandContext ctx, Invocation call) {
  final name = call.identifier('name');
  final seconds = parseTimeString(call['time']!);
  if (seconds == null || seconds <= 0) {
    throw CommandError(
      'Invalid time "${call['time']}". Write it like 5m, 1h30m or 90.',
    );
  }
  final alarm = switch (call['alarm']!.trim()) {
    'yes' => true,
    'no' => false,
    final other => throw CommandError(
      '"alarm" must be yes or no, not "$other".',
    ),
  };
  final (:required, :assignments) = actionListOf(call);
  ctx.requireInputs(required);
  checkAssignments(ctx, assignments);

  final state = ctx.state;
  ctx.registerInput(name, InputType.timer, label: call['title']);
  ctx.page.add(
    Builder(
      builder: (context) => CountdownWidget(
        totalSeconds: seconds,
        value: state.valueOf<TimerValue>(name),
        alarm: alarm,
        text: CountdownText(
          start: call['label']!,
          running: call['running']!,
          title: call['title']!,
          done: call['done']!,
          notice: call['notice']!,
        ),
        onStart: () {
          final missing = state.validate(required);
          if (missing.isNotEmpty) {
            ctx.rebuild();
            showSnack(
              context,
              call['message'] ??
                  'Please fill in first: '
                      '${missing.map(state.describe).join(', ')}',
            );
            return false;
          }
          state.assign(assignments);
          return true;
        },
        onChanged: (value) => ctx.update(name, value),
      ),
    ),
  );
}
