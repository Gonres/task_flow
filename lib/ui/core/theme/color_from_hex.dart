import 'package:material_ui/material_ui.dart';

/// Returns the colour written as `#RRGGBB` in [hex], fully opaque, or null
/// when [hex] is null or not in that form.
Color? colorFromHex(String? hex) {
  if (hex == null || !RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(hex)) {
    return null;
  }
  return Color(0xFF000000 | int.parse(hex.substring(1), radix: 16));
}
