/// The state of a countdown timer.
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

/// Where a `%% Timer-Begin` countdown has got to.

enum TimerPhase { running, paused, done }

/// The state of a countdown, kept with the answers so that it carries on,
/// and ends on time, when the survey is shown again.
///
/// A timer that has not been started, or was cancelled, has no value.

class TimerValue {
  final TimerPhase phase;

  /// When a running count reaches 0.

  final DateTime? ends;

  /// The seconds left on a paused count.

  final int remaining;

  const TimerValue._(this.phase) : ends = null, remaining = 0;

  /// A count running until [ends].

  TimerValue.running(DateTime this.ends)
    : phase = TimerPhase.running,
      remaining = 0;

  /// A count paused with [remaining] seconds left.

  const TimerValue.paused(this.remaining)
    : phase = TimerPhase.paused,
      ends = null;

  /// A count that has reached 0.

  static const TimerValue done = TimerValue._(TimerPhase.done);

  /// The seconds left at [now].

  int remainingAt(DateTime now) => switch (phase) {
    TimerPhase.running =>
      (ends!.difference(now).inMilliseconds / 1000).ceil().clamp(0, 1 << 31),
    TimerPhase.paused => remaining,
    TimerPhase.done => 0,
  };

  /// The value as the output writes it.

  Map<String, Object> toResponse() => {
    'state': phase.name,
    if (ends != null) 'ends': ends!.toUtc().toIso8601String(),
    if (phase == TimerPhase.paused) 'remaining': remaining,
  };

  /// The value in [response], as [toResponse] writes it, or null.

  static TimerValue? fromResponse(Object? response) {
    if (response is! Map) return null;
    switch (response['state']) {
      case 'running':
        final ends = DateTime.tryParse('${response['ends']}');
        return ends == null ? null : TimerValue.running(ends.toLocal());
      case 'paused':
        final remaining = response['remaining'];
        return remaining is num ? TimerValue.paused(remaining.toInt()) : null;
      case 'done':
        return done;
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is TimerValue &&
      other.phase == phase &&
      other.ends == ends &&
      other.remaining == remaining;

  @override
  int get hashCode => Object.hash(phase, ends, remaining);
}
