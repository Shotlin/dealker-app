import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dealker_app/core/models/store_model.dart';
import 'package:dealker_app/core/providers/store_provider.dart';
import 'package:dealker_app/core/theme/remote_theme_provider.dart';
import 'package:dealker_app/core/theme/remote_theme_model.dart';
import 'package:dealker_app/core/theme/section_manifest_model.dart';
import 'package:dealker_app/core/theme/section_manifest_provider.dart';
import 'package:dealker_app/features/home/presentation/widgets/dynamic_home_sections.dart';
import 'package:dealker_app/shared/widgets/web_home_viewport.dart';
import 'package:dealker_app/features/addresses/domain/entities/address_entity.dart';
import 'package:dealker_app/features/addresses/presentation/providers/address_provider.dart';
import 'package:dealker_app/shared/widgets/web_store_bar.dart';
import 'package:dealker_app/shared/widgets/web_category_rail.dart';
import 'package:dealker_app/shared/widgets/web_trust_strip.dart';
import 'package:dealker_app/features/categories/presentation/providers/category_provider.dart';

class EmptyAddresses extends AddressNotifier {
  @override
  Future<List<AddressEntity>> build() async => [];
}

void main() {
  testWidgets('store pills select a store and reset category', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = ProviderContainer(overrides: [
      storesProvider.overrideWith((ref) async => [
            const StoreModel(id: 'mobile', label: 'Mobile'),
            const StoreModel(id: 'parts', label: 'Parts')
          ]),
      addressProvider.overrideWith(EmptyAddresses.new),
    ]);
    addTearDown(container.dispose);
    container.read(selectedCategoryIdProvider.notifier).select('phones');
    await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
            home: Scaffold(
                body: WebStoreBar(onNavigate: (_) {}, onOrders: () {})))));
    await tester.pump();
    await tester.tap(find.text('Parts'));
    expect(container.read(selectedStoreProvider).id, 'parts');
    expect(container.read(selectedCategoryIdProvider), '');
  });
  testWidgets('empty stores show no store pills', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(ProviderScope(
        overrides: [
          storesProvider.overrideWith((ref) async => []),
          addressProvider.overrideWith(EmptyAddresses.new)
        ],
        child: MaterialApp(
            home: Scaffold(
                body: WebStoreBar(onNavigate: (_) {}, onOrders: () {})))));
    await tester.pump();
    expect(find.text('Mobile'), findsNothing);
  });
  testWidgets('rail shows all categories and active underline', (tester) async {
    tester.view.physicalSize = const Size(800, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(ProviderScope(
        overrides: [
          tabThemesSnapshotProvider.overrideWith((ref) => null),
          tabThemesProvider.overrideWith((ref) async => const TabThemesResponse(
              storeKey: 'mobile', etag: null, tabs: [], tabMap: {}))
        ],
        child: const MaterialApp(
            home: Scaffold(
                body: SizedBox(height: 108, child: WebCategoryRail())))));
    expect(find.text('For you'), findsOneWidget);
    expect(find.text('All categories'), findsOneWidget);
    expect(find.byKey(const ValueKey('active-category-underline')),
        findsOneWidget);
  });
  testWidgets('overflowing category rail keeps arrows outside labels',
      (tester) async {
    tester.view.physicalSize = const Size(768, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final tabs = List.generate(
        8,
        (i) => TabThemeEntry(
            storeKey: 'mobile',
            tabId: '$i',
            themeId: null,
            tabKey: 'category$i',
            tabLabel: 'Category $i',
            tabIconUrl: null,
            tabTextColor: Colors.black,
            tabOrder: i,
            variant: 'A',
            themeData: RemoteTheme.defaults()));
    await tester.pumpWidget(ProviderScope(
        overrides: [
          tabThemesSnapshotProvider.overrideWith((ref) => null),
          tabThemesProvider.overrideWith((ref) async => TabThemesResponse(
              storeKey: 'mobile', etag: null, tabs: tabs, tabMap: const {})),
        ],
        child: const MaterialApp(
            home: Scaffold(
                body: SizedBox(height: 108, child: WebCategoryRail())))));
    await tester.pump();
    final leftArrow = tester.getRect(find.byIcon(Icons.chevron_left));
    final rightArrow = tester.getRect(find.byIcon(Icons.chevron_right));
    expect(tester.getRect(find.text('For you')).left,
        greaterThan(leftArrow.right));
    await tester.drag(
        find.byType(SingleChildScrollView), const Offset(-1500, 0));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('All categories')).right,
        lessThan(rightArrow.left));
  });
  testWidgets('trust items form two rows on tablet', (tester) async {
    tester.view.physicalSize = const Size(800, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester
        .pumpWidget(const MaterialApp(home: Scaffold(body: WebTrustStrip())));
    expect(find.text('Genuine products'), findsOneWidget);
    expect(find.text('Fast delivery'), findsOneWidget);
    expect(find.text('Easy returns'), findsOneWidget);
    expect(find.text('Secure payments'), findsOneWidget);
    expect(tester.getCenter(find.text('Easy returns')).dy,
        greaterThan(tester.getCenter(find.text('Genuine products')).dy));
  });
  testWidgets('rail distributes cells and shrinks when pinned', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        tabThemesSnapshotProvider.overrideWith((ref) => null),
        tabThemesProvider.overrideWith((ref) async => const TabThemesResponse(
            storeKey: 'mobile', etag: null, tabs: [], tabMap: {})),
      ],
      child: MaterialApp(
          home: Scaffold(
              body: CustomScrollView(slivers: [
        SliverPersistentHeader(
            pinned: true, delegate: WebCategoryRailDelegate()),
        const SliverToBoxAdapter(child: SizedBox(height: 1600)),
      ]))),
    ));
    final left = tester.getCenter(find.text('For you')).dx;
    final right = tester.getCenter(find.text('All categories')).dx;
    expect(right - left, greaterThan(500));
    expect(tester.getSize(find.byType(WebCategoryRail)).height, 112);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(WebCategoryRail)).height, 52);
    expect(find.byKey(const ValueKey('active-category-underline')),
        findsOneWidget);
  });

  testWidgets('trust strip appears with no hero', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        activeTabKeyProvider.overrideWith((ref) => 'test'),
        categoryCollectionProvider.overrideWith((ref) async => []),
        tabThemesSnapshotProvider.overrideWith((ref) => null),
        tabThemesProvider.overrideWith((ref) async => const TabThemesResponse(
            storeKey: 'mobile', etag: null, tabs: [], tabMap: {})),
        activeSectionManifestProvider
            .overrideWith((ref) => SectionManifestResponse.empty),
      ],
      child: const MaterialApp(
          home: Scaffold(
              body: WebHomeViewport(
        width: 1200,
        child: CustomScrollView(slivers: [DynamicHomeSections()]),
      ))),
    ));
    expect(find.byType(WebTrustStrip), findsOneWidget);
    expect(find.text('Genuine products'), findsOneWidget);
  });

  testWidgets('phone width hides wide widgets', (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
          home: Scaffold(
              body: Column(children: [
        WebStoreBar(onNavigate: (_) {}, onOrders: () {}),
        const WebCategoryRail(),
        const WebTrustStrip(),
      ]))),
    ));
    expect(find.text('For you'), findsNothing);
    expect(find.text('Genuine products'), findsNothing);
    expect(find.text('Auctions'), findsNothing);
    expect(find.byKey(const ValueKey('web-hero-dot-0')), findsNothing);
  });

  testWidgets('hero shows controls only for multiple banners', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Future<void> showBanners(int count) async {
      final entry = SectionManifestEntry(
        id: 'hero',
        type: SectionType.promoCarousel,
        order: 0,
        visible: true,
        merchBinding: null,
        config: {
          'banner_source': 'custom',
          'auto_scroll': false,
          'images': List.generate(count, (i) => 'https://example.test/$i.png'),
        },
      );
      await tester.pumpWidget(ProviderScope(
        key: ValueKey(count),
        overrides: [
          activeTabKeyProvider.overrideWith((ref) => 'test'),
          categoryCollectionProvider.overrideWith((ref) async => []),
          tabThemesSnapshotProvider.overrideWith((ref) => null),
          tabThemesProvider.overrideWith((ref) async => const TabThemesResponse(
              storeKey: 'mobile', etag: null, tabs: [], tabMap: {})),
          activeTabThemeProvider.overrideWith((ref) => RemoteTheme.defaults()),
          activeSectionManifestProvider
              .overrideWith((ref) => SectionManifestResponse(
                    tabKey: 'test',
                    storeKey: 'mobile',
                    sections: [entry],
                  )),
        ],
        child: const MaterialApp(
            home: Scaffold(
                body: WebHomeViewport(
          width: 1200,
          child: CustomScrollView(slivers: [DynamicHomeSections()]),
        ))),
      ));
      await tester.pump();
    }

    await showBanners(3);
    expect(find.byKey(const ValueKey('web-hero-dot-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('web-hero-dot-2')), findsOneWidget);
    expect(find.byIcon(Icons.chevron_left), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right), findsOneWidget);
    await showBanners(1);
    expect(find.byKey(const ValueKey('web-hero-dot-0')), findsNothing);
    expect(find.byIcon(Icons.chevron_left), findsNothing);
    expect(find.byIcon(Icons.chevron_right), findsNothing);
  });
}
