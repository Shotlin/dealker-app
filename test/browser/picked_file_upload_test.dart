@TestOn('browser')
library;

import 'dart:typed_data';
import 'package:dealker_app/core/network/picked_file_upload.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

void main() {
  test('browser blob is uploaded with its original name, type, and bytes', () async {
    final file = XFile.fromData(Uint8List.fromList([1, 2, 3]), name: 'phone.png', mimeType: 'image/png');
    expect(file.path, startsWith('blob:'));
    final part = await pickedFileMultipart(file);
    expect(part.filename, 'phone.png');
    expect(part.contentType.toString(), 'image/png');
    expect(await part.finalize().expand((chunk) => chunk).toList(), [1, 2, 3]);
  });
}
