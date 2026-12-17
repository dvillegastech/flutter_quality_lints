import 'dart:convert';
import 'dart:typed_data';

/// A 1x1 transparent PNG, so the app needs neither assets nor network images.
final Uint8List placeholderImage = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA'
  '60e6kgAAAABJRU5ErkJggg==',
);

String formatCents(int cents) =>
    '${cents ~/ 100},${(cents % 100).toString().padLeft(2, '0')} €';
