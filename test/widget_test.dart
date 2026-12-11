import 'package:flutter_test/flutter_test.dart';
import 'package:pizzeria_pos/core/utils/currency_utils.dart';

void main() {
  test('format currency FC', () {
    expect(CurrencyUtils.format(15000), contains('15'));
    expect(CurrencyUtils.format(15000), contains('FC'));
  });

  test('parse currency input', () {
    expect(CurrencyUtils.parse('12 000 FC'), 12000);
    expect(CurrencyUtils.parse('abc'), 0);
  });
}
