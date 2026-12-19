import 'package:flutter/material.dart';

/// Design tokens of the brand / offer promo pages (Dealkr navy + yellow).
abstract final class PromoTokens {
  static const Color navy = Color(0xFF001F5F);
  static const Color navyDark = Color(0xFF00164A);
  static const Color navyTint = Color(0xFFE8EEFB);
  static const Color navyTintBorder = Color(0xFFC9D6F2);
  static const Color yellow = Color(0xFFFFC400);
  static const Color yellowSoft = Color(0xFFFFF6D6);
  static const Color rose = Color(0xFFFF2D55);
  static const Color roseSoft = Color(0xFFFFE4EA);
  static const Color canvas = Color(0xFFF5F7FC);
  static const Color card = Colors.white;
  static const Color border = Color(0xFFE3E8F3);
  // Product photos ship on white, so wells are white too (no grey box edge).
  static const Color imageWell = Colors.white;
  static const Color ink = Color(0xFF0A1B4D);
  static const Color body = Color(0xFF4A5470);
  static const Color muted = Color(0xFF8A93AB);
  static const Color success = Color(0xFF15803D);
  static const Color successSoft = Color(0xFFE3F5E9);
  static const Color error = Color(0xFFE5232E);

  static const String display = 'PlusJakartaSans';
  static const String text = 'DMSans';

  static const double side = 16;
  static const double rCard = 18;
  static const double rBig = 24;
  static const double rChip = 12;

  static const List<BoxShadow> softShadow = <BoxShadow>[
    BoxShadow(color: Color(0x0F0A1B4D), blurRadius: 14, offset: Offset(0, 4)),
  ];

  static TextStyle h2 = const TextStyle(
    fontFamily: display,
    fontSize: 19,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.4,
    color: ink,
    height: 1.2,
  );

  static TextStyle small = const TextStyle(
    fontFamily: text,
    fontSize: 12.5,
    fontWeight: FontWeight.w500,
    color: muted,
    height: 1.35,
  );
}

/// ₹1,19,999 — Indian digit grouping.
String promoMoney(double v) {
  final String s = v.round().toString();
  if (s.length <= 3) return '₹$s';
  String rest = s.substring(0, s.length - 3);
  final List<String> groups = <String>[s.substring(s.length - 3)];
  while (rest.length > 2) {
    groups.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) groups.insert(0, rest);
  return '₹${groups.join(',')}';
}
