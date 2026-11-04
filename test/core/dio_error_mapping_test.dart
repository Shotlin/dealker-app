import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dealker_app/core/errors/error_handler.dart';
import 'package:dealker_app/core/errors/failure.dart';

void main() {
  test('a transform timeout is reported as a network failure', () {
    final DioException error = DioException(
      requestOptions: RequestOptions(path: '/products'),
      type: DioExceptionType.transformTimeout,
    );

    final Failure failure = handleDioError(error);

    expect(failure, isA<NetworkFailure>());
    expect(failure.message, contains('internet connection'));
  });
}
