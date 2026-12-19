import 'package:flutter/material.dart';
import 'package:dealker_app/core/theme/web_tokens.dart';
import 'package:dealker_app/shared/widgets/web_home_viewport.dart';

class WebTrustStrip extends StatelessWidget {
  const WebTrustStrip({super.key});
  @override
  Widget build(BuildContext context) {
    final width =
        WebHomeViewport.widthOf(context) ?? MediaQuery.sizeOf(context).width;
    if (width < 700) return const SizedBox.shrink();
    final compact = width < 1000;
    const items = [
      ('shield', 'Genuine products'),
      ('scooter', 'Fast delivery'),
      ('parcel', 'Easy returns'),
      ('lock', 'Secure payments')
    ];
    Widget cell(int index) => Expanded(
            child: Container(
          decoration: BoxDecoration(
              border: Border(
                  right: BorderSide(
                      color: index % (compact ? 2 : 4) == (compact ? 1 : 3)
                          ? Colors.transparent
                          : WebTokens.border))),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Image.asset('assets/web/icons/${items[index].$1}.png',
                width: 40, height: 40),
            const SizedBox(width: 10),
            Flexible(
                child: Text(items[index].$2,
                    style: const TextStyle(
                        color: WebTokens.ink,
                        fontWeight: FontWeight.w700,
                        fontSize: 15)))
          ]),
        ));
    return Container(
        height: compact ? 144 : 84,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: WebTokens.border),
            borderRadius: BorderRadius.circular(20)),
        child: Column(children: [
          Expanded(
              child: Row(children: [
            for (var i = 0; i < (compact ? 2 : 4); i++) cell(i)
          ])),
          if (compact) Expanded(child: Row(children: [cell(2), cell(3)])),
        ]));
  }
}
