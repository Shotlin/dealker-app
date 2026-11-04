import 'package:dealker_app/shared/widgets/dealker_product_grid.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('wide web grids show more products without shrinking phone cards', () {
    expect(productGridColumns(360, isWeb: true), 2);
    expect(productGridColumns(800, isWeb: true), 3);
    expect(productGridColumns(1200, isWeb: true), 5);
    expect(productGridColumns(1200, isWeb: false), 2);
  });
}
