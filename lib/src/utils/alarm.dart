/// A short alarm, made rather than read from a file.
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

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart';

import 'package:audioplayers/audioplayers.dart';

/// Eight beeps over about three seconds, alternating between two pitches,
/// as a WAV file: 16-bit mono at 22 050 Hz.

Uint8List alarmSound() {
  const rate = 22050;
  const beeps = 8;
  const spacing = 0.4;
  const length = 0.35;
  final samples = (rate * (spacing * (beeps - 1) + length)).ceil();
  final pcm = Int16List(samples);
  for (var beep = 0; beep < beeps; beep++) {
    final frequency = beep.isOdd ? 880.0 : 1320.0;
    final start = (beep * spacing * rate).round();
    final count = (length * rate).round();
    for (var i = 0; i < count && start + i < samples; i++) {
      final t = i / rate;

      // A triangle wave whose volume rises quickly and fades, as in the
      // HTML form's alarm.

      final phase = (t * frequency) % 1.0;
      final wave = phase < 0.5 ? 4 * phase - 1 : 3 - 4 * phase;
      final envelope = math.min(1.0, t / 0.02) * math.exp(-t * 8);
      pcm[start + i] = (wave * envelope * 0.4 * 32767).round();
    }
  }

  final data = pcm.buffer.asUint8List();
  final header = ByteData(44)
    ..setUint32(0, 0x52494646) // RIFF
    ..setUint32(4, 36 + data.length, Endian.little)
    ..setUint32(8, 0x57415645) // WAVE
    ..setUint32(12, 0x666d7420) // fmt
    ..setUint32(16, 16, Endian.little)
    ..setUint16(20, 1, Endian.little) // PCM
    ..setUint16(22, 1, Endian.little) // mono
    ..setUint32(24, rate, Endian.little)
    ..setUint32(28, rate * 2, Endian.little)
    ..setUint16(32, 2, Endian.little)
    ..setUint16(34, 16, Endian.little)
    ..setUint32(36, 0x64617461) // data
    ..setUint32(40, data.length, Endian.little);
  return Uint8List.fromList([...header.buffer.asUint8List(), ...data]);
}

AudioPlayer? _player;

/// Sounds the alarm, and buzzes where the device can. Falls back to the
/// system's alert sound if the alarm cannot be played.

Future<void> soundAlarm() async {
  HapticFeedback.heavyImpact();
  try {
    final player = _player ??= AudioPlayer();
    await player.stop();
    await player.play(BytesSource(alarmSound(), mimeType: 'audio/wav'));
  } catch (_) {
    await SystemSound.play(SystemSoundType.alert);
  }
}
