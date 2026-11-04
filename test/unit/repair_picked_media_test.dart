import 'dart:typed_data';
import 'package:dealker_app/features/repair/repair_providers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

void main() {
  test('repair video is recognized from picked MIME even without a file extension', () {
    final file = XFile.fromData(Uint8List.fromList([1]), path: 'blob:abc', mimeType: 'video/webm');
    final photo = RepairPhoto(file: file);
    expect(photo.path, 'blob:abc');
    expect(photo.isVideo, isTrue);
    expect(photo.copyWith(uploading: true).file, same(file));
  });
}
