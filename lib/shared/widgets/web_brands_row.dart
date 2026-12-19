import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:dealker_app/core/theme/web_tokens.dart';
import 'package:dealker_app/shared/utils/link_tap_handler.dart';
import 'package:dealker_app/shared/widgets/app_image.dart';
import 'package:dealker_app/shared/widgets/web_home_viewport.dart';
import 'package:dealker_app/shared/widgets/web_section_header.dart';

class WebBrandsRow extends StatelessWidget {
  const WebBrandsRow({required this.config, super.key});
  final Map<String, dynamic> config;
  @override
  Widget build(BuildContext context) {
    final width =
        WebHomeViewport.widthOf(context) ?? MediaQuery.sizeOf(context).width;
    if (width < 700) return const SizedBox.shrink();
    final raw = config['cards'];
    final cards = raw is List ? raw.whereType<Map>().toList() : <Map>[];
    if (cards.isEmpty &&
        '${config['brand_logo_url'] ?? ''}'.trim().isNotEmpty) {
      cards.add({
        'logo_url': config['brand_logo_url'],
        'brand_name': config['brand_name'],
        'caption': config['tagline'],
        'link_url': config['link_url']
      });
    }
    final visible = cards
        .where(
            (c) => '${c['logo_url'] ?? c['image_url'] ?? ''}'.trim().isNotEmpty)
        .take(8)
        .toList();
    if (visible.isEmpty) return const SizedBox.shrink();
    return Column(children: [
      const WebSectionHeader(title: 'Top brands'),
      LayoutBuilder(builder: (context, constraints) {
        final columns = width < 1000 ? 4 : 8;
        final tileWidth = (constraints.maxWidth - 16 * (columns - 1)) / columns;
        return Wrap(spacing: 16, runSpacing: 16, children: [
          for (final card in visible)
            InkWell(
                onTap: () {
                  final link = '${card['link_url'] ?? ''}'.trim();
                  final category = '${card['category_id'] ?? ''}'.trim();
                  final query =
                      '${card['search_query'] ?? card['brand_name'] ?? ''}'
                          .trim();
                  if (link.isNotEmpty) {
                    handleLinkTap(context, link);
                  } else if (category.isNotEmpty) {
                    context.push('/categories/$category/products');
                  } else if (query.isNotEmpty) {
                    context
                        .push('/search?q=${Uri.encodeQueryComponent(query)}');
                  }
                },
                child: Container(
                    width: tileWidth,
                    height: 96,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: WebTokens.border),
                        borderRadius: BorderRadius.circular(14)),
                    child: Column(children: [
                      Expanded(
                          child: AppImage(
                              imageUrl:
                                  '${card['logo_url'] ?? card['image_url']}',
                              memCacheWidth: 300,
                              memCacheHeight: 160,
                              fit: BoxFit.contain)),
                      if ('${card['caption'] ?? card['offer_text'] ?? ''}'
                          .trim()
                          .isNotEmpty)
                        Text('${card['caption'] ?? card['offer_text']}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 12, color: WebTokens.navy)),
                    ]))),
        ]);
      }),
    ]);
  }
}
