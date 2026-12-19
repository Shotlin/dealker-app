import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'package:dealker_app/core/constants/api_constants.dart';
import 'package:dealker_app/core/theme/promo_tokens.dart';
import 'package:dealker_app/features/promo/domain/promo_page.dart';
import 'package:dealker_app/shared/widgets/app_image.dart';

/// Height of the hero for a given screen width (art is 1100×724).
/// [topInset] is the space kept free for the status bar + back button.
/// A page without banner art drops the art's space instead of leaving a gap.
double promoHeroHeight(double width, double topInset, {bool hasArt = true}) =>
    topInset + 4 + 176 + (hasArt ? width * 0.62 : 0) + 64;

/// Campaign banner: navy gradient, a slow yellow glow breathing behind the
/// devices, the art floating a few pixels, a shine sweeping across the art and
/// the offer line, plus a live "ends in" timer and a CTA.
class PromoHero extends StatefulWidget {
  const PromoHero({
    required this.block,
    required this.onCta,
    required this.topInset,
    this.collapse = 0,
    super.key,
  });

  final HeroBlock block;
  final void Function(String target) onCta;

  /// Space at the top left for the status bar and the floating back button.
  final double topInset;

  /// 0 = fully open, 1 = collapsed under the app bar (fades content out).
  final double collapse;

  @override
  State<PromoHero> createState() => _PromoHeroState();
}

class _PromoHeroState extends State<PromoHero>
    with SingleTickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still) {
      _loop.stop();
      _loop.value = 0.3;
    } else if (!_loop.isAnimating) {
      _loop.repeat();
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final HeroBlock b = widget.block;
    final double w = MediaQuery.sizeOf(context).width;
    final double top = widget.topInset;
    final double artH = w * 0.62;
    final double fade = (1 - widget.collapse * 1.6).clamp(0.0, 1.0);

    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: b.gradient,
            ),
          ),
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: <Widget>[
              // Breathing glow behind the art.
              AnimatedBuilder(
                animation: _loop,
                builder: (BuildContext context, _) {
                  final double t = math.sin(_loop.value * 2 * math.pi);
                  return Positioned(
                    left: w * 0.08,
                    right: w * 0.08,
                    top: top + 150,
                    height: artH + 20,
                    child: Opacity(
                      opacity: 0.32 + 0.12 * t,
                      child: Transform.scale(
                        scale: 1 + 0.05 * t,
                        child: const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: RadialGradient(
                              colors: <Color>[
                                Color(0xAAFFC400),
                                Color(0x33FF2D55),
                                Color(0x00011652),
                              ],
                              stops: <double>[0, 0.45, 1],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
              // Floating art with a shine sweep, edges melted into the gradient.
              Positioned(
                left: 0,
                right: 0,
                top: top + 168,
                height: artH,
                child: AnimatedBuilder(
                  animation: _loop,
                  builder: (BuildContext context, Widget? child) {
                    final double dy =
                        b.float ? math.sin(_loop.value * 2 * math.pi) * 5 : 0;
                    return Transform.translate(
                      offset: Offset(0, dy),
                      child: child,
                    );
                  },
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      ShaderMask(
                        blendMode: BlendMode.dstIn,
                        shaderCallback: (Rect r) => const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: <Color>[
                            Color(0x00000000),
                            Color(0xFF000000),
                            Color(0xFF000000),
                            Color(0x00000000),
                          ],
                          stops: <double>[0, 0.14, 0.82, 1],
                        ).createShader(r),
                        // Shine sits inside the mask so it fades with the art.
                        child: Stack(
                          fit: StackFit.expand,
                          children: <Widget>[
                            _HeroArt(url: b.imageUrl),
                            if (b.shine) _ShineSweep(animation: _loop),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Copy.
              Positioned(
                left: PromoTokens.side + 4,
                right: PromoTokens.side + 4,
                top: top + 4,
                child: Opacity(
                  opacity: fade,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      if (b.eyebrow != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: PromoTokens.yellow,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            b.eyebrow!,
                            style: const TextStyle(
                              fontFamily: PromoTokens.display,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.4,
                              color: PromoTokens.navy,
                              height: 1,
                            ),
                          ),
                        ),
                      const SizedBox(height: 12),
                      Text(
                        b.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: PromoTokens.display,
                          fontSize: 44,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.6,
                          color: Colors.white,
                          height: 1.02,
                        ),
                      ),
                      if (b.highlight != null)
                        _ShimmerText(
                          text: b.highlight!,
                          animation: _loop,
                          style: const TextStyle(
                            fontFamily: PromoTokens.display,
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -1,
                            height: 1.15,
                          ),
                        ),
                      if (b.subtitle != null) ...<Widget>[
                        const SizedBox(height: 8),
                        Text(
                          b.subtitle!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: PromoTokens.text,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            color: Colors.white.withValues(alpha: 0.78),
                            height: 1.4,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              // Timer + CTA.
              Positioned(
                left: PromoTokens.side,
                right: PromoTokens.side,
                bottom: 18,
                child: Row(
                  children: <Widget>[
                    if (b.endsAt != null)
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: PromoCountdown(endsAt: b.endsAt!, dark: true),
                        ),
                      )
                    else
                      const Spacer(),
                    if (b.ctaLabel != null) ...<Widget>[
                      const SizedBox(width: 10),
                      _CtaButton(
                        label: b.ctaLabel!,
                        onTap: () => widget.onCta(b.ctaTarget ?? ''),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroArt extends StatelessWidget {
  const _HeroArt({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final String? u = url;
    if (u == null) return const SizedBox.shrink();
    if (u.startsWith('asset:')) {
      return Image.asset(u.substring(6),
          fit: BoxFit.cover, filterQuality: FilterQuality.high);
    }
    final String? resolved = ApiConstants.resolveMediaUrl(u);
    if (resolved == null) return const SizedBox.shrink();
    return AppImage(
      imageUrl: resolved,
      memCacheWidth: 1200,
      memCacheHeight: 800,
      fit: BoxFit.cover,
      placeholder: const SizedBox.shrink(),
    );
  }
}

/// A soft diagonal light band crossing the art once per loop (first 40%).
class _ShineSweep extends StatelessWidget {
  const _ShineSweep({required this.animation});

  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: animation,
        builder: (BuildContext context, _) {
          final double p = (animation.value / 0.4).clamp(0.0, 1.0);
          if (p <= 0 || p >= 1) return const SizedBox.shrink();
          final double x = -1.6 + 3.2 * Curves.easeInOut.transform(p);
          return DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment(x - 0.5, -1),
                end: Alignment(x + 0.5, 1),
                colors: const <Color>[
                  Color(0x00FFFFFF),
                  Color(0x2EFFFFFF),
                  Color(0x00FFFFFF),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Yellow offer line with a light glint travelling across it.
class _ShimmerText extends StatelessWidget {
  const _ShimmerText({
    required this.text,
    required this.style,
    required this.animation,
  });

  final String text;
  final TextStyle style;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (BuildContext context, Widget? child) {
        final double p = ((animation.value - 0.45) / 0.35).clamp(0.0, 1.0);
        final double x = -1.5 + 3 * p;
        return ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (Rect r) => LinearGradient(
            begin: Alignment(x - 0.35, 0),
            end: Alignment(x + 0.35, 0),
            colors: const <Color>[
              PromoTokens.yellow,
              Color(0xFFFFF4C2),
              PromoTokens.yellow,
            ],
            tileMode: TileMode.clamp,
          ).createShader(r),
          child: child,
        );
      },
      child: Text(text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style.copyWith(color: Colors.white)),
    );
  }
}

class _CtaButton extends StatelessWidget {
  const _CtaButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(label,
                  style: const TextStyle(
                    fontFamily: PromoTokens.display,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: PromoTokens.navy,
                    height: 1,
                  )),
              const SizedBox(width: 6),
              const Icon(Icons.arrow_downward_rounded,
                  size: 17, color: PromoTokens.navy),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Ends in 12d 04:12:33". Driven by a [Ticker] (no Timer), rebuilding only
/// when the shown second changes. Shows "Offer ended" once past [endsAt].
class PromoCountdown extends StatefulWidget {
  const PromoCountdown({
    required this.endsAt,
    this.dark = false,
    this.label = 'Ends in',
    this.compact = false,
    super.key,
  });

  final DateTime endsAt;
  final bool dark;
  final String label;
  final bool compact;

  @override
  State<PromoCountdown> createState() => _PromoCountdownState();
}

class _PromoCountdownState extends State<PromoCountdown>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _left = Duration.zero;

  @override
  void initState() {
    super.initState();
    _left = _remaining();
    _ticker = createTicker((_) {
      final Duration next = _remaining();
      if (next.inSeconds != _left.inSeconds) setState(() => _left = next);
      if (next == Duration.zero) _ticker.stop();
    });
    if (_left > Duration.zero) _ticker.start();
  }

  Duration _remaining() {
    final Duration d = widget.endsAt.difference(DateTime.now());
    return d.isNegative ? Duration.zero : d;
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool dark = widget.dark;
    final Color fg = dark ? Colors.white : PromoTokens.rose;
    if (_left == Duration.zero) {
      return Text('Offer ended',
          style: TextStyle(
              fontFamily: PromoTokens.display,
              fontWeight: FontWeight.w700,
              color: fg.withValues(alpha: 0.8)));
    }
    String two(int n) => n.toString().padLeft(2, '0');
    final int days = _left.inDays;
    final List<String> parts = <String>[
      if (days > 0) '${days}d',
      two(_left.inHours % 24),
      two(_left.inMinutes % 60),
      two(_left.inSeconds % 60),
    ];

    Widget cell(String s) => Container(
          constraints: BoxConstraints(minWidth: widget.compact ? 22 : 30),
          padding: EdgeInsets.symmetric(
              horizontal: widget.compact ? 4 : 5,
              vertical: widget.compact ? 3 : 5),
          decoration: BoxDecoration(
            color: dark
                ? Colors.white.withValues(alpha: 0.14)
                : PromoTokens.roseSoft,
            borderRadius: BorderRadius.circular(7),
          ),
          child: Text(
            s,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: PromoTokens.display,
              fontSize: widget.compact ? 11.5 : 14,
              fontWeight: FontWeight.w800,
              color: fg,
              height: 1.1,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(Icons.timer_outlined, size: widget.compact ? 14 : 16, color: fg),
        const SizedBox(width: 5),
        if (!widget.compact) ...<Widget>[
          Text(widget.label,
              style: TextStyle(
                fontFamily: PromoTokens.text,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: fg.withValues(alpha: 0.85),
              )),
          const SizedBox(width: 6),
        ],
        for (int i = 0; i < parts.length; i++) ...<Widget>[
          if (i > 0)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Text(i == 1 && days > 0 ? ' ' : ':',
                  style: TextStyle(
                      color: fg, fontWeight: FontWeight.w800, fontSize: 12)),
            ),
          cell(parts[i]),
        ],
      ],
    );
  }
}
