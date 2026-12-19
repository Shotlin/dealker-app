import 'package:flutter/material.dart';
import 'package:dealker_app/core/constants/api_constants.dart';
import 'package:dealker_app/core/theme/web_tokens.dart';
import 'package:dealker_app/features/products/data/models/product_model.dart';
import 'package:dealker_app/features/products/domain/entities/product_entity.dart';
import 'package:dealker_app/shared/utils/link_tap_handler.dart';
import 'package:dealker_app/shared/widgets/web_home_viewport.dart';
import 'package:dealker_app/shared/widgets/web_product_sections.dart';
import 'package:dealker_app/shared/widgets/web_section_header.dart';

class WebManifestImage extends StatelessWidget {
  const WebManifestImage(
      {required this.url, this.link, this.maxHeight = 360, super.key});
  final String url;
  final String? link;
  final double maxHeight;
  @override
  Widget build(BuildContext context) => Center(
        child: GestureDetector(
          onTap: link == null || link!.isEmpty
              ? null
              : () => handleLinkTap(context, link!),
          child: Container(
            foregroundDecoration: BoxDecoration(
                border: Border.all(color: WebTokens.border),
                borderRadius: BorderRadius.circular(WebTokens.radiusCard)),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(WebTokens.radiusCard),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: maxHeight),
                child: Image.network(ApiConstants.resolveMediaUrl(url) ?? url,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink()),
              ),
            ),
          ),
        ),
      );
}

class WebProductSection extends StatefulWidget {
  const WebProductSection(
      {required this.title,
      required this.products,
      required this.config,
      this.banner,
      this.grid = false,
      super.key});
  final String title;
  final List<ProductEntity> products;
  final Map<String, dynamic> config;
  final String? banner;
  final bool grid;
  @override
  State<WebProductSection> createState() => _WebProductSectionState();
}

class _WebProductSectionState extends State<WebProductSection> {
  int selected = 0;
  @override
  Widget build(BuildContext context) {
    final width =
        WebHomeViewport.widthOf(context) ?? MediaQuery.sizeOf(context).width;
    if (width < 700) return const SizedBox.shrink();
    final raw = widget.config['tabs'];
    final tabs = raw is List
        ? raw
            .whereType<Map>()
            .where((t) => ('${t['label'] ?? ''}'.trim().isNotEmpty ||
                '${t['sub_label'] ?? ''}'.trim().isNotEmpty))
            .toList()
        : <Map>[];
    final index = tabs.isEmpty ? 0 : selected.clamp(0, tabs.length - 1);
    final tab = tabs.isEmpty ? null : tabs[index];
    final products = <ProductEntity>[];
    if (tab != null && tab['products'] is List) {
      for (final item in tab['products'] as List) {
        if (item is Map) {
          try {
            products.add(ProductModel.fromJson(Map<String, dynamic>.from(item))
                .toEntity());
          } catch (_) {}
        }
      }
    } else if (tab == null) {
      products.addAll(widget.products);
    }
    if (tabs.isEmpty && products.isEmpty) return const SizedBox.shrink();
    final ids = tab?['category_ids'];
    final route = ids is List && ids.isNotEmpty
        ? '/categories/${ids.first}/products'
        : '/categories';
    final subtitle = '${widget.config['subtitle'] ?? ''}'.trim();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (widget.banner != null && widget.banner!.isNotEmpty) ...[
        WebManifestImage(url: widget.banner!, maxHeight: 300),
        const SizedBox(height: 16),
      ],
      WebSectionHeader(title: widget.title, route: route),
      if (subtitle.isNotEmpty) ...[
        Text(subtitle, style: const TextStyle(color: WebTokens.body)),
        const SizedBox(height: 16)
      ],
      if (tabs.isNotEmpty) ...[
        SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              for (var i = 0; i < tabs.length; i++)
                Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: SizedBox(
                        height: 40,
                        child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                                backgroundColor:
                                    i == index ? WebTokens.navy : Colors.white,
                                foregroundColor:
                                    i == index ? Colors.white : WebTokens.navy,
                                side: const BorderSide(color: WebTokens.border),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12))),
                            onPressed: () => setState(() => selected = i),
                            child: Text(
                                [
                                  '${tabs[i]['label'] ?? ''}'.trim(),
                                  '${tabs[i]['sub_label'] ?? ''}'.trim(),
                                ].where((part) => part.isNotEmpty).join(' '),
                                maxLines: 1,
                                softWrap: false)))),
            ])),
        const SizedBox(height: 16),
      ],
      if (products.isNotEmpty)
        widget.grid && products.length <= 10
            ? WebProductGrid(
                title: '', products: products, route: route, showHeader: false)
            : WebProductCarousel(
                title: '', products: products, route: route, showHeader: false),
    ]);
  }
}
