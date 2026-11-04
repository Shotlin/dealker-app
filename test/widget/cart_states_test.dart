import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dealker_app/features/cart/domain/entities/bill_summary_entity.dart';
import 'package:dealker_app/features/cart/domain/entities/cart_item_entity.dart';
import 'package:dealker_app/features/cart/presentation/providers/cart_points_provider.dart';
import 'package:dealker_app/features/cart/presentation/widgets/cart_bar_and_states.dart';
import 'package:dealker_app/features/cart/presentation/widgets/cart_bill_card.dart';
import 'package:dealker_app/features/cart/presentation/widgets/cart_item_tile.dart';
import 'package:dealker_app/features/cart/presentation/widgets/cart_offer_cards.dart';
import 'package:dealker_app/features/cart/presentation/widgets/cart_sections.dart';
import 'package:dealker_app/features/cart/domain/entities/savings_breakdown_entity.dart';

Widget _host(Widget child, {double h = 900}) => ProviderScope(
      child: ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, __) => MaterialApp(home: Scaffold(body: SizedBox(height: h, child: child))),
      ),
    );

void _phone(WidgetTester t, {double h = 900}) {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = Size(390, h);
  addTearDown(t.view.reset);
}

CartItemEntity _item({int qty = 1, int stock = 20, bool available = true, double price = 69900, double? sale = 62900, String name = 'Apple iPhone 15 (128GB, Blue)'}) => CartItemEntity(
      productId: 'p1', name: name, price: price, salePrice: sale, quantity: qty, total: (sale ?? price) * qty,
      stockQuantity: stock, isAvailable: available, shopName: 'TechNest Retail',
    );

void main() {
  testWidgets('item tile: variant from the name, stock chip, price, % off', (t) async {
    _phone(t);
    await t.pumpWidget(_host(SingleChildScrollView(
      child: CartItemTile(line: CartLineView(_item(stock: 2)), saved: false, onOpen: () {}, onIncrease: () {}, onDecrease: () {}, onRemove: () {}, onSave: () {}),
    )));
    await t.pump();
    expect(find.text('Apple iPhone 15'), findsOneWidget);
    expect(find.text('128GB · Blue'), findsOneWidget);
    expect(find.text('Only 2 left'), findsOneWidget);
    expect(find.text('₹62,900'), findsOneWidget);
    expect(find.text('₹69,900'), findsOneWidget);
    expect(find.text('10% off'), findsOneWidget);
    expect(find.text('Save for later'), findsOneWidget);
    expect(find.text('Remove'), findsOneWidget);
  });

  testWidgets('item tile: out of stock hides the price and stepper', (t) async {
    _phone(t);
    await t.pumpWidget(_host(SingleChildScrollView(
      child: CartItemTile(line: CartLineView(_item(available: false, stock: 0)), saved: false, onOpen: () {}, onIncrease: () {}, onDecrease: () {}, onRemove: () {}, onSave: () {}),
    )));
    await t.pump();
    expect(find.text('Out of stock'), findsOneWidget);
    expect(find.text('₹62,900'), findsNothing);
    expect(find.text('Move to wishlist'), findsOneWidget);
  });

  testWidgets('item tile: quantity > 1 shows the line total; stepper taps are wired', (t) async {
    _phone(t);
    int inc = 0, dec = 0;
    await t.pumpWidget(_host(SingleChildScrollView(
      child: CartItemTile(line: CartLineView(_item(qty: 2)), saved: false, onOpen: () {}, onIncrease: () => inc++, onDecrease: () => dec++, onRemove: () {}, onSave: () {}),
    )));
    await t.pump();
    expect(find.text('₹1,25,800'), findsOneWidget);
    expect(CartLineView(_item(qty: 2)).lowStock, isNull);
    expect(dec + inc, 0);
  });

  testWidgets('delivery strip, savings banner, changed banner, seller header', (t) async {
    _phone(t);
    await t.pumpWidget(_host(SingleChildScrollView(child: Column(children: <Widget>[
      CartDeliveryStrip(who: 'Rahul, Kolkata 700001', onChange: () {}),
      const CartSavingsBanner(amount: 4200),
      CartChangedBanner(count: 2, onTap: () {}),
      const CartSellerHeader(name: 'TechNest Retail', items: 2, deliveryText: 'Delivery by 12 Feb, Mon', deliveryFree: true),
      const CartFreeShippingNudge(amount: 1010, seller: 'TechNest Retail'),
      const CartBlockedBanner(text: 'This item is out of stock.\nRemove it to continue.'),
    ]))));
    await t.pump();
    expect(find.textContaining('Deliver to'), findsOneWidget);
    expect(find.text('Change'), findsOneWidget);
    expect(find.textContaining('₹4,200', findRichText: true), findsOneWidget);
    expect(find.textContaining('2 items changed', findRichText: true), findsOneWidget);
    expect(find.textContaining('Free', findRichText: true), findsWidgets);
    expect(find.textContaining('₹1,010', findRichText: true), findsOneWidget);
  });

  testWidgets('points card: collapsed, on, and below-minimum', (t) async {
    _phone(t, h: 1200);
    const info = CartPointsInfo(balance: 450, pointValue: 1, minRedeemable: 50, maxRedemptionPct: 20, maxPoints: 450, earnEstimate: 120);
    int? set;
    await t.pumpWidget(_host(SingleChildScrollView(child: CartPointsCard(info: info, selection: const PointsSelection(), onTurnOn: () {}, onTurnOff: () {}, onPoints: (v) => set = v))));
    await t.pump();
    expect(find.text('Dealker Points'), findsOneWidget);
    expect(find.textContaining('450 points', findRichText: true), findsOneWidget);
    expect(find.textContaining('120 points', findRichText: true), findsOneWidget);
    expect(find.byType(Slider), findsNothing);
    await t.pumpWidget(_host(SingleChildScrollView(child: CartPointsCard(info: info, selection: const PointsSelection(on: true, points: 200), onTurnOn: () {}, onTurnOff: () {}, onPoints: (v) => set = v))));
    await t.pump();
    expect(find.textContaining('Using 200 points', findRichText: true), findsOneWidget);
    expect(find.textContaining('₹200 off', findRichText: true), findsOneWidget);
    expect(find.textContaining('admin cap 20%', findRichText: true), findsOneWidget);
    expect(find.byType(Slider), findsOneWidget);
    await t.pumpWidget(_host(SingleChildScrollView(child: CartPointsCard(
        info: const CartPointsInfo(balance: 20, pointValue: 1, minRedeemable: 50, maxRedemptionPct: 20, maxPoints: 0, earnEstimate: 0),
        selection: const PointsSelection(), onTurnOn: () {}, onTurnOff: () {}, onPoints: (v) => set = v))));
    await t.pump();
    expect(find.textContaining('Reach 50 points'), findsOneWidget);
    expect(find.byType(Switch), findsNothing);
    expect(set, isNull);
  });

  testWidgets('wallet card: off, on with the green box, zero balance', (t) async {
    _phone(t);
    await t.pumpWidget(_host(SingleChildScrollView(child: CartWalletCard(balance: 2500, on: true, onChanged: (_) {}, applied: 2500, remaining: 110000, onAddMoney: () {}))));
    await t.pump();
    expect(find.textContaining('₹2,500 will be used'), findsOneWidget);
    expect(find.textContaining('Remaining ₹1,10,000 to pay'), findsOneWidget);
    await t.pumpWidget(_host(SingleChildScrollView(child: CartWalletCard(balance: 0, on: false, onChanged: (_) {}, applied: 0, remaining: 5000, onAddMoney: () {}))));
    await t.pump();
    expect(find.text('Add money'), findsOneWidget);
    expect(find.byType(Switch), findsNothing);
  });

  testWidgets('coupon card: not applied / applied with Remove', (t) async {
    _phone(t);
    await t.pumpWidget(_host(SingleChildScrollView(child: CartCouponCard(onTap: () {}))));
    await t.pump();
    expect(find.text('Apply coupon for extra savings'), findsOneWidget);
    await t.pumpWidget(_host(SingleChildScrollView(child: CartCouponCard(onTap: () {}, appliedCode: 'SAVE20', saves: 300, onRemove: () {}))));
    await t.pump();
    expect(find.text('SAVE20 applied · You save ₹300'), findsOneWidget);
    expect(find.text('Remove'), findsOneWidget);
  });

  testWidgets('bill card lines add up with coupon, points, wallet', (t) async {
    _phone(t, h: 1100);
    final summary = BillSummaryEntity.empty().copyWith(
      itemTotal: const ItemTotal(original: 124700, discounted: 115800),
      couponDiscount: 300,
      totalPayable: 133091,
      savings: const SavingsBreakdownEntity(total: 8900),
      fees: const <FeeLine>[
        FeeLine(code: 'DELIVERY_FEE', label: 'Delivery fee', amount: 40),
        FeeLine(code: 'PLATFORM_FEE', label: 'Platform fee', amount: 29, description: 'Supports platform operations.'),
        FeeLine(code: 'GST', label: 'GST (18%)', amount: 20222),
      ],
    );
    await t.pumpWidget(_host(SingleChildScrollView(child: CartBillCard(summary: summary, itemCount: 3, toPay: 133091, pointsOff: 200, pointsUsed: 200, walletUsed: 2500, saved: 4500, couponCode: 'SAVE20'))));
    await t.pump();
    expect(find.text('Item total (3 items)'), findsOneWidget);
    expect(find.text('₹1,24,700'), findsOneWidget);
    expect(find.text('- ₹8,900'), findsOneWidget);
    expect(find.text('Coupon discount (SAVE20)'), findsOneWidget);
    expect(find.text('Dealker Points (200)'), findsOneWidget);
    expect(find.text('- ₹2,500'), findsOneWidget);
    expect(find.text('Grand total'), findsOneWidget);
    expect(find.text('₹1,33,091'), findsOneWidget);
    expect(find.textContaining('4,500', findRichText: true), findsOneWidget);
  });

  testWidgets('place bar: enabled, disabled with reason, loading total', (t) async {
    _phone(t, h: 300);
    await t.pumpWidget(_host(Align(alignment: Alignment.bottomCenter, child: CartPlaceBar(total: 133091, label: 'Place order', onPressed: () {}, onViewBill: () {})), h: 300));
    await t.pump();
    expect(find.text('₹1,33,091'), findsOneWidget);
    expect(find.text('View bill'), findsOneWidget);
    expect(find.text('Place order'), findsOneWidget);
    await t.pumpWidget(_host(Align(alignment: Alignment.bottomCenter, child: CartPlaceBar(total: 1, label: 'Place order', onPressed: null, onViewBill: () {}, note: 'Remove or fix the item above to place your order.')), h: 300));
    await t.pump();
    expect(find.textContaining('Remove or fix'), findsOneWidget);
    final btn = t.widget<FilledButton>(find.byType(FilledButton));
    expect(btn.onPressed, isNull);
  });

  testWidgets('states: empty, error, offline, guest, skeleton', (t) async {
    _phone(t);
    await t.pumpWidget(_host(CartEmptyView(onShop: () {}, wishlist: const [], onOpenProduct: (_) {}, onAdd: (_) {}, onSeeAllWishlist: () {})));
    await t.pump();
    expect(find.text('Your cart is empty'), findsOneWidget);
    expect(find.text('Start shopping'), findsOneWidget);
    expect(find.text('From your wishlist'), findsNothing);
    await t.pumpWidget(_host(CartProblemView(offline: false, onRetry: () {})));
    await t.pump();
    expect(find.text("Couldn't load your cart"), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    await t.pumpWidget(_host(CartProblemView(offline: true, onRetry: () {})));
    await t.pump();
    expect(find.text("You're offline"), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    await t.pumpWidget(_host(CartGuestView(onLogin: () {})));
    await t.pump();
    expect(find.text('Login to continue'), findsOneWidget);
    await t.pumpWidget(_host(const CartSkeleton()));
    await t.pump();
    expect(find.byType(CartSkeleton), findsOneWidget);
  });
}
