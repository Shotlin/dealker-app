import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:dealker_app/core/theme/web_tokens.dart';
import 'package:dealker_app/features/products/domain/entities/product_entity.dart';
import 'package:dealker_app/shared/widgets/web_home_viewport.dart';
import 'package:dealker_app/shared/widgets/web_product_card.dart';
import 'package:dealker_app/shared/widgets/web_section_header.dart';

class WebDealModule extends StatefulWidget {
  const WebDealModule(
      {required this.title,
      required this.products,
      required this.viewAllRoute,
      this.endsAt,
      super.key});
  final String title, viewAllRoute;
  final List<ProductEntity> products;
  final DateTime? endsAt;
  @override
  State<WebDealModule> createState() => _WebDealModuleState();
}

class _WebDealModuleState extends State<WebDealModule> {
  final controller = ScrollController();
  Timer? timer;
  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    timer?.cancel();
    if (widget.endsAt != null)
      timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
  }

  @override
  void didUpdateWidget(covariant WebDealModule oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.endsAt != widget.endsAt) _startTimer();
  }

  @override
  void dispose() {
    timer?.cancel();
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if ((WebHomeViewport.widthOf(context) ?? MediaQuery.sizeOf(context).width) <
            700 ||
        widget.products.isEmpty) return const SizedBox.shrink();
    final remaining = widget.endsAt?.difference(DateTime.now());
    final seconds =
        remaining == null || remaining.isNegative ? 0 : remaining.inSeconds;
    String two(int n) => n.toString().padLeft(2, '0');
    return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
            color: WebTokens.dealTint, borderRadius: BorderRadius.circular(20)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Flexible(
                child: Text(webDisplayTitle(widget.title),
                    style: const TextStyle(
                        fontFamily: WebTokens.headingFont,
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: WebTokens.navy))),
            const SizedBox(width: 16),
            if (widget.endsAt != null)
              Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                      color: WebTokens.yellow,
                      borderRadius: BorderRadius.circular(20)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.access_time,
                        size: 18, color: WebTokens.navy),
                    Text(
                        ' Ends in ${two(seconds ~/ 3600)}:${two(seconds ~/ 60 % 60)}:${two(seconds % 60)}',
                        style: const TextStyle(
                            color: WebTokens.navy, fontWeight: FontWeight.w700))
                  ])),
            const Spacer(),
            FilledButton(
                onPressed: () => context.push(widget.viewAllRoute),
                style: FilledButton.styleFrom(backgroundColor: WebTokens.navy),
                child: const Text('View all')),
          ]),
          const SizedBox(height: 16),
          LayoutBuilder(
              builder: (context, constraints) => Stack(
                      alignment: Alignment.center,
                      clipBehavior: Clip.none,
                      children: [
                        SizedBox(
                            height: 365,
                            child: ListView.separated(
                                controller: controller,
                                scrollDirection: Axis.horizontal,
                                itemCount: widget.products.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(width: 12),
                                itemBuilder: (context, index) {
                                  final product = widget.products[index];
                                  return WebProductCard(
                                      product: product,
                                      onTap: () => context
                                          .push('/product/${product.id}'));
                                })),
                        if (widget.products.length * 280 +
                                (widget.products.length - 1) * 12 >
                            constraints.maxWidth) ...[
                          Positioned(
                              left: -20,
                              child: _arrow(Icons.chevron_left, -292)),
                          Positioned(
                              right: -20,
                              child: _arrow(Icons.chevron_right, 292)),
                        ],
                      ])),
        ]));
  }

  Widget _arrow(IconData icon, double offset) => Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 2,
      child: IconButton(
          onPressed: () {
            if (controller.hasClients)
              controller.animateTo(
                  (controller.offset + offset)
                      .clamp(0.0, controller.position.maxScrollExtent),
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOut);
          },
          icon: Icon(icon, color: WebTokens.navy),
          constraints: const BoxConstraints.tightFor(width: 44, height: 44)));
}
