// Shared compress-then-upload logic for every video in the app.
// The same file lives in the customer and vendor apps; change both together.
import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_compressor_plus/video_compressor_plus.dart';
import 'package:video_player/video_player.dart';

const Duration kMaxVideoLength = Duration(minutes: 2);

/// Largest file sent to the private evidence store (sell / exchange / repair).
const int kMaxEvidenceVideoBytes = 200 * 1024 * 1024;

/// Largest file sent to the public video endpoint (server MAX_VIDEO_FILE_SIZE).
const int kMaxPublicVideoBytes = 100 * 1024 * 1024;

/// 2:00 is allowed (cameras overshoot by a few frames), 2:01 is not.
bool videoTooLong(Duration d) => d.inSeconds > kMaxVideoLength.inSeconds;

String videoTooLongMessage(Duration d) =>
    'Videos can be at most 2 minutes. This one is '
    '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}.';

/// Sends one video and returns what the server calls it (a media id or a URL).
typedef VideoSender = Future<String> Function(
  XFile file, {
  void Function(int sent, int total)? onProgress,
  CancelToken? cancelToken,
});

/// Options for a video upload: no total send limit (the task watches for stalls
/// instead) and time for the server to check and store the file.
Options videoUploadOptions() => Options(
      sendTimeout: Duration.zero,
      receiveTimeout: const Duration(minutes: 5),
    );

/// Shrinks videos on the phone before they are uploaded.
class VideoCompressor {
  // The native compressor runs one job at a time.
  Future<void> _queue = Future<void>.value();
  bool Function()? _running;

  /// The smaller file, or [source] itself when compression is not possible.
  Future<XFile> compress(
    XFile source, {
    required void Function(double fraction) onProgress,
    required bool Function() cancelled,
  }) {
    final Future<XFile> job = _queue.then((_) async {
      if (kIsWeb || cancelled()) return source;
      _running = cancelled;
      Timer? stall;
      void watch() {
        stall?.cancel();
        stall = Timer(const Duration(seconds: 90), _stop);
      }

      final Subscription sub =
          VideoCompress.compressProgress$.subscribe((double p) {
        watch();
        onProgress((p / 100).clamp(0, 1));
      });
      try {
        watch();
        final MediaInfo? out = await VideoCompress.compressVideo(
          source.path,
          quality: VideoQuality.Res960x540Quality,
          includeAudio: true,
        );
        final File? file = out?.file;
        if (file == null || !file.existsSync()) return source;
        final int size = file.lengthSync();
        if (size == 0 || size >= await source.length()) return source;
        return XFile(file.path, mimeType: 'video/mp4');
      } catch (_) {
        return source;
      } finally {
        stall?.cancel();
        sub.unsubscribe();
        _running = null;
      }
    });
    _queue = job.then((_) {}, onError: (_) {});
    return job;
  }

  /// Stops the running job, but only if it is the one that was given up on:
  /// removing a queued video must not kill another video's compression.
  Future<void> cancel() async {
    if (_running?.call() ?? false) await _stop();
  }

  Future<void> _stop() async {
    if (kIsWeb) return;
    try {
      await VideoCompress.cancelCompression();
    } catch (_) {}
  }

  /// Null when the length cannot be read (the server checks it again).
  Future<Duration?> duration(XFile video) async {
    if (!kIsWeb) {
      try {
        final double? ms =
            (await VideoCompress.getMediaInfo(video.path)).duration;
        if (ms != null && ms > 0) return Duration(milliseconds: ms.round());
      } catch (_) {}
    }
    final VideoPlayerController probe = kIsWeb
        ? VideoPlayerController.networkUrl(Uri.parse(video.path))
        : VideoPlayerController.file(File(video.path));
    try {
      await probe.initialize();
      final Duration d = probe.value.duration;
      return d > Duration.zero ? d : null;
    } catch (_) {
      return null;
    } finally {
      await probe.dispose();
    }
  }

  Future<String?> thumbnail(XFile video) async {
    if (kIsWeb) return null;
    try {
      return (await VideoCompress.getFileThumbnail(video.path, quality: 70))
          .path;
    } catch (_) {
      return null;
    }
  }
}

final videoCompressorProvider =
    Provider<VideoCompressor>((Ref ref) => VideoCompressor());

enum VideoPhase { empty, compressing, uploading, uploaded, failed }

String videoErrorMessage(Object error) {
  if (error is DioException) {
    if (error.response?.statusCode == 413) {
      return 'The server refused this video as too large.';
    }
    final Object? body = error.response?.data;
    if (body is Map && body['message'] is String) {
      return body['message'] as String;
    }
    return 'The upload failed. Check your connection and retry.';
  }
  if (error is StateError) return error.message;
  return 'The video could not be uploaded.';
}

/// One video: compress, then upload, starting the moment it is chosen.
class VideoUploadTask extends ChangeNotifier {
  VideoUploadTask({
    required this.send,
    required this.compressor,
    this.discard,
    this.onUploaded,
    this.maxBytes = kMaxEvidenceVideoBytes,
    this.stallAfter = const Duration(seconds: 60),
  });

  final VideoSender send;
  final VideoCompressor compressor;

  /// Deletes an upload that ended up unused.
  final Future<void> Function(String result)? discard;
  void Function(String result)? onUploaded;

  /// Told when work starts and stops, so a form can hold its submit button.
  void Function(bool busy)? onBusy;
  bool _wasBusy = false;
  final int maxBytes;
  final Duration stallAfter;

  VideoPhase phase = VideoPhase.empty;
  XFile? file;
  String? thumbnailPath;
  String? result;
  String? error;
  double _fraction = 0;

  XFile? _ready; // compressed file, kept so a retry does not compress again
  CancelToken? _token;
  int _run = 0; // bumps on every new/removed video; stale runs stop here
  bool _disposed = false;
  bool _keep = false;

  bool get busy =>
      phase == VideoPhase.compressing || phase == VideoPhase.uploading;

  /// One 0–100 figure across both stages. 100 only once the server has it.
  int get percent => switch (phase) {
        VideoPhase.compressing => (_fraction * 50).floor(),
        VideoPhase.uploading => 50 + (_fraction * 49).floor(),
        VideoPhase.uploaded => 100,
        _ => 0,
      };

  /// Why a form that needs this video is still waiting; null once uploaded.
  String? get waitingReason => switch (phase) {
        VideoPhase.empty => 'Add a video to continue',
        VideoPhase.compressing => 'Preparing your video… $percent%',
        VideoPhase.uploading => 'Uploading your video… $percent%',
        VideoPhase.failed => 'Video not uploaded. Tap Retry.',
        VideoPhase.uploaded => null,
      };

  Future<void> select(XFile video) {
    _drop();
    file = video;
    return _start();
  }

  Future<void> retry() async {
    if (phase == VideoPhase.failed && file != null) await _start();
  }

  void remove() {
    _drop();
    phase = VideoPhase.empty;
    _notify();
  }

  /// Something now owns the upload, so disposing must not delete it.
  void keepUpload() => _keep = true;

  void _drop() {
    _run++;
    _token?.cancel();
    if (phase == VideoPhase.compressing) unawaited(compressor.cancel());
    final String? old = result;
    if (old != null && !_keep) _discard(old);
    _deleteTemp();
    _keep = false;
    file = null;
    result = null;
    thumbnailPath = null;
    error = null;
    _fraction = 0;
  }

  void _discard(String id) {
    final Future<void> Function(String)? d = discard;
    if (d == null) return;
    unawaited(Future<void>.sync(() => d(id)).catchError((Object _) {}));
  }

  void _deleteTemp() {
    final XFile? temp = _ready;
    _ready = null;
    if (kIsWeb || temp == null || temp.path == file?.path) return;
    unawaited(File(temp.path)
        .delete()
        .then<void>((_) {}, onError: (Object _) {}));
  }

  void _set(VideoPhase next, [double fraction = 0]) {
    phase = next;
    _fraction = fraction;
    _notify();
  }

  void _notify() {
    if (_disposed) return;
    if (busy != _wasBusy) {
      _wasBusy = busy;
      onBusy?.call(busy);
    }
    notifyListeners();
  }

  void _fail(String message) {
    error = message;
    _set(VideoPhase.failed);
  }

  Future<void> _start() async {
    final int run = ++_run;
    bool stale() => run != _run || _disposed;
    final XFile source = file!;
    error = null;

    XFile? ready = _ready;
    if (ready == null) {
      _set(VideoPhase.compressing);
      ready = await compressor.compress(
        source,
        cancelled: stale,
        onProgress: (double f) {
          if (!stale() && f > _fraction) _set(VideoPhase.compressing, f);
        },
      );
      if (stale()) return;
      // An unchanged file is not cached, so Retry gets another try at shrinking.
      if (ready.path != source.path) _ready = ready;
      unawaited(compressor.thumbnail(ready).then((String? path) {
        if (stale() || path == null) return;
        thumbnailPath = path;
        _notify();
      }));
    }

    _set(VideoPhase.uploading);
    final int? size = _length(ready);
    if (size != null && size > maxBytes) {
      _deleteTemp();
      _fail('Couldn’t shrink this video enough '
          '(${(size / 1048576).ceil()} MB, limit ${maxBytes ~/ 1048576} MB). '
          'Retry, or record a shorter or lower-quality clip.');
      return;
    }

    final CancelToken token = CancelToken();
    _token = token;
    bool stalled = false;
    Timer? watchdog;
    void watch() {
      watchdog?.cancel();
      watchdog = Timer(stallAfter, () {
        stalled = true;
        token.cancel();
      });
    }

    try {
      watch();
      final String uploaded = await send(
        ready,
        cancelToken: token,
        onProgress: (int sent, int total) {
          if (stale() || total <= 0) return;
          // All bytes sent: the server is now saving; receiveTimeout covers that.
          sent >= total ? watchdog?.cancel() : watch();
          _set(VideoPhase.uploading, sent / total);
        },
      );
      if (stale()) {
        _discard(uploaded);
        return;
      }
      result = uploaded;
      _deleteTemp();
      _set(VideoPhase.uploaded, 1);
      onUploaded?.call(uploaded);
    } catch (e) {
      if (stale()) return;
      _fail(stalled
          ? 'The upload stopped moving. Check your connection and retry.'
          : videoErrorMessage(e));
    } finally {
      watchdog?.cancel();
    }
  }

  /// Null when the size cannot be read; the server still enforces its limit.
  int? _length(XFile video) {
    if (kIsWeb) return null;
    try {
      return File(video.path).lengthSync();
    } catch (_) {
      return null;
    }
  }

  @override
  void dispose() {
    _drop();
    _disposed = true;
    super.dispose();
  }
}
