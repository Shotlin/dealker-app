import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dealker_app/core/constants/api_constants.dart';
import 'package:dealker_app/core/providers/store_provider.dart';
import 'package:dealker_app/core/theme/web_tokens.dart';
import 'package:dealker_app/features/addresses/presentation/providers/address_provider.dart';
import 'package:dealker_app/routing/app_router.dart';
import 'package:dealker_app/shared/utils/address_utils.dart';
import 'package:dealker_app/shared/widgets/address_bottom_sheet.dart';
import 'package:dealker_app/shared/widgets/app_image.dart';

class WebStoreBar extends ConsumerStatefulWidget {
  const WebStoreBar(
      {required this.onNavigate, required this.onOrders, super.key});
  final ValueChanged<String> onNavigate;
  final VoidCallback onOrders;

  @override
  ConsumerState<WebStoreBar> createState() => _WebStoreBarState();
}

class _WebStoreBarState extends ConsumerState<WebStoreBar> {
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
    final stores = ref.watch(storesProvider);
    final selected = ref.watch(selectedStoreProvider);
    final signedIn = ref.watch(currentUserProvider) != null;
    final addresses =
        signedIn ? ref.watch(addressProvider).asData?.value : null;
    final addressLabel =
        resolveAddressLabel(isLoggedIn: signedIn, addresses: addresses);
    final links = <(String, VoidCallback)>[
      ('Auctions', () => widget.onNavigate('/auctions')),
      ('Repair', () => widget.onNavigate('/repair')),
      ('Sell your phone', () => widget.onNavigate('/sell')),
      ('Shops near you', () => widget.onNavigate('/shops')),
      ('Orders', widget.onOrders),
    ];
    final items = <Widget>[
      ...stores.when(
          data: (items) => items.map((store) {
                final url = ApiConstants.resolveMediaUrl(store.iconUrl);
                final active = selected.id == store.id;
                return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Material(
                      color: active ? WebTokens.yellow : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                          onTap: () {
                            ref
                                .read(selectedStoreProvider.notifier)
                                .select(store);
                            ref
                                .read(selectedCategoryIdProvider.notifier)
                                .select('');
                          },
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            height: 44,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                    color: active
                                        ? WebTokens.yellow
                                        : WebTokens.border)),
                            child:
                                Row(mainAxisSize: MainAxisSize.min, children: [
                              SizedBox(
                                  width: 26,
                                  height: 26,
                                  child: url == null
                                      ? const Icon(Icons.storefront,
                                          color: WebTokens.navy, size: 26)
                                      : AppImage(
                                          imageUrl: url,
                                          memCacheWidth: 120,
                                          memCacheHeight: 120,
                                          fit: BoxFit.contain)),
                              const SizedBox(width: 8),
                              Text(store.label,
                                  style: TextStyle(
                                      color: WebTokens.ink,
                                      fontSize: 14,
                                      fontWeight: active
                                          ? FontWeight.w700
                                          : FontWeight.w600)),
                            ]),
                          )),
                    ));
              }).toList(),
          loading: () => List.generate(
              3,
              (_) => Container(
                  width: 85,
                  height: 36,
                  margin: const EdgeInsets.only(right: 12),
                  decoration: BoxDecoration(
                      color: WebTokens.canvas,
                      borderRadius: BorderRadius.circular(14)))),
          error: (_, __) => <Widget>[]),
      ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 170),
          child: InkWell(
            onTap: () => showAddressSheet(context, ref),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.location_on, size: 18, color: WebTokens.navy),
              Flexible(
                  child: Text(addressLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          const TextStyle(fontSize: 13, color: WebTokens.ink))),
            ]),
          )),
      for (final link in links) ...[
        Container(height: 22, width: 1, color: WebTokens.border),
        InkWell(
            onTap: link.$2,
            child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 14),
                child: Text(link.$1,
                    style:
                        const TextStyle(fontSize: 14, color: WebTokens.ink)))),
      ],
    ];
    final compact = MediaQuery.sizeOf(context).width < 1200;
    return Container(
      height: 56,
      decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(bottom: BorderSide(color: WebTokens.border))),
      child: Center(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: WebTokens.maxContent),
              child: Padding(
                padding: EdgeInsets.symmetric(
                    horizontal: compact
                        ? 4
                        : WebTokens.gutter(MediaQuery.sizeOf(context).width)),
                child: Row(children: [
                  if (compact)
                    IconButton(
                        tooltip: 'Scroll navigation left',
                        onPressed: () => scroll(-300),
                        icon: const Icon(Icons.chevron_left)),
                  Expanded(
                      child: ScrollConfiguration(
                          behavior: ScrollConfiguration.of(context).copyWith(
                              dragDevices: {
                                ...ScrollConfiguration.of(context).dragDevices,
                                PointerDeviceKind.mouse
                              }),
                          child: compact
                              ? SingleChildScrollView(
                                  controller: controller,
                                  scrollDirection: Axis.horizontal,
                                  child: Row(children: items))
                              : FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Row(children: items)))),
                  if (compact)
                    IconButton(
                        tooltip: 'Scroll navigation right',
                        onPressed: () => scroll(300),
                        icon: const Icon(Icons.chevron_right)),
                ]),
              ))),
    );
  }
}
