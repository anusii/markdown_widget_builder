/// A location: found by the device, or typed in.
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

import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;

import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';

import 'package:markdown_widget_builder/src/model/location_value.dart';
import 'package:markdown_widget_builder/src/widgets/confirm_dialog.dart'
    show showSnack;
import 'package:markdown_widget_builder/src/widgets/content_width.dart';

/// Finds where the device is, or explains why it cannot.

Future<LocationValue> locateDevice() async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationProblem(
        'Location services are turned off on this device. Turn them on, or '
        'type the location in.',
      );
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw const LocationProblem(
        'This app may not use the location of this device. Allow it in the '
        "device's settings, or type the location in.",
      );
    }
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.best,
        timeLimit: Duration(seconds: 60),
      ),
    );
    return LocationValue(
      position.latitude,
      position.longitude,
      altitude: position.altitude == 0 ? null : position.altitude,
      accuracy: position.accuracy,
    );
  } on LocationProblem {
    rethrow;
  } on Object catch (e) {
    // Platforms without location, such as Linux, have no plugin at all.

    final missing = '$e'.contains('MissingPlugin') || e is UnimplementedError;
    throw LocationProblem(
      missing
          ? 'This device cannot give its location${kIsWeb ? ' here' : ''}. '
                'Type the location in.'
          : 'Could not find the location: $e',
    );
  }
}

/// Why the location could not be found, in words for the user.

class LocationProblem implements Exception {
  final String message;

  const LocationProblem(this.message);

  @override
  String toString() => message;
}

/// A location, as latitude and longitude, with buttons to find where the
/// device is, type a location in, or clear it.

class LocationField extends StatefulWidget {
  /// Text shown inside the field's border, if any.

  final String? label;
  final LocationValue? value;
  final ValueChanged<LocationValue?> onChanged;

  /// Whether to find the device's location as soon as the field is shown,
  /// while it holds none. A location that cannot be found then is left
  /// empty without a word, as the user did not ask for it.

  final bool auto;

  const LocationField({
    super.key,
    this.label,
    required this.value,
    required this.onChanged,
    this.auto = false,
  });

  @override
  State<LocationField> createState() => _LocationFieldState();
}

class _LocationFieldState extends State<LocationField> {
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    if (widget.auto && widget.value == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.value == null) _locate(quiet: true);
      });
    }
  }

  Future<void> _locate({bool quiet = false}) async {
    setState(() => _locating = true);
    try {
      final found = await locateDevice();
      if (mounted) widget.onChanged(found);
    } on LocationProblem catch (e) {
      if (!mounted) return;
      if (quiet) {
        debugPrint('markdown_widget_builder: ${e.message}');
      } else {
        showSnack(context, e.message);
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _type() async {
    final typed = await showDialog<LocationValue>(
      context: context,
      useRootNavigator: false,
      builder: (context) =>
          _TypeLocation(title: widget.label, value: widget.value),
    );
    if (typed != null) widget.onChanged(typed);
  }

  @override
  Widget build(BuildContext context) {
    final value = widget.value;
    final theme = Theme.of(context);
    return Center(
      child: FractionallySizedBox(
        widthFactor: contentFactorOf(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: InputDecorator(
            isEmpty: value == null && !_locating,
            decoration: InputDecoration(
              border: const OutlineInputBorder(),
              labelText: widget.label,
              prefixIcon: const Icon(Icons.place_outlined),
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Use the location of this device',
                    onPressed: _locating ? null : _locate,
                    icon: _locating
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.my_location),
                  ),
                  IconButton(
                    tooltip: 'Type the location in',
                    onPressed: _type,
                    icon: const Icon(Icons.edit_location_alt_outlined),
                  ),
                  if (value != null)
                    IconButton(
                      tooltip: 'Clear',
                      onPressed: () => widget.onChanged(null),
                      icon: const Icon(Icons.clear),
                    ),
                ],
              ),
            ),
            child: _locating
                ? Text(
                    'Finding the location…',
                    style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                  )
                : value == null
                ? const SizedBox.shrink()
                : Text(
                    [
                      value.toString(),
                      if (value.accuracyText.isNotEmpty) value.accuracyText,
                    ].join('  '),
                  ),
          ),
        ),
      ),
    );
  }
}

/// A dialogue for typing a latitude and longitude in decimal degrees.

class _TypeLocation extends StatefulWidget {
  final String? title;
  final LocationValue? value;

  const _TypeLocation({required this.title, required this.value});

  @override
  State<_TypeLocation> createState() => _TypeLocationState();
}

class _TypeLocationState extends State<_TypeLocation> {
  late final _latitude = TextEditingController(
    text: widget.value?.latitude.toString() ?? '',
  );
  late final _longitude = TextEditingController(
    text: widget.value?.longitude.toString() ?? '',
  );
  String? _error;

  @override
  void dispose() {
    _latitude.dispose();
    _longitude.dispose();
    super.dispose();
  }

  void _done() {
    final latitude = double.tryParse(_latitude.text.trim());
    final longitude = double.tryParse(_longitude.text.trim());
    final value = latitude == null || longitude == null
        ? null
        : LocationValue(latitude, longitude);
    if (value == null || !value.isValid) {
      setState(
        () => _error =
            'Give the latitude (-90 to 90) and longitude (-180 to 180) in '
            'decimal degrees, such as -35.2809 and 149.1300.',
      );
      return;
    }
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    const keyboard = TextInputType.numberWithOptions(
      decimal: true,
      signed: true,
    );
    return AlertDialog(
      title: Text(widget.title ?? 'Location'),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _latitude,
              autofocus: true,
              keyboardType: keyboard,
              decoration: const InputDecoration(
                labelText: 'Latitude',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _longitude,
              keyboardType: keyboard,
              decoration: const InputDecoration(
                labelText: 'Longitude',
                border: OutlineInputBorder(),
              ),
              onSubmitted: (_) => _done(),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _done, child: const Text('Done')),
      ],
    );
  }
}
