import 'dart:io';

import 'package:dealker_app/features/sell_phone/data/sell_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

/// User rule 2026-11-30: the seller's price is saved exactly. No range, no "Dealkr suggests", no warning.
void main() {
  test('the sell flow never shows a suggested range or an above/below warning', () {
    final Directory dir = Directory('lib/features/sell_phone');
    final RegExp banned = RegExp(
      r'Dealkr suggests|suggested range|Above the suggested|Below the suggested|worth about|What affects the price',
    );
    for (final FileSystemEntity f in dir.listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      expect(banned.hasMatch(f.readAsStringSync()), isFalse, reason: f.path);
    }
  });

  test('an oversized upload (HTML 413 from the proxy) gets a readable message', () {
    final RequestOptions o = RequestOptions(path: '/sell-requests/media');
    final DioException e = DioException(
      requestOptions: o,
      response: Response<dynamic>(
        requestOptions: o,
        statusCode: 413,
        data: '<html><h1>413 Request Entity Too Large</h1></html>',
      ),
      type: DioExceptionType.badResponse,
    );
    expect(sellErrorMessage(e), contains('too large'));
  });

  test('a server message still wins', () {
    final RequestOptions o = RequestOptions(path: '/sell-requests');
    final DioException e = DioException(
      requestOptions: o,
      response: Response<dynamic>(
        requestOptions: o,
        statusCode: 422,
        data: <String, dynamic>{'message': 'IMEI is blocked'},
      ),
      type: DioExceptionType.badResponse,
    );
    expect(sellErrorMessage(e), 'IMEI is blocked');
  });
}
