import 'package:flutter/material.dart';

import 'package:dealker_app/core/theme/app_colors.dart';

/// Design tokens for the wide browser storefront only. Native phone screens
/// keep using [AppColors] and their own dimensions, so nothing here may be
/// read from mobile widgets.
class WebTokens {
  WebTokens._();

  static const Color navy = AppColors.brandNavy;
  static const Color ink = Color(0xFF0A1B4D);
  static const Color body = Color(0xFF4A5578);
  static const Color muted = Color(0xFF8A93AB);
  static const Color yellow = AppColors.brandYellow;
  static const Color canvas = Color(0xFFF5F7FC);
  static const Color surface = Colors.white;
  static const Color border = Color(0xFFE3E8F3);
  static const Color dotInactive = Color(0xFFD5DBEA);
  static const Color railSeparator = Color(0xFFE3E8F3);
  static const Color navyTint = Color(0xFFE8EEFB);
  static const Color navyTintBorder = Color(0xFFC9D6F2);
  static const Color dealTint = Color(0xFFFFF8E1);
  static const Color success = Color(0xFF15803D);
  static const Color successTint = Color(0xFFE7F6EC);
  static const Color error = Color(0xFFE5232E);
  static const Color errorTint = Color(0xFFFDECEC);
  static const Color rose = AppColors.brandRose;

  /// One content column for every storefront section.
  static const double maxContent = 1280;

  /// Side gutter that keeps content aligned with the header and footer.
  static double gutter(double viewportWidth) =>
      viewportWidth >= 1000 ? 32 : 20;

  static const double radiusCard = 20;
  static const double radiusControl = 14;

  static const String headingFont = 'PlusJakartaSans';
  static const String bodyFont = 'DMSans';

  static const List<BoxShadow> softShadow = <BoxShadow>[
    BoxShadow(color: Color(0x0F001F5F), blurRadius: 16, offset: Offset(0, 4)),
  ];
}
