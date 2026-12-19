import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shimmer/shimmer.dart';

/// Pure-white shimmer placeholder for the whole Home page (header, search, tabs, hero, categories, products).
/// Shown while the home layout is still loading, so the first frame is a calm modern skeleton instead of
/// a coloured header with a spinner.
class HomeSkeletonPage extends StatelessWidget {
  const HomeSkeletonPage({super.key});

  static const Color _base = Color(0xFFF0F2F6);
  static const Color _hi = Color(0xFFFFFFFF);

  Widget _box(double? w, double h, {double r = 12, bool circle = false}) =>
      Container(
        width: w,
        height: h,
        decoration: BoxDecoration(
          color: _base,
          shape: circle ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: circle ? null : BorderRadius.circular(r),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final double width = MediaQuery.sizeOf(context).width;
    final double top = MediaQuery.paddingOf(context).top;
    final double card = (width - 16 * 2 - 10) / 2;
    return AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
        ),
        child: ColoredBox(
          color: Colors.white,
          child: Shimmer.fromColors(
            baseColor: _base,
            highlightColor: _hi,
            period: const Duration(milliseconds: 1300),
            child: ListView(
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.only(top: top + 12, bottom: 120),
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(children: <Widget>[
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            _box(110, 12),
                            const SizedBox(height: 8),
                            _box(width * 0.55, 16),
                          ]),
                    ),
                    _box(42, 42, circle: true),
                  ]),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(children: <Widget>[
                    Expanded(flex: 7, child: _box(null, 48, r: 24)),
                    const SizedBox(width: 10),
                    Expanded(flex: 3, child: _box(null, 48, r: 16)),
                  ]),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: <Widget>[
                      for (int i = 0; i < 5; i++) ...<Widget>[
                        _box(78, 36, r: 18),
                        const SizedBox(width: 10)
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _box(null, 168, r: 22)),
                const SizedBox(height: 22),
                SizedBox(
                  height: 92,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: <Widget>[
                      for (int i = 0; i < 5; i++)
                        Padding(
                          padding: const EdgeInsets.only(right: 16),
                          child: Column(children: <Widget>[
                            _box(60, 60, circle: true),
                            const SizedBox(height: 8),
                            _box(50, 10, r: 5),
                          ]),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _box(150, 18, r: 9)),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(children: <Widget>[
                    _productCard(card),
                    const SizedBox(width: 10),
                    _productCard(card),
                  ]),
                ),
              ],
            ),
          ),
        ));
  }

  Widget _productCard(double w) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
        _box(w, w * 0.95, r: 18),
        const SizedBox(height: 10),
        _box(w * 0.8, 12, r: 6),
        const SizedBox(height: 7),
        _box(w * 0.5, 12, r: 6),
      ]);
}
