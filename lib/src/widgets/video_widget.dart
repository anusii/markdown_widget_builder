/// Video playback widget.
///
// Time-stamp: <Tuesday 2024-11-12 20:18:13 +1100 Graham Williams>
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

import 'package:flutter/foundation.dart' show kIsWeb;

import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import 'package:markdown_widget_builder/src/utils/media_file.dart';
import 'package:markdown_widget_builder/src/widgets/content_width.dart';

/// A video player for a file in the media folder.

class VideoWidget extends StatefulWidget {
  final String filename;

  const VideoWidget({super.key, required this.filename});

  @override
  State<VideoWidget> createState() => _VideoWidgetState();
}

class _VideoWidgetState extends State<VideoWidget> {
  // The controller must exist before the player opens the file; otherwise
  // the player has no video output and plays only the sound.

  late final Player _player;
  late final VideoController _controller;
  bool _ready = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();

    // Initialised here rather than with the survey, so that a survey with no
    // video needs none of the native libraries media_kit loads (libmpv).
    // Calling it again does nothing.

    MediaKit.ensureInitialized();
    _player = Player();
    _controller = VideoController(_player);
    _openVideo();
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _openVideo() async {
    try {
      // On the web, media_kit plays bundled assets by URL.

      final source = kIsWeb
          ? 'assets/${mediaFilePath(widget.filename)}'
          : Uri.file(await localMediaFile(widget.filename)).toString();
      await _player.open(Media(source), play: false);
      if (mounted) setState(() => _ready = true);
    } catch (e) {
      debugPrint('Cannot open video ${widget.filename}: $e');
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) return const Center(child: Text('Video not found'));

    if (!_ready) return const Center(child: CircularProgressIndicator());

    return Center(
      child: FractionallySizedBox(
        widthFactor: contentFactorOf(context),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: Focus(
            canRequestFocus: false,
            child: Video(controller: _controller),
          ),
        ),
      ),
    );
  }
}
