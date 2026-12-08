/// An example of loading a markdown with 4 surveys and rendering them.
///
// Time-stamp: <Tuesday 2025-08-26 11:58:24 +1000 Graham Williams>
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
import 'package:material_ui/material_ui.dart';

import 'package:markdown_widget_builder/markdown_widget_builder.dart';

/// Where the Submit buttons without a URL of their own send the answers.
/// Start the test server with `make server`.

const String _submitUrl = 'http://127.0.0.1:8081/receive-json';

const String _pageTitle = 'Markdown Widget Builder Example';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: applicationName,
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const MarkdownExamplePage(),
    );
  }
}

class MarkdownExamplePage extends StatefulWidget {
  const MarkdownExamplePage({super.key});

  @override
  State<MarkdownExamplePage> createState() => _MarkdownExamplePageState();
}

class _MarkdownExamplePageState extends State<MarkdownExamplePage> {
  bool _isLoadingConfig = true;
  Object? _configLoadError;

  StreamSubscription<dynamic>? _fileWatchSub;
  String _markdownContent = 'Loading...';

  @override
  void initState() {
    super.initState();
    _initApp();
  }

  Future<void> _initApp() async {
    try {
      final fallbackMap = {
        'markdown': {'path': ''},
        'media': {'path': ''},
      };

      // Load the config from assets.

      final config = await loadConfigFromAssets(
        onError: (msg) => _showErrorDialog(msg),
        configMapFromApi: fallbackMap,
      );

      // Set the media path (if present) or fallback to assets.

      await loadMediaFiles(
        config.media.path,
        onError: (msg) => _showErrorDialog(msg),
      );

      // Load the markdown content (or fallback).

      final content = await loadMarkdownContent(
        config.markdown.path,
        onError: (msg) => _showErrorDialog(msg),
      );
      setState(() => _markdownContent = content);

      // Watch file changes (if local path is valid and not on web).
      // watchFileChanges returns null on web or if file watching is unavailable.

      if (!kIsWeb) {
        final interpretedPath = await interpretPath(config.markdown.path);
        _fileWatchSub?.cancel();
        _fileWatchSub = watchFileChanges(
          interpretedPath,
          onFileContentChanged: (newContent) {
            setState(() => _markdownContent = newContent);
          },
        );
      }
    } catch (e) {
      setState(() => _configLoadError = e);
    } finally {
      setState(() => _isLoadingConfig = false);
    }
  }

  /// Show error dialogue.

  void _showErrorDialog(String message) {
    if (!mounted) return;
    debugPrint(message);
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Error Occurred'),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _fileWatchSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // If still loading config, show a loading indicator.

    if (_isLoadingConfig) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // If loading config had an error, show an error message.

    if (_configLoadError != null) {
      return Scaffold(
        appBar: AppBar(title: const Text(_pageTitle)),
        body: Center(child: Text('Error: $_configLoadError')),
      );
    }

    // If config is successfully loaded, show main UI.

    return Scaffold(
      appBar: AppBar(title: const Text(_pageTitle)),
      body: SurveyView(title: 'Sample Markdown', content: _markdownContent),
    );
  }
}

/// A page showing one survey, opened from the menu.

class MarkdownDetailPage extends StatelessWidget {
  final String title;
  final String content;

  const MarkdownDetailPage({
    super.key,
    required this.title,
    required this.content,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SurveyView(title: title, content: content),
    );
  }
}

/// A scrolling survey. Menu items open a [MarkdownDetailPage], and the
/// buttons submit to [_submitUrl] or show the answers in a dialogue.

class SurveyView extends StatelessWidget {
  final String title;
  final String content;

  const SurveyView({super.key, required this.title, required this.content});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: MarkdownWidgetBuilder(
        content: content,
        title: title,
        submitUrl: _submitUrl,
        onSubmit: (responses) => _showResponses(context, responses),
        onMenuItemSelected: (selectedTitle, selectedContent) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => MarkdownDetailPage(
                title: selectedTitle,
                content: selectedContent,
              ),
            ),
          );
        },
      ),
    );
  }

  /// Shows the answers passed to `onSubmit` by a `callback` button.

  void _showResponses(BuildContext context, Map<String, dynamic> responses) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Answers'),
        content: SingleChildScrollView(
          child: SelectableText(
            const JsonEncoder.withIndent('  ').convert(responses),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
