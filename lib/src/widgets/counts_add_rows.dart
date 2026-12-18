/// Adds rows to a table of counts, from a list or typed in.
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

/// Adds rows to a counts table: from [pool], searched as one types, or any
/// name typed in.

class CountsAddRows extends StatefulWidget {
  const CountsAddRows({
    super.key,
    required this.pool,
    required this.inTable,
    required this.searchLabel,
    required this.otherLabel,
    required this.onAdd,
  });

  final List<String> pool;
  final Set<String> inTable;
  final String? searchLabel;
  final String? otherLabel;
  final ValueChanged<String> onAdd;

  @override
  State<CountsAddRows> createState() => _CountsAddRowsState();
}

class _CountsAddRowsState extends State<CountsAddRows> {
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  final _typed = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    _typed.dispose();
    super.dispose();
  }

  void _addTyped() {
    widget.onAdd(_typed.text.replaceAll(RegExp(r'[\t\r\n\v\f]+'), ' '));
    _typed.clear();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final labelStyle = Theme.of(context).textTheme.labelLarge;
    final pool = widget.pool;

    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.searchLabel case final String label) ...[
            Text(label, style: labelStyle),
            const SizedBox(height: 8),
            RawAutocomplete<String>(
              textEditingController: _search,
              focusNode: _searchFocus,
              optionsBuilder: (value) {
                final text = value.text.trim().toLowerCase();
                return text.isEmpty
                    ? pool
                    : pool.where((row) => row.toLowerCase().contains(text));
              },
              onSelected: (row) {
                widget.onAdd(row);
                _search.clear();
                _searchFocus.unfocus();
              },
              fieldViewBuilder: (context, controller, focus, submit) =>
                  TextField(
                    controller: controller,
                    focusNode: focus,
                    decoration: InputDecoration(
                      hintText: pool.isEmpty
                          ? 'Nothing to add yet'
                          : 'Type to search…',
                      prefixIcon: const Icon(Icons.search),
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
              optionsViewBuilder: (context, onSelected, options) => Align(
                alignment: Alignment.topLeft,
                child: Material(
                  elevation: 6,
                  borderRadius: BorderRadius.circular(8),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxHeight: 280,
                      maxWidth: 520,
                    ),
                    child: ListView.builder(
                      padding: EdgeInsets.zero,
                      shrinkWrap: true,
                      itemCount: options.length,
                      itemBuilder: (context, index) {
                        final row = options.elementAt(index);
                        final inTable = widget.inTable.contains(row);
                        return ListTile(
                          dense: true,
                          enabled: !inTable,
                          title: Text(row),
                          trailing: Text(
                            inTable ? 'In table' : '+ Add',
                            style: TextStyle(
                              color: inTable ? null : scheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          onTap: inTable ? null : () => onSelected(row),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ],
          if (widget.searchLabel != null && widget.otherLabel != null)
            const SizedBox(height: 12),
          if (widget.otherLabel case final String label) ...[
            Text(label, style: labelStyle),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _typed,
                    decoration: const InputDecoration(
                      hintText: 'Type a new name…',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onSubmitted: (_) => _addTyped(),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: _addTyped,
                  icon: const Icon(Icons.add),
                  label: const Text('Add'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
