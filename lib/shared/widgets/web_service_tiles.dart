import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dealker_app/core/theme/web_tokens.dart';
import 'package:dealker_app/features/auth/presentation/providers/auth_gate_controller.dart';
import 'package:dealker_app/shared/widgets/web_home_viewport.dart';

class WebServiceTiles extends ConsumerWidget {
  const WebServiceTiles({super.key, this.onNavigate});
  final ValueChanged<String>? onNavigate;

  static const services = <(String, String, String)>[
    ('Sell your phone', '/sell', 'sell'),
    ('Repair', '/repair', 'repair'),
    ('Exchange', '/exchange', 'exchange'),
    ('Auctions', '/auctions', 'auction'),
    ('Shops', '/shops', 'shop'),
    ('Wallet', '/profile/wallet', 'wallet'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final width =
        WebHomeViewport.widthOf(context) ?? MediaQuery.sizeOf(context).width;
    if (width < 700) return const SizedBox.shrink();
    return LayoutBuilder(builder: (context, constraints) {
      final columns = width < 1000 ? 3 : 6;
      final itemWidth = (constraints.maxWidth - (columns - 1) * 16) / columns;
      return Wrap(spacing: 16, runSpacing: 16, children: [
        for (final service in services)
          SizedBox(
              width: itemWidth,
              height: 112,
              child: _ServiceTile(
                label: service.$1,
                asset: service.$3,
                onTap: () async {
                  if (onNavigate != null) {
                    onNavigate!(service.$2);
                    return;
                  }
                  if (service.$2 == '/profile/wallet') {
                    final allowed = await ref
                        .read(authGateControllerProvider)
                        .protectRoute(context,
                            route: service.$2,
                            title: 'Log in to access your wallet',
                            message: 'Please log in to access your wallet.');
                    if (!allowed || !context.mounted) return;
                  }
                  if (context.mounted) context.push(service.$2);
                },
              )),
      ]);
    });
  }
}

class _ServiceTile extends StatefulWidget {
  const _ServiceTile(
      {required this.label, required this.asset, required this.onTap});
  final String label, asset;
  final VoidCallback onTap;
  @override
  State<_ServiceTile> createState() => _ServiceTileState();
}

class _ServiceTileState extends State<_ServiceTile> {
  bool hovered = false;
  @override
  Widget build(BuildContext context) => MouseRegion(
      onEnter: (_) => setState(() => hovered = true),
      onExit: (_) => setState(() => hovered = false),
      child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          transform: Matrix4.translationValues(0, hovered ? -3 : 0, 0),
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: hovered ? WebTokens.navyTintBorder : WebTokens.border),
              boxShadow: hovered ? WebTokens.softShadow : null),
          child: Material(
              color: Colors.transparent,
              child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: widget.onTap,
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Image.asset('assets/web/service/${widget.asset}.png',
                            width: 52, height: 52, fit: BoxFit.contain),
                        const SizedBox(height: 6),
                        Text(widget.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: WebTokens.ink,
                                fontSize: 15,
                                fontWeight: FontWeight.w800)),
                      ])))));
}
