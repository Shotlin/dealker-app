import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:dealker_app/core/theme/web_tokens.dart';

String webDisplayTitle(String value) {
  final text = value.trim();
  if (text.isEmpty || text != text.toUpperCase()) return text;
  final lower = text.toLowerCase();
  return lower[0].toUpperCase() + lower.substring(1);
}

class WebSectionHeader extends StatelessWidget {
  const WebSectionHeader({required this.title, this.route, super.key});
  final String title;
  final String? route;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Row(children: [
          Expanded(
              child: Text(webDisplayTitle(title),
                  style: const TextStyle(
                      fontFamily: WebTokens.headingFont,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: WebTokens.navy))),
          if (route != null)
            TextButton(
                onPressed: () => context.push(route!),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Text('View all',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: WebTokens.navy)),
                  Icon(Icons.chevron_right, size: 18, color: WebTokens.navy),
                ])),
        ]),
      );
}
