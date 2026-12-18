/// Loading the configuration, markdown and media files of a survey.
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
import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show rootBundle;

import 'package:path/path.dart' as p;

import 'package:markdown_widget_builder/src/constants/pkg.dart'
    show defaultConfigFile, mdPath, mediaPath, setMediaPath;
import 'package:markdown_widget_builder/src/utils/platform_io.dart'
    if (dart.library.html) 'package:markdown_widget_builder/src/utils/platform_web.dart'
    as platform_utils;

/// A path given in `md_config.json`.

class PathType {
  final String path;

  PathType({required this.path});

  factory PathType.fromJson(Map<String, dynamic> json) {
    return PathType(path: json['path'] as String);
  }
}

/// The paths of the markdown and media files, as `md_config.json` gives
/// them.

class Config {
  final PathType markdown;
  final PathType media;

  Config({required this.markdown, required this.media});

  factory Config.fromJson(Map<String, dynamic> json) {
    final rawMarkdown = json['markdown'] as Map<String, dynamic>?;
    String markdownPath = '';

    if (rawMarkdown == null) {
      // Without a "markdown" entry, use the default path.

      markdownPath = mdPath;
    } else {
      markdownPath = (rawMarkdown['path'] as String?)?.trim() ?? '';
    }

    final rawMedia = json['media'] as Map<String, dynamic>?;
    String mediaPathLocal = '';

    if (rawMedia == null) {
      mediaPathLocal = mediaPath;
    } else {
      mediaPathLocal = (rawMedia['path'] as String?)?.trim() ?? '';
    }

    return Config(
      markdown: PathType(path: markdownPath),
      media: PathType(path: mediaPathLocal),
    );
  }
}

/// The directory that relative paths are read from: the folder holding the
/// `.app` bundle on macOS, the executable's folder on Windows and Linux, and
/// the documents folder on Android and iOS. Empty on the web.

Future<String> getAppDirectory() async {
  if (kIsWeb) {
    // The web has no file system.

    return '';
  }

  final os = platform_utils.getOperatingSystem();
  final exePath = platform_utils.getResolvedExecutable();

  if (os == 'macos') {
    final exeDir = p.dirname(exePath);
    final contentsDir = p.dirname(exeDir);
    final appDir = p.dirname(contentsDir);
    final outerDir = p.dirname(appDir);
    return outerDir;
  } else if (os == 'windows' || os == 'linux') {
    return p.dirname(exePath);
  } else if (os == 'android' || os == 'ios') {
    final docDirPath = await platform_utils.getApplicationDocumentsPath();
    return docDirPath;
  } else {
    return p.dirname(exePath);
  }
}

/// [rawPath] without trailing separators and normalised, joined to
/// [getAppDirectory] if it is relative.

Future<String> interpretPath(String rawPath) async {
  String trimmed = rawPath;
  while (trimmed.endsWith('/') || trimmed.endsWith('\\')) {
    trimmed = trimmed.substring(0, trimmed.length - 1);
  }

  if (p.isAbsolute(trimmed)) {
    return p.normalize(trimmed);
  }
  final appDir = await getAppDirectory();
  return p.normalize(p.join(appDir, trimmed));
}

/// The configuration in the asset [configAssetPath]. If it cannot be read,
/// [configMapFromApi] is used when given, and otherwise the default paths.
/// [onError] is not called.

Future<Config> loadConfigFromAssets({
  String configAssetPath = defaultConfigFile,
  void Function(String message)? onError,
  Map<String, dynamic>? configMapFromApi,
}) async {
  try {
    final jsonStr = await rootBundle.loadString(configAssetPath);
    final jsonMap = json.decode(jsonStr) as Map<String, dynamic>;
    return Config.fromJson(jsonMap);
  } catch (e) {
    if (configMapFromApi != null && configMapFromApi.isNotEmpty) {
      return Config.fromJson(configMapFromApi);
    }

    // Otherwise, use the default paths.

    return Config(
      markdown: PathType(path: mdPath),
      media: PathType(path: mediaPath),
    );
  }
}

/// Sets the media folder to [rawMediaPath], interpreted by [interpretPath].
/// On the web, for an empty path, and for a folder that does not exist
/// (reported to [onError]), the current media path is kept.

Future<void> loadMediaFiles(
  String rawMediaPath, {
  void Function(String message)? onError,
}) async {
  if (kIsWeb) {
    // The web has no local file system, so media stay in the assets.

    setMediaPath(mediaPath);
    return;
  }

  if (rawMediaPath.trim().isEmpty) {
    setMediaPath(mediaPath);
    return;
  }

  final interpretedMediaPath = await interpretPath(rawMediaPath);
  final dirExists = await platform_utils.directoryExists(interpretedMediaPath);

  if (!dirExists) {
    onError?.call(
      'Media directory not found: $interpretedMediaPath. '
      'Fallback to default: $mediaPath',
    );
    setMediaPath(mediaPath);
  } else {
    setMediaPath(interpretedMediaPath);
  }
}

/// The markdown at [rawPath]: a file, interpreted by [interpretPath], or on
/// the web an asset. An empty path, or one that cannot be found, falls back
/// to the asset at [mdPath]. A missing file is reported to [onError], as is
/// a fallback that cannot be loaded, in which case an error message is
/// returned in place of the markdown.

Future<String> loadMarkdownContent(
  String rawPath, {
  void Function(String message)? onError,
}) async {
  if (kIsWeb) {
    // The web has no local file system, so the path names an asset.

    if (rawPath.trim().isEmpty) {
      return rootBundle.loadString(mdPath);
    }
    try {
      return await rootBundle.loadString(rawPath);
    } catch (e) {
      try {
        return await rootBundle.loadString(mdPath);
      } catch (e) {
        onError?.call('Error loading asset: $e');
        return 'Error: Could not load asset.';
      }
    }
  }

  if (rawPath.trim().isEmpty) {
    return rootBundle.loadString(mdPath);
  }
  final interpretedPath = await interpretPath(rawPath);
  final fileExists = await platform_utils.fileExists(interpretedPath);

  if (!fileExists) {
    onError?.call(
      'Markdown file not found at $interpretedPath. '
      'Fallback to $mdPath from assets.',
    );
    try {
      return await rootBundle.loadString(mdPath);
    } catch (e) {
      onError?.call('Error loading fallback asset: $e');
      return 'Error: Could not load fallback asset.';
    }
  } else {
    return platform_utils.readFileAsString(interpretedPath);
  }
}

/// The value of `FileSystemEvent.modify`, which cannot be imported here
/// because this file also compiles for the web.

const int _fileModified = 2;

/// Calls [onFileContentChanged] with the new content whenever the file at
/// [filePath] is modified, by watching its folder. Returns the subscription
/// for the caller to cancel, or null on the web, where files cannot be
/// watched.

StreamSubscription<dynamic>? watchFileChanges(
  String filePath, {
  required void Function(String newContent) onFileContentChanged,
}) {
  if (kIsWeb) {
    return null;
  }

  final parentDirPath = p.dirname(filePath);
  final watchStream = platform_utils.watchDirectory(parentDirPath);

  if (watchStream == null) {
    return null;
  }

  return watchStream.listen((event) async {
    // Only a change to the file itself matters, not to others in its folder.

    if (event.type == _fileModified && event.path == filePath) {
      final fileExists = await platform_utils.fileExists(filePath);
      if (fileExists) {
        final updated = await platform_utils.readFileAsString(filePath);
        onFileContentChanged(updated);
      }
    }
  });
}
