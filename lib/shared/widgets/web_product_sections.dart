import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:dealker_app/features/products/domain/entities/product_entity.dart';
import 'package:dealker_app/shared/widgets/web_home_viewport.dart';
import 'package:dealker_app/shared/widgets/web_product_card.dart';
import 'package:dealker_app/shared/widgets/web_section_header.dart';

class WebProductGrid extends StatelessWidget {
  const WebProductGrid(
      {required this.title,
      required this.products,
      required this.route,
      this.showHeader = true,
      super.key});
  final String title, route;
  final bool showHeader;
  final List<ProductEntity> products;
  @override
  Widget build(BuildContext context) {
    final width =
        WebHomeViewport.widthOf(context) ?? MediaQuery.sizeOf(context).width;
    if (width < 700 || products.isEmpty) return const SizedBox.shrink();
    final columns = width >= 1200
        ? 5
        : width >= 1000
            ? 4
            : 3;
    return Column(children: [
      if (showHeader) WebSectionHeader(title: title, route: route),
      GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: products.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              mainAxisExtent: 365),
          itemBuilder: (context, i) => WebProductCard(
              product: products[i],
              onTap: () => context.push('/product/${products[i].id}'))),
    ]);
  }
}

class WebProductCarousel extends StatefulWidget {
  const WebProductCarousel(
      {required this.title,
      required this.products,
      required this.route,
      this.showHeader = true,
      super.key});
  final String title, route;
  final bool showHeader;
  final List<ProductEntity> products;
  @override
  State<WebProductCarousel> createState() => _WebProductCarouselState();
}

class _WebProductCarouselState extends State<WebProductCarousel> {
  final controller = ScrollController();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width =
        WebHomeViewport.widthOf(context) ?? MediaQuery.sizeOf(context).width;
    if (width < 700 || widget.products.isEmpty) return const SizedBox.shrink();
    return Column(children: [
      if (widget.showHeader)
        WebSectionHeader(title: widget.title, route: widget.route),
      LayoutBuilder(
          builder: (context, constraints) => Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    SizedBox(
                        height: 140,
                        child: ListView.separated(
                            controller: controller,
                            scrollDirection: Axis.horizontal,
                            itemCount: widget.products.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 12),
                            itemBuilder: (context, i) => WebProductCard.compact(
                                product: widget.products[i],
                                onTap: () => context.push(
                                    '/product/${widget.products[i].id}')))),
                    if (widget.products.length * 292 +
                            (widget.products.length - 1) * 12 >
                        constraints.maxWidth) ...[
                      Positioned(
                          left: 0, child: arrow(Icons.chevron_left, -304)),
                      Positioned(
                          right: 0, child: arrow(Icons.chevron_right, 304)),
                    ],
                  ])),
    ]);
  }

  Widget arrow(IconData icon, double delta) => Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 2,
      child: IconButton(
          icon: Icon(icon),
          onPressed: () {
            if (controller.hasClients)
              controller.animateTo(
                  (controller.offset + delta)
                      .clamp(0.0, controller.position.maxScrollExtent),
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOut);
          }));
}
