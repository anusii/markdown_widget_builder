/// A button that starts a countdown, shown in a bar while it runs.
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

import 'dart:async';

import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import 'package:markdown_widget_builder/src/model/timer_value.dart';
import 'package:markdown_widget_builder/src/utils/alarm.dart';
import 'package:markdown_widget_builder/src/widgets/confirm_dialog.dart';
import 'package:markdown_widget_builder/src/widgets/content_width.dart';

/// The words a countdown shows.

class CountdownText {
  /// Shown on the start button.

  final String start;

  /// Shown on the start button while the count runs.

  final String running;

  /// Shown in the bar while the count runs.

  final String title;

  /// Shown in the bar, and as the heading of the dialogue, when the time is
  /// up.

  final String done;

  /// Shown in the dialogue when the time is up.

  final String notice;

  const CountdownText({
    required this.start,
    required this.running,
    required this.title,
    required this.done,
    required this.notice,
  });
}

/// The `%% Timer-Begin` countdown: a button that starts it and, while it
/// runs, a bar pinned to the top of the survey's scrolling area with the
/// time left and buttons to pause and cancel it. The bar turns amber in the
/// last minute and red when the time is up, when a dialogue says so and,
/// with [alarm], an alarm sounds.
///
/// The state of the count is [value], kept with the answers, so that a
/// count runs on, and ends on time, while the survey is not shown.

class CountdownWidget extends StatefulWidget {
  final int totalSeconds;
  final TimerValue? value;
  final CountdownText text;

  /// Whether to sound an alarm when the time is up.

  final bool alarm;

  /// Asked to start the count. Returns false if it may not start yet, e.g.
  /// because inputs it needs are unanswered; it has then told the user.

  final bool Function() onStart;

  final ValueChanged<TimerValue?> onChanged;

  const CountdownWidget({
    super.key,
    required this.totalSeconds,
    required this.value,
    required this.text,
    required this.alarm,
    required this.onStart,
    required this.onChanged,
  });

  @override
  State<CountdownWidget> createState() => _CountdownWidgetState();
}

class _CountdownWidgetState extends State<CountdownWidget> {
  Timer? _ticker;
  OverlayEntry? _bar;
  bool _tellingTimesUp = false;

  TimerValue? get _value => widget.value;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _follow());
  }

  @override
  void didUpdateWidget(CountdownWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _follow());
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // Place the bar again when the window changes size.

    MediaQuery.sizeOf(context);
    WidgetsBinding.instance.addPostFrameCallback((_) => _bar?.markNeedsBuild());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _removeBar();
    super.dispose();
  }

  void _removeBar() {
    final bar = _bar;
    if (bar == null) return;
    _bar = null;
    bar.remove();
    WidgetsBinding.instance.addPostFrameCallback((_) => bar.dispose());
  }

  /// Ticks while the count runs, and shows the bar while there is a count.
  /// A count that ran out while the survey was not shown ends at once.

  void _follow() {
    if (!mounted) return;
    final value = _value;
    if (value?.phase == TimerPhase.running) {
      _ticker ??= Timer.periodic(const Duration(seconds: 1), (_) => _tick());
      _tick();
    } else {
      _ticker?.cancel();
      _ticker = null;
    }
    if (value == null) {
      _removeBar();
    } else if (_bar == null) {
      _bar = OverlayEntry(builder: _buildBar);
      Overlay.of(context).insert(_bar!);
    } else {
      _bar!.markNeedsBuild();
    }
    setState(() {});
  }

  void _tick() {
    if (!mounted) return;
    final value = _value;
    if (value?.phase != TimerPhase.running) return;
    if (value!.remainingAt(clock.now()) == 0) {
      _ticker?.cancel();
      _ticker = null;
      widget.onChanged(TimerValue.done);
      _timesUp();
    }
    _bar?.markNeedsBuild();
  }

  Future<void> _timesUp() async {
    if (_tellingTimesUp) return;
    _tellingTimesUp = true;
    if (widget.alarm) unawaited(soundAlarm());
    await tellUser(
      context,
      icon: Icons.alarm,
      title: widget.text.done,
      message: widget.text.notice,
    );
    _tellingTimesUp = false;
  }

  void _start() {
    if (widget.onStart()) {
      widget.onChanged(
        TimerValue.running(
          clock.now().add(Duration(seconds: widget.totalSeconds)),
        ),
      );
    }
  }

  void _togglePause() {
    final value = _value;
    if (value == null) return;
    final now = clock.now();
    if (value.phase == TimerPhase.running) {
      widget.onChanged(TimerValue.paused(value.remainingAt(now)));
    } else if (value.phase == TimerPhase.paused) {
      widget.onChanged(
        TimerValue.running(now.add(Duration(seconds: value.remaining))),
      );
    }
  }

  /// The rectangle of the scrolling area that holds the survey, in the
  /// coordinates of the overlay, or null to use the whole overlay.

  Rect? _area(RenderBox overlay) {
    final scrollable = Scrollable.maybeOf(context);
    final box = scrollable?.context.findRenderObject();
    if (box is! RenderBox || !box.hasSize || !box.attached) return null;
    final topLeft = box.localToGlobal(Offset.zero, ancestor: overlay);
    return topLeft & box.size;
  }

  Widget _buildBar(BuildContext overlayContext) {
    final value = _value;
    if (!mounted || value == null) return const SizedBox.shrink();
    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    final area = overlay == null || !overlay.hasSize ? null : _area(overlay);

    final left = value.remainingAt(clock.now());
    final done = value.phase == TimerPhase.done || left == 0;
    final background = done
        ? Colors.red.shade700
        : left <= 60
        ? Colors.amber.shade800
        : const Color(0xFF2E7D32);
    const foreground = Colors.white;

    final bar = Material(
      color: background,
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Row(
          children: [
            const Icon(Icons.timer_outlined, color: foreground),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                done ? widget.text.done : widget.text.title,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: foreground),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '${left ~/ 60}:${(left % 60).toString().padLeft(2, '0')}',
              style: const TextStyle(
                color: foreground,
                fontSize: 22,
                fontWeight: FontWeight.bold,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
            const Spacer(),
            if (!done)
              TextButton(
                style: TextButton.styleFrom(foregroundColor: foreground),
                onPressed: _togglePause,
                child: Text(
                  value.phase == TimerPhase.paused ? 'Resume' : 'Pause',
                ),
              ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: foreground),
              onPressed: () => widget.onChanged(null),
              child: Text(done ? 'Close' : 'Cancel'),
            ),
          ],
        ),
      ),
    );

    return Positioned(
      left: area?.left ?? 0,
      top: area?.top ?? 0,
      width: area?.width ?? overlay?.size.width,
      child: bar,
    );
  }

  @override
  Widget build(BuildContext context) {
    final active = _value != null;
    final button = FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: const Color(0xFF2E7D32),
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 48),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
      onPressed: active ? null : _start,
      icon: Icon(active ? Icons.fiber_manual_record : Icons.play_arrow),
      label: Text(active ? widget.text.running : widget.text.start),
    );

    return Center(
      child: FractionallySizedBox(
        widthFactor: contentFactorOf(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: RowCellScope.maybeOf(context) == null
              ? Align(alignment: Alignment.centerLeft, child: button)
              : SizedBox(width: double.infinity, child: button),
        ),
      ),
    );
  }
}
