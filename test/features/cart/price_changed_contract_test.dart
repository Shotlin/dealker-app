import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dealker_app/core/errors/error_handler.dart';
import 'package:dealker_app/core/errors/failure.dart';
import 'package:dealker_app/features/checkout/domain/repositories/checkout_repository.dart';

void main() {
  test('POST /orders body carries the confirmed total + cart version (to the paisa)', () {
    const params = PlaceOrderParams(
      addressId: 'a1',
      paymentMethod: 'COD',
      expectedTotal: 26008.005,
      cartVersion: 7,
    );
    final json = params.toJson();
    expect(json['expectedTotal'], 26008.01);
    expect(json['cartVersion'], 7);
  });

  test('older server (no version): nothing extra is sent', () {
    final json =
        const PlaceOrderParams(addressId: 'a1', paymentMethod: 'COD').toJson();
    expect(json.containsKey('expectedTotal'), isFalse);
    expect(json.containsKey('cartVersion'), isFalse);
  });

  test('409 PRICE_CHANGED becomes a PriceChangedFailure with the fresh total', () {
    final req = RequestOptions(path: '/orders');
    final failure = handleDioError(
      DioException.badResponse(
        statusCode: 409,
        requestOptions: req,
        response: Response<dynamic>(
          requestOptions: req,
          statusCode: 409,
          data: <String, dynamic>{
            'success': false,
            'code': 'PRICE_CHANGED',
            'message': 'The price changed',
            'data': <String, dynamic>{'newTotal': 26008, 'cartVersion': 9},
          },
        ),
      ),
    );
    expect(failure, isA<PriceChangedFailure>());
    expect((failure as PriceChangedFailure).newTotal, 26008);
    expect(failure.cartVersion, 9);
  });

  test('other 409s stay plain server failures', () {
    final req = RequestOptions(path: '/orders');
    final failure = handleDioError(
      DioException.badResponse(
        statusCode: 409,
        requestOptions: req,
        response: Response<dynamic>(
          requestOptions: req,
          statusCode: 409,
          data: <String, dynamic>{'code': 'OUT_OF_STOCK', 'message': 'gone'},
        ),
      ),
    );
    expect(failure, isNot(isA<PriceChangedFailure>()));
    expect(failure, isA<ServerFailure>());
  });
}
