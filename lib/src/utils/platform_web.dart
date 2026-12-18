/// Platform functions for the web, where most do nothing.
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

import 'dart:typed_data';

/// Always false: the web has no local files.

Future<bool> fileExists(String path) async {
  return false;
}

/// Throws an [UnsupportedError]: the web has no temporary files.

Future<String> writeBytesToTempFile(String filename, Uint8List bytes) async {
  throw UnsupportedError('writeBytesToTempFile is not supported on web');
}

/// Always `web`.

String getOperatingSystem() {
  return 'web';
}

/// Always empty: the web has no executable.

String getResolvedExecutable() {
  return '';
}

/// Always empty: the web has no documents directory.

Future<String> getApplicationDocumentsPath() async {
  return '';
}

/// Always false: the web has no local directories.

Future<bool> directoryExists(String path) async {
  return false;
}

/// Throws an [UnsupportedError]: the web has no local files.

Future<String> readFileAsString(String path) async {
  throw UnsupportedError('readFileAsString is not supported on web');
}

/// Always null: the web cannot watch files.

Stream<dynamic>? watchDirectory(String path) {
  return null;
}

/// Throws an [UnsupportedError]: the web has no `File`.

dynamic createFile(String path) {
  throw UnsupportedError('createFile is not supported on web');
}
