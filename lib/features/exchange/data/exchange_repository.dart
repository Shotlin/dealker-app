import 'package:dealker_app/core/media/video_upload.dart';
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';

import 'package:dealker_app/core/network/picked_file_upload.dart';
import 'package:dealker_app/core/utils/last_coords.dart';

import 'package:dealker_app/features/exchange/data/exchange_models.dart';

/// `/exchange-requests` (customer API). Price math is the server's; the app only sends answers.
class ExchangeRepository {
  const ExchangeRepository(this._dio);
  final Dio _dio;

  Future<ExchangeSummary> summary() async {
    final Response<dynamic> r =
        await _dio.get<dynamic>('/exchange-requests/summary');
    final Map<String, dynamic> d = _data(r);
    return ExchangeSummary(
      enabled: d['enabled'] == true,
      maxValue: (d['maxValue'] as num?)?.toDouble() ?? 0,
    );
  }

  /// Is a vendor exchange offer live within the radius (5 km) of this customer? Fails closed (false).
  Future<bool> nearby() async {
    try {
      final Response<dynamic> r = await _dio.get<dynamic>(
        '/exchange-requests/nearby',
        queryParameters: await currentCoords(),
      );
      return _data(r)['available'] == true;
    } catch (_) {
      return false;
    }
  }

  Future<List<ExchangeModel>> catalog() async {
    final Response<dynamic> r = await _dio
        .get<dynamic>('/exchange-requests/catalog')
        .timeout(const Duration(seconds: 25));
    final Object? d = (r.data as Map)['data'];
    return (d as List? ?? <Object?>[])
        .whereType<Map>()
        .map((Map e) => ExchangeModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  /// Guest-safe: is exchange offered on this product, which old devices count and what they fetch.
  Future<ExchangeOffer> forProduct(String productId) async {
    final Response<dynamic> r = await _dio.get<dynamic>(
      '/exchange-requests/for-product/$productId',
      queryParameters: await currentCoords(),
    );
    return ExchangeOffer.fromJson(_data(r));
  }

  /// The exchange flow's data for one product: accepted types (with their questions) and models.
  Future<ExchangeOptions> options(String productId) async {
    final Response<dynamic> r = await _dio
        .get<dynamic>('/exchange-requests/options/$productId',
            queryParameters: await currentCoords())
        .timeout(const Duration(seconds: 25));
    final Map<String, dynamic> d = _data(r);
    return ExchangeOptions(
      maxValue: (d['maxValue'] as num?)?.toDouble() ?? 0,
      types: (d['types'] as List? ?? <Object?>[])
          .whereType<Map>()
          .map((Map e) => ExchangeType.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      models: (d['models'] as List? ?? <Object?>[])
          .whereType<Map>()
          .map((Map e) => ExchangeModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }

  Future<ExchangeQuote> quote({
    required String productId,
    required ExchangeModel model,
    required String variant,
    required String color,
    required ExchangeQa qa,
  }) async {
    final Response<dynamic> r = await _dio.post<dynamic>(
      '/exchange-requests/quote',
      data: <String, dynamic>{
        'productId': productId,
        'modelId': model.id,
        'variant': variant,
        'color': color,
        'qa': qa.toJson(),
        ...await currentCoords(),
      },
    );
    return ExchangeQuote.fromJson(_data(r));
  }

  /// Upload a photo or video of the old device to private evidence storage; returns the media id.
  Future<String> uploadMedia(XFile file) async {
    final Response<dynamic> r = await _dio.post<dynamic>(
      '/exchange-requests/media',
      data: FormData.fromMap(
        <String, dynamic>{'files': await pickedFileMultipart(file)},
      ),
      options: Options(
        sendTimeout: const Duration(seconds: 90),
        receiveTimeout: const Duration(seconds: 90),
      ),
    );
    final Object? files = _data(r)['files'];
    final Map<String, dynamic> first =
        Map<String, dynamic>.from((files as List).first as Map);
    if (first['ok'] != true) {
      throw StateError('${first['message'] ?? 'Upload failed'}');
    }
    return '${(first['media'] as Map)['id']}';
  }

  /// [uploadMedia] for a video: reports progress and can be cancelled.
  Future<String> uploadVideo(
    XFile file, {
    void Function(int sent, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    final Response<dynamic> r = await _dio.post<dynamic>(
      '/exchange-requests/media',
      data: FormData.fromMap(
        <String, dynamic>{'files': await pickedFileMultipart(file)},
      ),
      onSendProgress: onProgress,
      cancelToken: cancelToken,
      options: videoUploadOptions(),
    );
    final Object? files = _data(r)['files'];
    final Map<String, dynamic> first =
        Map<String, dynamic>.from((files as List).first as Map);
    if (first['ok'] != true) {
      throw StateError('${first['message'] ?? 'Upload failed'}');
    }
    return '${(first['media'] as Map)['id']}';
  }

  Future<void> discardMedia(String id) async {
    await _dio.delete<dynamic>('/exchange-requests/media/$id');
  }

  /// Saves the exchange. Returns its id and code (e.g. EXCH-200001).
  Future<({String id, String code})> submit({
    required ExchangeModel model,
    required String variant,
    required String color,
    required String? imei,
    required ExchangeQa qa,
    required ExchangeTarget target,
    List<String> mediaIds = const <String>[],
  }) async {
    final Response<dynamic> r = await _dio.post<dynamic>(
      '/exchange-requests',
      data: <String, dynamic>{
        'type': 'EXCHANGE',
        ...await currentCoords(),
        'modelId': model.id,
        'variant': variant,
        'color': color,
        if (imei != null && imei.isNotEmpty) 'imei': imei,
        'qa': qa.toJson(),
        if (mediaIds.isNotEmpty) 'mediaIds': mediaIds,
        'exchange': <String, dynamic>{
          'newProduct': target.name,
          'newProductPrice': target.price,
          'productId': target.productId,
        },
      },
    );
    final Map<String, dynamic> d = _data(r);
    return (id: '${d['id']}', code: '${d['code'] ?? ''}');
  }

  /// Puts the saved exchange on this product: the cart, checkout and order all deduct it.
  Future<List<AppliedExchange>> apply({
    required String productId,
    required String requestId,
  }) async {
    final Response<dynamic> r = await _dio.post<dynamic>(
      '/cart/exchange',
      data: <String, dynamic>{
        'productId': productId,
        'requestId': requestId,
        // Only used by the server for a customer who has no saved address yet.
        ...await currentCoords(),
      },
    );
    return _applied(r);
  }

  Future<List<AppliedExchange>> applied({String? productId}) async {
    final Response<dynamic> r = await _dio.get<dynamic>(
      '/cart/exchange',
      queryParameters: <String, dynamic>{
        if (productId != null) 'productId': productId,
        ...await currentCoords(),
      },
    );
    return _applied(r);
  }

  Future<List<AppliedExchange>> remove(String productId) async {
    final Response<dynamic> r = await _dio.delete<dynamic>('/cart/exchange/$productId');
    return _applied(r);
  }

  List<AppliedExchange> _applied(Response<dynamic> r) =>
      (_data(r)['items'] as List? ?? <Object?>[])
          .whereType<Map>()
          .map((Map e) => AppliedExchange.fromJson(Map<String, dynamic>.from(e)))
          .toList();

  Map<String, dynamic> _data(Response<dynamic> r) =>
      Map<String, dynamic>.from((r.data as Map)['data'] as Map);

  /// The server's own message for a failed call (e.g. "IMEI must be 15 digits…").
  static String errorMessage(Object e) {
    if (e is DioException) {
      final Object? d = e.response?.data;
      if (d is Map && d['message'] is String) return d['message'] as String;
    }
    if (e is TimeoutException)
      return 'The server is taking too long. Please try again.';
    return 'Something went wrong. Please try again.';
  }
}
