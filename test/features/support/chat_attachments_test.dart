import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dealker_app/features/refund_requests/data/return_chat_repository.dart';
import 'package:dealker_app/features/support/presentation/widgets/chat_attachments.dart';

class _Capture implements HttpClientAdapter {
  RequestOptions? last;
  @override
  Future<ResponseBody> fetch(
      RequestOptions o, Stream<List<int>>? s, Future<void>? c) async {
    last = o;
    return ResponseBody.fromString('{"success":true,"data":{"id":"1"}}', 200,
        headers: <String, List<String>>{
          Headers.contentTypeHeader: <String>['application/json']
        });
  }

  @override
  void close({bool force = false}) {}
}

Widget _host(Widget c) => ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (_, __) => MaterialApp(home: Scaffold(body: c)),
    );

void main() {
  test('send includes attachments only when present', () async {
    final _Capture a = _Capture();
    final Dio dio = Dio()..httpClientAdapter = a;
    final ReturnChatRepository repo = ReturnChatRepository(dio);
    await repo.send('t1', 'hi');
    expect((a.last!.data as Map).containsKey('attachments'), isFalse);
    await repo.send('t1', '', attachments: const <ChatAttachment>[
      ChatAttachment(
          url: 'https://x.test/a.png', name: 'a.png', isImage: true, size: 5),
    ]);
    final Map<dynamic, dynamic> sent = a.last!.data as Map;
    expect((sent['attachments'] as List).single, <String, dynamic>{
      'url': 'https://x.test/a.png',
      'name': 'a.png',
      'type': 'IMAGE',
      'size': 5,
    });
  });

  test('over-size file is rejected before upload', () async {
    final ReturnChatRepository repo =
        ReturnChatRepository(Dio()..httpClientAdapter = _Capture());
    expect(
      repo.uploadAttachment(
          name: 'big.pdf', isImage: false, path: '/x', size: 11 * 1024 * 1024),
      throwsA(isA<FormatException>()),
    );
  });

  test('ChatAttachment.fromJson ignores junk', () {
    expect(ChatAttachment.fromJson(null), isNull);
    expect(ChatAttachment.fromJson(<String, dynamic>{'name': 'x'}), isNull);
    expect(
        ChatAttachment.fromJson(<String, dynamic>{'url': 'u', 'type': 'FILE'})!
            .isImage,
        isFalse);
  });

  testWidgets('attach buttons fire; drafts can be removed',
      (WidgetTester t) async {
    int photo = 0, file = 0;
    final List<ChatAttachment> drafts = <ChatAttachment>[
      const ChatAttachment(url: 'u1', name: 'bill.pdf', isImage: false),
    ];
    int? removed;
    await t.pumpWidget(_host(Column(children: <Widget>[
      AttachButtons(onPhoto: () => photo++, onFile: () => file++),
      DraftChips(
          drafts: drafts, uploading: false, onRemove: (int i) => removed = i),
    ])));
    await t.tap(find.byTooltip('Attach photo'));
    await t.tap(find.byTooltip('Attach file'));
    expect((photo, file), (1, 1));
    expect(find.text('bill.pdf'), findsOneWidget);
    t.widget<InputChip>(find.byType(InputChip)).onDeleted!();
    expect(removed, 0);
  });

  testWidgets('disabled attach buttons do not fire', (WidgetTester t) async {
    int n = 0;
    await t.pumpWidget(_host(
        AttachButtons(onPhoto: () => n++, onFile: () => n++, enabled: false)));
    await t.tap(find.byTooltip('Attach file'), warnIfMissed: false);
    expect(n, 0);
  });
}
