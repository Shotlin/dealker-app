import 'package:dealker_app/core/media/video_upload.dart';
import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import 'package:dealker_app/core/network/picked_file_upload.dart';

/// Uploads the proof files for a return. Images go to `/uploads/local`, the video to `/uploads/local/video`;
/// both answer with the stored file's public URL, which the refund request then references.
class ReturnMediaRepository {
  const ReturnMediaRepository(this._dio);

  final Dio _dio;

  Future<String> uploadImage(XFile file) => _upload('/uploads/local', file);

  Future<String> uploadVideo(
    XFile file, {
    void Function(int sent, int total)? onProgress,
    CancelToken? cancelToken,
  }) =>
      _upload(
        '/uploads/local/video',
        file,
        options: videoUploadOptions(),
        onProgress: onProgress,
        cancelToken: cancelToken,
      );

  Future<String> _upload(
    String endpoint,
    XFile file, {
    Options? options,
    void Function(int sent, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    final Response<dynamic> r = await _dio.post<dynamic>(
      endpoint,
      data: FormData.fromMap(<String, dynamic>{
        'file': await pickedFileMultipart(file),
      }),
      onSendProgress: onProgress,
      cancelToken: cancelToken,
      options: options ??
          Options(
            sendTimeout: const Duration(seconds: 60),
            receiveTimeout: const Duration(seconds: 60),
          ),
    );
    final Object? data = (r.data as Map)['data'];
    if (data is Map) {
      final Object? urls = data['urls'];
      if (urls is List && urls.isNotEmpty) return urls.first.toString();
      final Object? url = data['url'];
      if (url != null) return url.toString();
    }
    throw StateError('Upload failed');
  }
}
