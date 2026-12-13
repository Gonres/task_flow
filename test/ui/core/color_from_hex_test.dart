import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:task_flow/ui/core/theme/color_from_hex.dart';

void main() {
  test('reads #RRGGBB as an opaque colour', () {
    expect(colorFromHex('#2B4BEE'), const Color(0xFF2B4BEE));
    expect(colorFromHex('#c9353a'), const Color(0xFFC9353A));
  });

  test('returns null for anything else', () {
    expect(colorFromHex(null), isNull);
    expect(colorFromHex('2B4BEE'), isNull);
    expect(colorFromHex('#2B4'), isNull);
  });
}
