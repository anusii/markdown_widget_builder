/// Saving and submitting survey responses.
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

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;

import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:universal_web/js_interop.dart';
import 'package:universal_web/web.dart' as web;

import 'package:markdown_widget_builder/src/constants/pkg.dart'
    show defaultFileName;

const JsonEncoder _jsonEncoder = JsonEncoder.withIndent('  ');

/// A JSON file name derived from [title], e.g. `my_survey.json`.

String fileNameFor(String title) {
  final base = title
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');
  return base.isEmpty ? defaultFileName : '$base.json';
}

/// Saves or submits survey responses and reports the outcome in a snack bar.

class ResponseSaver {
  final BuildContext context;

  const ResponseSaver(this.context);

  /// Saves [responses] as a JSON file, suggesting [fileName]. The user
  /// chooses the final name and location.

  Future<void> saveAsJson(
    Map<String, dynamic> responses,
    String fileName,
  ) async {
    final bytes = utf8.encode(_jsonEncoder.convert(responses));
    debugPrint('Collected responses:\n${_jsonEncoder.convert(responses)}');

    if (kIsWeb) {
      await _download(bytes, fileName);
    } else {
      await _saveWithPicker(bytes, fileName);
    }
  }

  /// Sends [responses] to [url] as JSON in a POST request.

  Future<void> submit(Map<String, dynamic> responses, String url) async {
    final messenger = ScaffoldMessenger.of(context);

    try {
      final response = await http.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(responses),
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        _show(messenger, 'Submission successful');
      } else {
        debugPrint('Response body: ${response.body}');
        _show(
          messenger,
          'Submission failed: ${response.statusCode} ${response.reasonPhrase}',
        );
      }
    } catch (e) {
      debugPrint('Submission failed: $e');
      _show(
        messenger,
        'Submission failed: $e. Did you set up the online submission '
        'correctly?',
      );
    }
  }

  /// Desktop and mobile: asks for a location with the system save dialogue.

  Future<void> _saveWithPicker(List<int> bytes, String fileName) async {
    final messenger = ScaffoldMessenger.of(context);

    try {
      final savedAt = await FilePicker.saveFile(
        dialogTitle: 'Please choose a filename and path to save the result',
        fileName: fileName,
        bytes: Uint8List.fromList(bytes),
        mimeType: 'application/json',
        darwinOptions: const DarwinOptions(saveExtensions: ['json']),
        windowsOptions: const WindowsOptions(saveExtensions: ['json']),
        linuxOptions: const LinuxOptions(saveExtensions: ['json']),
      );
      _show(
        messenger,
        savedAt == null ? 'Save cancelled.' : 'Saved as $savedAt',
      );
    } catch (e) {
      debugPrint('Error saving file: $e');
      _show(messenger, 'Error saving file: $e');
    }
  }

  /// Web: asks for a file name, then downloads the file.

  Future<void> _download(List<int> bytes, String fileName) async {
    final messenger = ScaffoldMessenger.of(context);
    final controller = TextEditingController(text: fileName);

    final chosen = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Save As'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'Enter filename'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (chosen == null || chosen.trim().isEmpty) {
      _show(messenger, 'Save cancelled.');
      return;
    }
    final name = chosen.endsWith('.json') ? chosen : '$chosen.json';

    final blob = web.Blob(
      [Uint8List.fromList(bytes).buffer.toJS].toJS,
      web.BlobPropertyBag(type: 'application/json'),
    );
    final url = web.URL.createObjectURL(blob);
    final anchor = web.HTMLAnchorElement()
      ..href = url
      ..download = name;
    web.document.body?.append(anchor);
    anchor.click();
    anchor.remove();
    web.URL.revokeObjectURL(url);

    _show(messenger, 'Downloaded as $name');
  }

  void _show(ScaffoldMessengerState messenger, String message) {
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }
}
