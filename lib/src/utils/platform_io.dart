/// Platform functions for platforms other than the web, using `dart:io`.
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

import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart'
    show getTemporaryDirectory, getApplicationDocumentsDirectory;

/// Whether a file exists at [path].

Future<bool> fileExists(String path) async {
  final file = File(path);
  return file.exists();
}

/// Writes [bytes] to a temporary file named after [filename] and returns
/// its path.
///
/// The temporary directory may not exist yet (for example in a sandboxed
/// macOS app), so it is created first. A copy of the same size written
/// earlier is reused.

Future<String> writeBytesToTempFile(String filename, Uint8List bytes) async {
  final tempDir = await getTemporaryDirectory();
  final folder = Directory(p.join(tempDir.path, 'markdown_widget_builder'));
  await folder.create(recursive: true);

  final tempFile = File(p.join(folder.path, p.basename(filename)));
  if (await tempFile.exists() && await tempFile.length() == bytes.length) {
    return tempFile.path;
  }
  await tempFile.writeAsBytes(bytes, flush: true);
  return tempFile.path;
}

/// The name of the operating system, such as `macos` or `android`.

String getOperatingSystem() {
  return Platform.operatingSystem;
}

/// The path of the running executable, with links resolved.

String getResolvedExecutable() {
  return Platform.resolvedExecutable;
}

/// The path of the app's documents directory.

Future<String> getApplicationDocumentsPath() async {
  final docDir = await getApplicationDocumentsDirectory();
  return docDir.path;
}

/// Whether a directory exists at [path].

Future<bool> directoryExists(String path) async {
  final dir = Directory(path);
  return dir.exists();
}

/// The contents of the file at [path] as text.

Future<String> readFileAsString(String path) async {
  final file = File(path);
  return file.readAsString();
}

/// The changes made within the directory at [path].

Stream<FileSystemEvent>? watchDirectory(String path) {
  return Directory(path).watch();
}

/// A [File] for [path].

File createFile(String path) {
  return File(path);
}
