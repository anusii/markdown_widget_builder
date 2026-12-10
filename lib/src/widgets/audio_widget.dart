/// Audio playback widget.
///
// Time-stamp: <Tuesday 2024-11-12 20:23:32 +1100 Graham Williams>
///
/// Copyright (C) 2024, Software Innovation Institute, ANU.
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

import 'package:flutter/foundation.dart' show kIsWeb;

import 'package:audioplayers/audioplayers.dart';
import 'package:material_ui/material_ui.dart';

import 'package:markdown_widget_builder/src/constants/pkg.dart'
    show contentWidthFactor;
import 'package:markdown_widget_builder/src/utils/media_file.dart';

/// An audio player for a file in the media folder, with a position slider
/// and play, pause and stop buttons.

class AudioWidget extends StatefulWidget {
  final String filename;

  const AudioWidget({super.key, required this.filename});

  @override
  State<AudioWidget> createState() => _AudioWidgetState();
}

class _AudioWidgetState extends State<AudioWidget> {
  final AudioPlayer _player = AudioPlayer();
  final List<StreamSubscription<Object?>> _subscriptions = [];

  Source? _source;
  bool _failed = false;

  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  PlayerState? _playerState;

  @override
  void initState() {
    super.initState();
    _openAudio();
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _player.dispose();
    super.dispose();
  }

  Future<void> _openAudio() async {
    try {
      // On the web, AssetSource takes a path relative to the assets folder.

      final Source source = kIsWeb
          ? AssetSource(_relativeToAssets(mediaFilePath(widget.filename)))
          : DeviceFileSource(await localMediaFile(widget.filename));
      await _player.setSource(source);
      if (!mounted) return;

      _subscriptions.addAll([
        _player.onDurationChanged.listen((d) => _set(() => _duration = d)),
        _player.onPositionChanged.listen((p) => _set(() => _position = p)),
        _player.onPlayerStateChanged.listen(
          (s) => _set(() => _playerState = s),
        ),
      ]);
      _set(() => _source = source);
    } catch (e) {
      debugPrint('Cannot open audio ${widget.filename}: $e');
      _set(() => _failed = true);
    }
  }

  static String _relativeToAssets(String path) =>
      path.startsWith('assets/') ? path.substring('assets/'.length) : path;

  void _set(VoidCallback change) {
    if (mounted) setState(change);
  }

  /// Pauses while playing, resumes while paused, and otherwise plays from
  /// the start.

  Future<void> _togglePlay(Source source) async {
    switch (_playerState) {
      case PlayerState.playing:
        await _player.pause();
      case PlayerState.paused:
        await _player.resume();
      default:
        await _player.play(source);
    }
  }

  Future<void> _stop() async {
    await _player.stop();
    _set(() => _position = Duration.zero);
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) return const Center(child: Text('Audio not found'));

    final source = _source;
    if (source == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final totalMs = _duration.inMilliseconds;
    final currentMs = _position.inMilliseconds.clamp(0, totalMs);

    return Center(
      child: FractionallySizedBox(
        widthFactor: contentWidthFactor,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Slider(
              value: currentMs.toDouble(),
              max: totalMs > 0 ? totalMs.toDouble() : 1.0,
              onChanged: totalMs > 0
                  ? (value) =>
                        _player.seek(Duration(milliseconds: value.toInt()))
                  : null,
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: Icon(
                    _playerState == PlayerState.playing
                        ? Icons.pause
                        : Icons.play_arrow,
                  ),
                  onPressed: () => _togglePlay(source),
                ),
                IconButton(icon: const Icon(Icons.stop), onPressed: _stop),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
