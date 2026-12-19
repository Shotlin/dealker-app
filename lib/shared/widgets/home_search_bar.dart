import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dealker_app/core/constants/api_constants.dart';
import 'package:dealker_app/core/theme/remote_theme_provider.dart';
import 'package:dealker_app/features/exchange/presentation/exchange_providers.dart';
import 'package:dealker_app/features/promo/promo_links.dart';
import 'package:dealker_app/shared/utils/link_tap_handler.dart';
import 'package:dealker_app/shared/widgets/app_image.dart';

import 'package:dealker_app/core/theme/remote_theme_model.dart';

const List<String> _fallbackHints = <String>['products'];

class HomeSearchBar extends StatefulWidget {
  const HomeSearchBar({
    required this.onSearchTap,
    this.onSellTap,
    this.animateHints = true,
    this.searchTheme,
    this.outerPadding,
    super.key,
  });

  final VoidCallback onSearchTap;
  final VoidCallback? onSellTap;
  final bool animateHints;
  final SearchZoneTheme? searchTheme;
  final EdgeInsetsGeometry? outerPadding;

  @override
  State<HomeSearchBar> createState() => _HomeSearchBarState();
}

class _HomeSearchBarState extends State<HomeSearchBar> {
  int _hintIndex = 0;
  Timer? _hintTimer;

  // Hints come from the selected store's theme (`searchZone.searchHints`).
  List<String> get _resolvedSearchHints {
    final List<String>? hints = widget.searchTheme?.searchHints;
    return (hints == null || hints.isEmpty) ? _fallbackHints : hints;
  }

  @override
  void initState() {
    super.initState();
    _syncHintRotation();
  }

  @override
  void didUpdateWidget(covariant HomeSearchBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animateHints != widget.animateHints) {
      _syncHintRotation();
    }
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    super.dispose();
  }

  void _syncHintRotation() {
    _hintTimer?.cancel();
    final searchHints = _resolvedSearchHints;
    if (_hintIndex >= searchHints.length) {
      _hintIndex = 0;
    }
    if (!widget.animateHints) {
      _hintTimer = null;
      return;
    }
    if (searchHints.length <= 1) {
      return;
    }

    _hintTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!mounted) {
        return;
      }
      final hints = _resolvedSearchHints;
      if (hints.isEmpty) {
        return;
      }
      setState(() {
        _hintIndex = (_hintIndex + 1) % hints.length;
      });
    });
  }

  static const double _designWidth = 914;

  // Box sizes in design px (914 wide). Dashboard tells the admin to upload at
  // 4x these (668x336 and 960x336) so the image fits edge to edge, no crop.
  static const double _sellBoxW = 167;
  static const double _promoBoxW = 240;

  Widget _imageBox(String url, double w, double h, double k) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22 * k),
      child: SizedBox(
        width: w,
        height: h,
        child: AppImage(
          imageUrl: url,
          memCacheWidth: (w * 4).round().clamp(240, 1080),
          memCacheHeight: (h * 4).round().clamp(120, 360),
          fit: BoxFit.cover,
          filterQuality: FilterQuality.high,
        ),
      ),
    );
  }

  /// Opens a chip's link (in-app path or URL); a chip without one opens search, as the old promo box did.
  void _openLink(String? link) {
    final String target = link?.trim() ?? '';
    if (target.isEmpty) {
      widget.onSearchTap();
      return;
    }
    handleLinkTap(context, target);
  }

  Widget _chipBox(PromoChip chip, double w, double h, double k) {
    final String? art = ApiConstants.resolveMediaUrl(chip.imageUrl);
    if (art != null) return _imageBox(art, w, h, k);
    return Container(
      width: w,
      height: h,
      padding: EdgeInsets.symmetric(horizontal: 22 * k),
      decoration: BoxDecoration(
        color: chip.bgColor,
        borderRadius: BorderRadius.circular(22 * k),
      ),
      alignment: Alignment.centerLeft,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            chip.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 26 * k,
              fontWeight: FontWeight.w800,
              color: chip.textColor,
              height: 1.1,
            ),
          ),
          if (chip.subtitle.isNotEmpty)
            Text(
              chip.subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 20 * k,
                fontWeight: FontWeight.w600,
                color: chip.textColor.withValues(alpha: 0.92),
                height: 1.2,
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (BuildContext context, WidgetRef ref, Widget? _) {
        final HomeLookTheme look = ref.watch(activeTabThemeProvider
            .select((RemoteTheme t) => t.sections.homeLook));
        final List<PromoChip> all = widget.searchTheme?.promoChips ??
            const <PromoChip>[];
        // Exchange offers are local: only ask (and show them) when a chip needs it, and fail closed.
        final bool needsNearby =
            all.any((PromoChip c) => c.nearbyExchangeOnly);
        final bool nearbyExchange = needsNearby &&
            (ref.watch(exchangeNearbyProvider).asData?.value ?? false);
        final List<PromoChip> visible = <PromoChip>[
          for (final PromoChip c in all)
            if (!c.nearbyExchangeOnly || nearbyExchange) c,
        ];
        return _buildRow(context, look, visible);
      },
    );
  }

  Widget _buildRow(
      BuildContext context, HomeLookTheme look, List<PromoChip> chips) {
    final double k = MediaQuery.sizeOf(context).width / _designWidth;
    final List<String> searchHints = _resolvedSearchHints;
    final String hint = searchHints[_hintIndex % searchHints.length];
    final String? promoUrl =
        ApiConstants.resolveMediaUrl(widget.searchTheme?.promoBoxImageUrl);
    final String? sellUrl =
        ApiConstants.resolveMediaUrl(widget.searchTheme?.sellBoxImageUrl);
    final double h = 84 * k;

    final Widget hintLabel = Align(
      alignment: Alignment.centerLeft,
      key: ValueKey<int>(_hintIndex),
      child: Text(
        'Search for \u201c$hint\u201d',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 27 * k,
          color: look.searchPillTextColor,
          fontWeight: FontWeight.w500,
          height: 1,
        ),
      ),
    );

    return Padding(
      padding: EdgeInsets.only(top: 14 * k, bottom: 10 * k),
      child: SizedBox(
        height: h,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: 22 * k),
          children: <Widget>[
            GestureDetector(
              onTap: widget.onSearchTap,
              child: Container(
                width: 458 * k,
                height: h,
                padding: EdgeInsets.symmetric(horizontal: 22 * k),
                decoration: BoxDecoration(
                  color: look.searchPillColor,
                  borderRadius: BorderRadius.circular(22 * k),
                  // Dark outline so the white pill never melts into the
                  // yellow (or white, once sticky) header behind it.
                  border: Border.all(
                    color: look.searchPillBorderColor,
                    width: 3.2 * k,
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    Icon(
                      Icons.search,
                      size: 44 * k,
                      color: const Color(0xFF111111),
                    ),
                    SizedBox(width: 20 * k),
                    Expanded(
                      child: widget.animateHints
                          ? AnimatedSwitcher(
                              duration: const Duration(milliseconds: 300),
                              layoutBuilder:
                                  (Widget? current, List<Widget> previous) =>
                                      SizedBox.expand(
                                child: Stack(
                                  alignment: Alignment.centerLeft,
                                  children: <Widget>[
                                    ...previous,
                                    if (current != null) current,
                                  ],
                                ),
                              ),
                              child: hintLabel,
                            )
                          : hintLabel,
                    ),
                  ],
                ),
              ),
            ),
            if (sellUrl != null) ...<Widget>[
              SizedBox(width: 16 * k),
              GestureDetector(
                onTap: widget.onSellTap,
                child: _imageBox(sellUrl, _sellBoxW * k, h, k),
              ),
            ],
            if (chips.isNotEmpty)
              for (final PromoChip chip in chips) ...<Widget>[
                SizedBox(width: 10 * k),
                GestureDetector(
                  onTap: () => _openLink(promoLinkForChip(chip.id, chip.link)),
                  child: _chipBox(chip, _promoBoxW * k, h, k),
                ),
              ]
            else if (promoUrl != null) ...<Widget>[
              SizedBox(width: 10 * k),
              GestureDetector(
                onTap: () => _openLink(widget.searchTheme?.promoBoxLink),
                child: _imageBox(promoUrl, _promoBoxW * k, h, k),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
