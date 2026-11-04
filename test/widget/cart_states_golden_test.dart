import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dealker_app/features/cart/domain/entities/cart_item_entity.dart';
import 'package:dealker_app/features/cart/presentation/widgets/cart_bar_and_states.dart';
import 'package:dealker_app/features/cart/presentation/widgets/cart_item_tile.dart';
import 'package:dealker_app/features/cart/presentation/widgets/cart_sections.dart';

/// Renders the cart's problem states to PNGs (for eyeballing against the design) when CART_SHOTS=<dir> is set.
Future<void> _fonts() async {
  Future<void> load(String family, List<String> files) async {
    final FontLoader l = FontLoader(family);
    for (final String f in files) {
      l.addFont(rootBundle.load('assets/fonts/$f'));
    }
    await l.load();
  }

  await load('PlusJakartaSans', <String>['PlusJakartaSans-Regular.ttf', 'PlusJakartaSans-Medium.ttf', 'PlusJakartaSans-SemiBold.ttf', 'PlusJakartaSans-Bold.ttf', 'PlusJakartaSans-ExtraBold.ttf']);
  await load('DMSans', <String>['DMSans-Regular.ttf', 'DMSans-Medium.ttf', 'DMSans-SemiBold.ttf', 'DMSans-Bold.ttf']);
  final FontLoader material = FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await material.load();
  for (final String f in <String>['Phosphor', 'Phosphor-Fill', 'Phosphor-Bold']) {
    final String fam = f == 'Phosphor' ? 'PhosphorRegular' : (f == 'Phosphor-Fill' ? 'PhosphorFill' : 'PhosphorBold');
    final FontLoader l = FontLoader('packages/phosphoricons_flutter/$fam')..addFont(rootBundle.load('packages/phosphoricons_flutter/lib/fonts/$f.ttf'));
    await l.load();
  }
}

CartItemEntity _item({String name = 'Sony WH-1000XM5 Wireless Headphones', bool available = true}) => CartItemEntity(
      productId: 'p', name: name, price: 29990, salePrice: 24990, quantity: 1, total: 24990, stockQuantity: available ? 9 : 0, isAvailable: available, shopName: 'TechNest Retail');

void main() {
  final String? dir = Platform.environment['CART_SHOTS'];
  if (dir == null) return;
  final GlobalKey key = GlobalKey();
  Future<void> shot(WidgetTester t, String name, Widget child) async {
    t.view.devicePixelRatio = 2;
    t.view.physicalSize = const Size(390 * 2, 800 * 2);
    addTearDown(t.view.reset);
    await t.pumpWidget(ProviderScope(
      child: ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, __) => MaterialApp(debugShowCheckedModeBanner: false, home: RepaintBoundary(key: key, child: Scaffold(backgroundColor: Colors.white, body: child))),
      ),
    ));
    await t.pump(const Duration(milliseconds: 50));
    await t.runAsync(() async {
      final RenderRepaintBoundary b = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await b.toImage(pixelRatio: 1);
      final data = await image.toByteData(format: ImageByteFormat.png);
      File('$dir/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    });
  }

  setUpAll(_fonts);
  testWidgets('shots', (t) async {
    await shot(t, 'empty', CartEmptyView(onShop: () {}, wishlist: const [], onOpenProduct: (_) {}, onAdd: (_) {}, onSeeAllWishlist: () {}));
    await shot(t, 'loading', const CartSkeleton());
    await shot(t, 'error', CartProblemView(offline: false, onRetry: () {}));
    await shot(t, 'offline', CartProblemView(offline: true, onRetry: () {}));
    await shot(t, 'guest', Column(children: <Widget>[
      Expanded(child: ListView(children: <Widget>[CartItemTile(line: CartLineView(_item()), saved: false, onOpen: () {}, onIncrease: () {}, onDecrease: () {}, onRemove: () {}, onSave: () {})])),
      Container(margin: const EdgeInsets.all(16), padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: const Color(0xFFF5F6FC), borderRadius: BorderRadius.circular(14)), child: const Text('Login to sync your cart and get the best experience.')),
      CartPlaceBar(total: 133091, label: 'Login to continue', onPressed: () {}, onViewBill: () {}),
    ]));
    await shot(t, 'blocked', Column(children: <Widget>[
      Expanded(child: ListView(children: <Widget>[
        CartItemTile(line: CartLineView(_item(available: false)), saved: false, onOpen: () {}, onIncrease: () {}, onDecrease: () {}, onRemove: () {}, onSave: () {}),
        const CartBlockedBanner(text: 'This item is out of stock.\nRemove it to continue.'),
      ])),
      CartPlaceBar(total: 133091, label: 'Place order', onPressed: null, onViewBill: () {}, note: 'Remove or fix the item above to place your order.'),
    ]));
  });
}
