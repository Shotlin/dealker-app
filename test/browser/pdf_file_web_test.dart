@TestOn('browser')
library;

import 'dart:html' as html;
import 'dart:typed_data';

import 'package:dealker_app/core/files/pdf_file.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('invoice download uses the requested name and PDF bytes', () async {
    String? url;
    String? name;
    final subscription = html.document.onClick.listen((event) {
      final target = event.target;
      if (target is html.AnchorElement &&
          target.download == 'invoice-123.pdf') {
        event.preventDefault();
        url = target.href;
        name = target.download;
      }
    });
    addTearDown(subscription.cancel);
    final result = await savePdf([37, 80, 68, 70], 'invoice-123.pdf');
    expect(result, isEmpty);
    expect(name, 'invoice-123.pdf');
    expect(url, startsWith('blob:'));
    final response =
        await html.HttpRequest.request(url!, responseType: 'arraybuffer');
    expect((response.response as ByteBuffer).asUint8List(), [37, 80, 68, 70]);
    expect(await openSavedPdf(result), isTrue);
  });
}
