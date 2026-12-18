/// The answer to a location: where on the earth something was.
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

import 'package:markdown_widget_builder/src/model/input_value.dart'
    show formatNumber;

/// A place on the earth, in decimal degrees (WGS 84), as a `%% Location`
/// holds it: found by the device, or typed in.

class LocationValue {
  final double latitude;
  final double longitude;

  /// Metres above sea level, when the device gives it.

  final double? altitude;

  /// How far out the position may be, in metres, when the device gives it.

  final double? accuracy;

  const LocationValue(
    this.latitude,
    this.longitude, {
    this.altitude,
    this.accuracy,
  });

  /// Whether the latitude and longitude lie on the earth.

  bool get isValid =>
      latitude.isFinite &&
      longitude.isFinite &&
      latitude.abs() <= 90 &&
      longitude.abs() <= 180;

  /// The location in [text], written as `latitude, longitude`, or null.

  static LocationValue? tryParse(String text) {
    final parts = text.split(RegExp(r'[,\s]+')).where((p) => p.isNotEmpty);
    if (parts.length != 2) return null;
    final latitude = double.tryParse(parts.first);
    final longitude = double.tryParse(parts.last);
    if (latitude == null || longitude == null) return null;
    final value = LocationValue(latitude, longitude);
    return value.isValid ? value : null;
  }

  /// The location in [response], as [toResponse] writes it, or null.

  static LocationValue? fromResponse(Map<Object?, Object?> response) {
    double? number(String key) => switch (response[key]) {
      num value => value.toDouble(),
      String text => double.tryParse(text),
      _ => null,
    };
    final latitude = number('latitude');
    final longitude = number('longitude');
    if (latitude == null || longitude == null) return null;
    final value = LocationValue(
      latitude,
      longitude,
      altitude: number('altitude'),
      accuracy: number('accuracy'),
    );
    return value.isValid ? value : null;
  }

  Map<String, Object?> toResponse() => {
    'latitude': latitude,
    'longitude': longitude,
    'altitude': ?altitude,
    'accuracy': ?accuracy,
  };

  /// The latitude and longitude to six decimal places, about 10 cm.

  @override
  String toString() =>
      '${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}';

  /// How far out the position may be, such as `±5 m`, or empty.

  String get accuracyText =>
      accuracy == null ? '' : '±${formatNumber(accuracy!.roundToDouble())} m';

  @override
  bool operator ==(Object other) =>
      other is LocationValue &&
      other.latitude == latitude &&
      other.longitude == longitude &&
      other.altitude == altitude &&
      other.accuracy == accuracy;

  @override
  int get hashCode => Object.hash(latitude, longitude, altitude, accuracy);
}
