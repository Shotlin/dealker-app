import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dealker_app/core/utils/extensions/double_extensions.dart';
import 'package:dealker_app/core/utils/server_error.dart';

DioException _err(Object? data) => DioException(
      requestOptions: RequestOptions(path: '/x'),
      response: Response<dynamic>(
          requestOptions: RequestOptions(path: '/x'), statusCode: 402, data: data),
    );

void main() {
  test('Indian grouping for rupee amounts', () {
    expect(127900.toInrCurrency, '₹1,27,900');
    expect(1299.toInrCurrency, '₹1,299');
    expect(62999.toInrCurrency, '₹62,999');
    expect(500.toInrCurrency, '₹500');
  });

  test('ServerError reads message, code and shortfall from the API body', () {
    final ServerError e = ServerError.from(_err(<String, dynamic>{
      'success': false,
      'code': 'INSUFFICIENT_WALLET',
      'message': 'Add money to your wallet to join this auction',
      'shortfall': 500,
    }));
    expect(e.code, 'INSUFFICIENT_WALLET');
    expect(e.shortfall, 500);
    expect(e.message, contains('Add money'));
  });

  test('ServerError falls back to a friendly message without a body', () {
    expect(ServerError.from(_err('oops')).message, contains('Network problem'));
    expect(ServerError.from(StateError('x')).message, contains('Something went wrong'));
  });
}
