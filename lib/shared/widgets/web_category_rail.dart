import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dealker_app/core/constants/api_constants.dart';
import 'package:dealker_app/core/providers/store_provider.dart';
import 'package:dealker_app/core/theme/remote_theme_provider.dart';
import 'package:dealker_app/core/theme/web_tokens.dart';
import 'package:dealker_app/shared/widgets/app_image.dart';

class WebCategoryRail extends ConsumerStatefulWidget {
  const WebCategoryRail({super.key, this.compactness = 0});
  final double compactness;
  @override
  ConsumerState<WebCategoryRail> createState() => _WebCategoryRailState();
}

class _WebCategoryRailState extends ConsumerState<WebCategoryRail> {
  final controller = ScrollController();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void scroll(double delta) {
    if (!controller.hasClients) return;
    controller.animateTo(
        (controller.offset + delta)
            .clamp(0.0, controller.position.maxScrollExtent),
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.sizeOf(context).width < 700) return const SizedBox.shrink();
    final selected = ref.watch(selectedCategoryIdProvider);
    final snapshot = ref.watch(tabThemesSnapshotProvider)?.tabs;
    final tabs = snapshot != null && snapshot.isNotEmpty
        ? snapshot
        : ref.watch(tabThemesProvider).asData?.value.tabs;
    final categories = tabs?.where((t) => t.tabKey != 'all').toList() ?? [];
    Widget item(String label, String? url, bool active, VoidCallback onTap,
            String asset) =>
        InkWell(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              decoration: const BoxDecoration(
                  border: Border(
                      right: BorderSide(color: WebTokens.railSeparator))),
              child: Column(children: [
                ClipRect(
                  child: Align(
                    heightFactor: 1 - widget.compactness,
                    child: Opacity(
                      opacity: 1 - widget.compactness,
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: url == null || url.isEmpty
                            ? Image.asset('assets/web/icons/$asset.png')
                            : AppImage(
                                imageUrl:
                                    ApiConstants.resolveMediaUrl(url) ?? url,
                                memCacheWidth: 160,
                                memCacheHeight: 160,
                                fit: BoxFit.contain,
                                errorWidget:
                                    Image.asset('assets/web/icons/$asset.png')),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 6 * (1 - widget.compactness)),
                Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontFamily: 'DMSans',
                        fontSize: 13,
                        color: active ? WebTokens.navy : WebTokens.ink,
                        fontWeight:
                            active ? FontWeight.w800 : FontWeight.w600)),
                const Spacer(),
                Container(
                    key: active
                        ? const ValueKey('active-category-underline')
                        : null,
                    height: 3,
                    decoration: BoxDecoration(
                        color: active ? WebTokens.yellow : Colors.transparent,
                        borderRadius: BorderRadius.circular(3))),
              ]),
            ));
    final children = <Widget>[
      item(
          'For you',
          null,
          selected.isEmpty || selected == 'all',
          () => ref.read(selectedCategoryIdProvider.notifier).select(''),
          'all'),
      for (final tab in categories)
        item(
            tab.tabLabel,
            tab.tabIconUrl,
            selected == tab.tabKey,
            () => ref
                .read(selectedCategoryIdProvider.notifier)
                .select(tab.tabKey),
            'mobile'),
      item('All categories', null, false, () => context.go('/categories'),
          'all'),
    ];
    return Container(
        color: Colors.white,
        child: Center(
            child: ConstrainedBox(
                constraints:
                    const BoxConstraints(maxWidth: WebTokens.maxContent),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                      horizontal:
                          WebTokens.gutter(MediaQuery.sizeOf(context).width)),
                  child: LayoutBuilder(builder: (context, constraints) {
                    final overflow =
                        children.length * 122 > constraints.maxWidth;
                    final cells = overflow
                        ? children
                            .map((child) => SizedBox(width: 122, child: child))
                            .toList()
                        : children
                            .map((child) => Expanded(child: child))
                            .toList();
                    return Stack(children: [
                      Padding(
                          padding: EdgeInsets.symmetric(
                              horizontal: overflow ? 44 : 0),
                          child: ScrollConfiguration(
                              behavior: ScrollConfiguration.of(context)
                                  .copyWith(dragDevices: {
                                ...ScrollConfiguration.of(context).dragDevices,
                                PointerDeviceKind.mouse
                              }),
                              child: SingleChildScrollView(
                                  controller: controller,
                                  scrollDirection: Axis.horizontal,
                                  child: SizedBox(
                                      width: overflow
                                          ? children.length * 122.0
                                          : constraints.maxWidth,
                                      height: constraints.maxHeight,
                                      child: Row(children: cells))))),
                      if (overflow) ...[
                        Positioned(
                            left: 0,
                            top: (constraints.maxHeight - 44) / 2,
                            child:
                                _arrow(Icons.chevron_left, () => scroll(-300))),
                        Positioned(
                            right: 0,
                            top: (constraints.maxHeight - 44) / 2,
                            child:
                                _arrow(Icons.chevron_right, () => scroll(300))),
                      ],
                    ]);
                  }),
                ))));
  }

  Widget _arrow(IconData icon, VoidCallback action) => Material(
      elevation: 3,
      shape: const CircleBorder(),
      color: Colors.white,
      child: SizedBox(
          width: 44,
          height: 44,
          child: IconButton(
              onPressed: action, icon: Icon(icon, color: WebTokens.navy))));
}

class WebCategoryRailDelegate extends SliverPersistentHeaderDelegate {
  @override
  double get minExtent => 52;
  @override
  double get maxExtent => 112;
  @override
  Widget build(
          BuildContext context, double shrinkOffset, bool overlapsContent) =>
      DecoratedBox(
          decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: WebTokens.border))),
          child: WebCategoryRail(
              compactness:
                  (shrinkOffset / (maxExtent - minExtent)).clamp(0.0, 1.0)));
  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) =>
      false;
}
