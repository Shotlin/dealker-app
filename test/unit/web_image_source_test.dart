import 'package:dealker_app/shared/widgets/app_image.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('web sends Cloudinary images through the API proxy', () {
    const source =
        'https://res.cloudinary.com/example/image/upload/product.jpg';
    final uri = Uri.parse(appImageSource(source, isWeb: true));
    expect(uri.path, endsWith('/uploads/proxy'));
    expect(uri.queryParameters['url'], source);
    expect(appImageSource(source, isWeb: false), source);
  });

  test('web leaves other image origins unchanged', () {
    const source = 'https://example.org/photo.jpg';
    expect(appImageSource(source, isWeb: true), source);
  });
  test('lookalike and insecure hosts are not sent to the proxy', () {
    for (final source in [
      'https://evilcloudinary.com/image.jpg',
      'https://cloudinary.com.evil.example/image.jpg',
      'http://res.cloudinary.com/image.jpg',
      'https://user:pass@res.cloudinary.com/image.jpg',
      'https://res.cloudinary.com:8443/image.jpg',
    ]) {
      expect(appImageSource(source, isWeb: true), source);
    }
  });
}
