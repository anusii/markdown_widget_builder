/// Locating media files in the media folder or the bundled assets.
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

import 'package:flutter/services.dart' show rootBundle;

import 'package:markdown_widget_builder/src/constants/pkg.dart' show mediaPath;
import 'package:markdown_widget_builder/src/utils/platform_io.dart'
    if (dart.library.html) 'package:markdown_widget_builder/src/utils/platform_web.dart'
    as platform_utils;

/// The path of media file [filename] in the media folder.

String mediaFilePath(String filename) => '$mediaPath/$filename';

/// Whether the media folder is part of the app's bundled assets rather than a
/// folder on disk.

bool get mediaIsBundled =>
    mediaPath.startsWith('assets/') || mediaPath.startsWith(r'assets\');

/// The path on disk of media file [filename], whose media folder is on disk.
/// Returns null if the file does not exist there.

Future<String?> mediaFileOnDisk(String filename) async {
  if (mediaIsBundled) return null;
  final path = mediaFilePath(filename);
  if (!await platform_utils.fileExists(path)) return null;
  return path.startsWith('file://') ? Uri.parse(path).toFilePath() : path;
}

/// A path on disk for media file [filename], for players that cannot read
/// bundled assets: the file itself, or a temporary copy of the bundled asset.
/// Not available on the web. Throws if the file exists in neither place.

Future<String> localMediaFile(String filename) async {
  final onDisk = await mediaFileOnDisk(filename);
  if (onDisk != null) return onDisk;

  final data = await rootBundle.load(mediaFilePath(filename));
  return platform_utils.writeBytesToTempFile(
    filename,
    data.buffer.asUint8List(),
  );
}
