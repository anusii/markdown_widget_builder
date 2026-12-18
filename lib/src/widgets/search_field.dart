/// A dropdown with many options, searched as one types.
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

import 'package:material_ui/material_ui.dart';

import 'package:markdown_widget_builder/src/widgets/content_width.dart';

/// A field for choosing one of many options, such as a list of sites or
/// species: tapping it opens a list that narrows as one types. It shows
/// [value], which the survey may change, and is disabled without options.

class SearchField extends StatelessWidget {
  /// Text shown inside the field's border, if any.

  final String? label;
  final List<String> options;

  /// The text shown for options that are not shown as their value.

  final Map<String, String> labels;

  final String? value;
  final ValueChanged<String?> onChanged;

  const SearchField({
    super.key,
    this.label,
    required this.options,
    this.labels = const {},
    this.value,
    required this.onChanged,
  });

  String _shown(String option) => labels[option] ?? option;

  Future<void> _choose(BuildContext context) async {
    final chosen = await showDialog<String>(
      context: context,
      useRootNavigator: false,
      builder: (context) => _SearchDialog(
        title: label,
        options: options,
        shown: _shown,
        value: value,
      ),
    );
    if (chosen != null && chosen != value) onChanged(chosen);
  }

  @override
  Widget build(BuildContext context) {
    final current = value != null && options.contains(value) ? value : null;
    final enabled = options.isNotEmpty;
    return Center(
      child: FractionallySizedBox(
        widthFactor: contentFactorOf(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: InkWell(
            onTap: enabled ? () => _choose(context) : null,
            borderRadius: BorderRadius.circular(4),
            child: InputDecorator(
              isEmpty: current == null,
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                labelText: label,
                enabled: enabled,
                suffixIcon: current == null
                    ? const Icon(Icons.search)
                    : IconButton(
                        tooltip: 'Clear',
                        icon: const Icon(Icons.clear),
                        onPressed: () => onChanged(null),
                      ),
              ),
              child: Text(
                current == null ? '' : _shown(current),
                overflow: TextOverflow.ellipsis,
                maxLines: 2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A dialogue listing the options, narrowed to those whose value or label
/// holds every word typed.

class _SearchDialog extends StatefulWidget {
  final String? title;
  final List<String> options;
  final String Function(String) shown;
  final String? value;

  const _SearchDialog({
    required this.title,
    required this.options,
    required this.shown,
    required this.value,
  });

  @override
  State<_SearchDialog> createState() => _SearchDialogState();
}

class _SearchDialogState extends State<_SearchDialog> {
  String _query = '';

  List<String> get _matches {
    final words = _query
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty);
    if (words.isEmpty) return widget.options;
    return [
      for (final option in widget.options)
        if ('$option ${widget.shown(option)}'.toLowerCase() case final text
            when words.every(text.contains))
          option,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final matches = _matches;
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      title: widget.title == null ? null : Text(widget.title!),
      contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      content: SizedBox(
        width: 480,
        height: 420,
        child: Column(
          children: [
            TextField(
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'Type to search…',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (text) => setState(() => _query = text.trim()),
              onSubmitted: (_) {
                if (matches.length == 1) Navigator.of(context).pop(matches[0]);
              },
            ),
            const SizedBox(height: 8),
            Expanded(
              child: matches.isEmpty
                  ? Center(
                      child: Text(
                        'Nothing matches "$_query".',
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    )
                  : ListView.builder(
                      itemCount: matches.length,
                      itemBuilder: (context, index) {
                        final option = matches[index];
                        final selected = option == widget.value;
                        return ListTile(
                          dense: true,
                          selected: selected,
                          title: Text(widget.shown(option)),
                          trailing: selected ? const Icon(Icons.check) : null,
                          onTap: () => Navigator.of(context).pop(option),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}
