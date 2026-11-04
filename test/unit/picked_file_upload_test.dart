import 'dart:typed_data';
import 'package:dealker_app/core/network/picked_file_upload.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

void main() {
  test('browser upload sends picked file bytes and filename', () async {
    final file = XFile.fromData(Uint8List.fromList([1, 2, 3, 4]), path: 'device.jpg', name: 'device.jpg', mimeType: 'image/jpeg');
    final part = await pickedFileMultipart(file, isWeb: true);
    expect(part.filename, 'device.jpg');
    expect(part.contentType.toString(), 'image/jpeg');
    expect(await part.finalize().expand((chunk) => chunk).toList(), [1, 2, 3, 4]);
  });
}
