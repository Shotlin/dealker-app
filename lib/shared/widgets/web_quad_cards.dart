import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dealker_app/core/theme/web_tokens.dart';
import 'package:dealker_app/features/categories/domain/entities/category_entity.dart';
import 'package:dealker_app/features/categories/presentation/providers/category_provider.dart';
import 'package:dealker_app/shared/widgets/app_image.dart';
import 'package:dealker_app/shared/widgets/web_home_viewport.dart';
import 'package:dealker_app/shared/widgets/web_section_header.dart';

class WebQuadCards extends ConsumerWidget {
  const WebQuadCards({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final width =
        WebHomeViewport.widthOf(context) ?? MediaQuery.sizeOf(context).width;
    if (width < 700) return const SizedBox.shrink();
    final categories = ref.watch(categoryCollectionProvider).asData?.value ??
        <CategoryEntity>[];
    final parents = categories
        .where((c) => c.isActive && !c.isBundle && c.isParent)
        .toList()
      ..sort((a, b) {
        final order = a.sortOrder.compareTo(b.sortOrder);
        return order != 0 ? order : b.productCount.compareTo(a.productCount);
      });
    final cards = <(CategoryEntity, List<_QuadTile>)>[];
    for (final parent in parents) {
      final children = categories
          .where((c) =>
              c.isActive &&
              !c.isBundle &&
              c.parentId == parent.id &&
              c.imageUrl != null &&
              c.imageUrl!.trim().isNotEmpty)
          .toList()
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
      var tiles = [
        for (final c in children.take(4))
          _QuadTile(c.name, c.imageUrl!, '/categories/${c.id}/products')
      ];
      if (tiles.length < 4) {
        final products = ref
                .watch(categoryProductShelfProvider(CategoryProductShelfRequest(
                    categoryIds: [parent.id],
                    limitPerCategory: 4,
                    maxItems: 4)))
                .asData
                ?.value ??
            [];
        tiles = [
          ...tiles,
          for (final p in products.take(4 - tiles.length))
            if ((p.thumbnailUrl ?? (p.images.isEmpty ? '' : p.images.first))
                .isNotEmpty)
              _QuadTile(
                  p.name, p.thumbnailUrl ?? p.images.first, '/product/${p.id}')
        ];
      }
      if (tiles.length >= 2) cards.add((parent, tiles));
      if (cards.length == 4) break;
    }
    if (cards.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(builder: (context, constraints) {
      final columns = width < 1000 ? 2 : 4;
      final cardWidth = (constraints.maxWidth - 16 * (columns - 1)) / columns;
      return Column(children: [
        for (var start = 0; start < cards.length; start += columns) ...[
          if (start > 0) const SizedBox(height: 16),
          IntrinsicHeight(
              child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                for (var i = start;
                    i < cards.length && i < start + columns;
                    i++) ...[
                  if (i > start) const SizedBox(width: 16),
                  _QuadCard(
                      parent: cards[i].$1,
                      tiles: cards[i].$2,
                      width: cardWidth),
                ],
              ])),
        ],
      ]);
    });
  }
}

class _QuadTile {
  const _QuadTile(this.name, this.image, this.route);
  final String name, image, route;
}

class _QuadCard extends StatelessWidget {
  const _QuadCard(
      {required this.parent, required this.tiles, required this.width});
  final CategoryEntity parent;
  final List<_QuadTile> tiles;
  final double width;
  @override
  Widget build(BuildContext context) {
    return Container(
        width: width,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: WebTokens.border),
            borderRadius: BorderRadius.circular(18)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
                child: Text(webDisplayTitle(parent.name),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: WebTokens.ink))),
            TextButton(
                onPressed: () =>
                    context.push('/categories/${parent.id}/products'),
                child: const Text('See all',
                    style: TextStyle(fontSize: 12, color: WebTokens.navy)))
          ]),
          for (var start = 0; start < tiles.length; start += 2) ...[
            if (start > 0) const SizedBox(height: 8),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (var i = start; i < start + 2; i++) ...[
                if (i > start) const SizedBox(width: 8),
                Expanded(
                    child: AspectRatio(
                        aspectRatio: .78,
                        child: i >= tiles.length
                            ? const SizedBox.shrink()
                            : InkWell(
                                onTap: () => context.push(tiles[i].route),
                                child: Column(children: [
                                  Expanded(
                                      child: Container(
                                          width: double.infinity,
                                          padding: const EdgeInsets.all(5),
                                          decoration: BoxDecoration(
                                              color: WebTokens.canvas,
                                              borderRadius:
                                                  BorderRadius.circular(12)),
                                          child: AppImage(
                                              imageUrl: tiles[i].image,
                                              memCacheWidth: 250,
                                              memCacheHeight: 250,
                                              fit: BoxFit.contain))),
                                  const SizedBox(height: 4),
                                  Text(tiles[i].name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontSize: 13, color: WebTokens.ink)),
                                ])))),
              ],
            ]),
          ],
        ]));
  }
}
