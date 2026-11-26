import 'package:flutter_test/flutter_test.dart';
import 'package:trajectory/core/utils/number_format.dart';

void main() {
  group('formatQuantity', () {
    test('renders whole values as-is', () {
      expect(formatQuantity(10), '10');
      expect(formatQuantity(0), '0');
      expect(formatQuantity(100), '100');
    });

    test('rounds fractional values to the nearest whole number', () {
      // Product decision: the UI never shows decimals. The planner keeps
      // two-decimal precision internally; only the display rounds.
      expect(formatQuantity(3.33), '3');
      expect(formatQuantity(10.5), '11');
      expect(formatQuantity(0.25), '0');
      expect(formatQuantity(2.5), '3');
    });

    test('a fractional daily plan still displays as a whole number', () {
      // 100 pages over 30 days plans 3.33 pages per day; it shows as "3"
      // while the stored plan keeps the exact fraction.
      expect(formatQuantity(100 / 30), '3');
    });
  });
}
