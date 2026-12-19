import 'dart:async';
import 'dart:io';

import 'package:dealker_app/features/sell_phone/data/sell_repository.dart';
import 'package:dealker_app/core/media/video_upload.dart';
import 'package:dealker_app/core/media/video_upload_card.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

class _Repo implements SellRepository {
  final List<Completer<String>> uploads = <Completer<String>>[];
  final List<String> discarded = <String>[];
  void Function(int, int)? progress;
  CancelToken? token;

  @override
  Future<String> uploadVideo(XFile file,
      {void Function(int, int)? onProgress, CancelToken? cancelToken}) {
    progress = onProgress;
    token = cancelToken;
    final Completer<String> c = Completer<String>();
    cancelToken?.whenCancel.then((e) {
      if (!c.isCompleted) c.completeError(e);
    });
    uploads.add(c);
    return c.future;
  }

  @override
  Future<void> discardMedia(String id) async => discarded.add(id);

  @override
  dynamic noSuchMethod(Invocation i) => throw StateError('unused');
}

class _Compressor extends VideoCompressor {
  int calls = 0;

  @override
  Future<XFile> compress(XFile source,
      {required void Function(double) onProgress,
      required bool Function() cancelled}) async {
    calls++;
    onProgress(0.5);
    return XFile('small.mp4');
  }

  @override
  Future<void> cancel() async {}

  @override
  Future<String?> thumbnail(XFile video) async => null;
}

class _Unchanged extends _Compressor {
  @override
  Future<XFile> compress(XFile source,
          {required void Function(double) onProgress,
          required bool Function() cancelled}) async =>
      source;
}

Future<void> _tick() => Future<void>.delayed(Duration.zero);

void main() {
  late _Repo repo;
  late _Compressor compressor;
  late VideoUploadTask upload;

  setUp(() {
    repo = _Repo();
    compressor = _Compressor();
    upload = VideoUploadTask(
        send: repo.uploadVideo,
        discard: repo.discardMedia,
        compressor: compressor);
  });

  test('uploads as soon as it is chosen; ready only when the server has it',
      () async {
    final List<int> seen = <int>[];
    upload.addListener(() => seen.add(upload.percent));
    unawaited(upload.select(XFile('a.mp4')));
    await _tick();
    expect(repo.uploads, hasLength(1));
    repo.progress!(50, 100);
    expect(upload.percent, 74);
    expect(upload.waitingReason, contains('Uploading'));
    repo.progress!(100, 100);
    expect(upload.percent, 99);
    expect(upload.result, isNull);
    repo.uploads.single.complete('m1');
    await _tick();
    expect(upload.percent, 100);
    expect(upload.result, 'm1');
    expect(upload.waitingReason, isNull);
    expect(seen, orderedEquals(<int>[...seen]..sort()));
  });

  test('retry does not compress again', () async {
    unawaited(upload.select(XFile('a.mp4')));
    await _tick();
    repo.uploads.single.completeError(StateError('boom'));
    await _tick();
    expect(upload.phase, VideoPhase.failed);
    expect(upload.error, 'boom');
    unawaited(upload.retry());
    await _tick();
    repo.uploads.last.complete('m2');
    await _tick();
    expect(upload.result, 'm2');
    expect(compressor.calls, 1);
  });

  test('remove cancels the upload, or deletes a finished one', () async {
    unawaited(upload.select(XFile('a.mp4')));
    await _tick();
    final CancelToken first = repo.token!;
    upload.remove();
    await _tick();
    expect(first.isCancelled, isTrue);
    expect(upload.phase, VideoPhase.empty);
    unawaited(upload.select(XFile('b.mp4')));
    await _tick();
    repo.uploads.last.complete('m3');
    await _tick();
    upload.remove();
    expect(repo.discarded, <String>['m3']);
  });

  test('a listed video is not deleted when the screen closes', () async {
    unawaited(upload.select(XFile('a.mp4')));
    await _tick();
    repo.uploads.single.complete('m4');
    await _tick();
    upload.keepUpload();
    upload.dispose();
    expect(repo.discarded, isEmpty);
  });

  testWidgets('a stalled upload fails with a retry button', (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: VideoProgressCard(task: upload))));
    unawaited(upload.select(XFile('a.mp4')));
    await tester.pump();
    expect(find.text('Uploading video'), findsOneWidget);
    await tester.pump(const Duration(seconds: 61));
    await tester.pump();
    expect(find.text('Upload failed'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(find.textContaining('a.mp4'), findsNothing);
  });

  test('2:00 is allowed, 2:01 is refused with the limit in the message', () {
    expect(videoTooLong(const Duration(seconds: 120, milliseconds: 600)), isFalse);
    expect(videoTooLong(const Duration(seconds: 121)), isTrue);
    expect(videoTooLongMessage(const Duration(seconds: 121)),
        'Videos can be at most 2 minutes. This one is 2:01.');
  });

  test('a file that could not be shrunk enough is not uploaded', () async {
    final Directory dir = Directory.systemTemp.createTempSync('video');
    addTearDown(() => dir.deleteSync(recursive: true));
    File('${dir.path}/big.mp4').writeAsBytesSync(List<int>.filled(20, 0));
    final VideoUploadTask small = VideoUploadTask(
        send: repo.uploadVideo,
        compressor: _Unchanged(),
        maxBytes: 10);
    await small.select(XFile('${dir.path}/big.mp4'));
    expect(small.phase, VideoPhase.failed);
    expect(small.error, contains('Couldn’t shrink'));
    expect(repo.uploads, isEmpty);
  });
}
