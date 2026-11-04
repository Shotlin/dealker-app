import 'package:cached_network_image/cached_network_image.dart';
import 'package:dealker_app/shared/widgets/app_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('uses the platform image provider while retaining the proxy',
      (WidgetTester tester) async {
    const url = 'https://res.cloudinary.com/demo/image/upload/brand.png';
    await tester.pumpWidget(
      const MaterialApp(
        home: AppImage(imageUrl: url, memCacheWidth: 400, memCacheHeight: 200),
      ),
    );

    final image = tester.widget<Image>(find.byType(Image));
    final provider = image.image as ScrollAwareImageProvider<Object>;
    if (kIsWeb) {
      expect(provider.imageProvider, isA<NetworkImage>());
      expect(
        (provider.imageProvider as NetworkImage).url,
        appImageSource(url, isWeb: true),
      );
    } else {
      final cached = provider.imageProvider as CachedNetworkImageProvider;
      expect(cached.url, url);
      expect(cached.maxWidth, 400);
      expect(cached.maxHeight, 200);
    }
  });
}
