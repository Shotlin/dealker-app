import 'package:flutter/material.dart';

/// A card that quietly asks to be noticed: a navy-to-yellow gradient edge, a soft yellow glow that
/// breathes, a tiny "Recommended" tag and a 3D icon that gently pulses.
///
/// Used for the optional "Full phone check" row, which people used to scroll past even though it
/// gets them better quotes. The animation stops when the answer is in ([highlight] false) and when
/// the phone asks for reduced motion.
class AttentionCard extends StatefulWidget {
  const AttentionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.titleStyle,
    required this.subtitleStyle,
    this.highlight = true,
    this.tag = 'Recommended',
    this.iconSize = 62,
    this.radius = 16,
    this.onTap,
    super.key,
  });

  /// The 3D icon (an `Image` asset widget).
  final Widget icon;
  final String title;
  final String subtitle;
  final TextStyle titleStyle;
  final TextStyle subtitleStyle;

  /// False once the customer has answered: a calm card, no glow, no tag.
  final bool highlight;
  final String tag;
  final double iconSize;
  final double radius;
  final VoidCallback? onTap;

  @override
  State<AttentionCard> createState() => _AttentionCardState();
}

class _AttentionCardState extends State<AttentionCard>
    with SingleTickerProviderStateMixin {
  static const Color _navy = Color(0xFF001F5F);
  static const Color _gold = Color(0xFFFFC400);

  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1700),
  );

  bool get _animate =>
      widget.highlight && !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant AttentionCard old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (_animate) {
      if (!_c.isAnimating) _c.repeat(reverse: true);
    } else {
      _c.stop();
      _c.value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final BorderRadius outer = BorderRadius.circular(widget.radius + 2);
    final BorderRadius inner = BorderRadius.circular(widget.radius);
    return Semantics(
      button: true,
      label: widget.title,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedBuilder(
          animation: _c,
          builder: (BuildContext context, Widget? child) {
            final double t = Curves.easeInOut.transform(_c.value);
            final bool on = widget.highlight;
            return Stack(
              clipBehavior: Clip.none,
              children: <Widget>[
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(on ? 2 : 1),
                  decoration: BoxDecoration(
                    borderRadius: outer,
                    gradient: on
                        ? const LinearGradient(
                            colors: <Color>[_navy, _gold],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          )
                        : null,
                    color: on ? null : const Color(0xFFE3E8F3),
                    boxShadow: on
                        ? <BoxShadow>[
                            BoxShadow(
                              color: _gold.withValues(alpha: 0.20 + 0.32 * t),
                              blurRadius: 10 + 14 * t,
                              spreadRadius: 0.5 + 1.5 * t,
                            ),
                          ]
                        : const <BoxShadow>[
                            BoxShadow(
                              color: Color(0x0D000000),
                              blurRadius: 12,
                              offset: Offset(0, 4),
                            ),
                          ],
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: inner,
                      gradient: on
                          ? const LinearGradient(
                              colors: <Color>[Color(0xFFFFFBEA), Colors.white],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            )
                          : null,
                      color: on ? null : Colors.white,
                    ),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(12, on ? 16 : 12, 12, 12),
                      child: child,
                    ),
                  ),
                ),
                if (on)
                  Positioned(
                    top: -9,
                    right: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: _navy,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: _gold, width: 1.5),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Icon(Icons.star_rounded,
                              size: 12, color: _gold),
                          const SizedBox(width: 4),
                          Text(
                            widget.tag,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
          child: Row(
            children: <Widget>[
              AnimatedBuilder(
                animation: _c,
                builder: (BuildContext context, Widget? icon) => Transform.scale(
                  scale: widget.highlight ? 1 + 0.07 * Curves.easeInOut.transform(_c.value) : 1,
                  child: icon,
                ),
                child: SizedBox(
                  width: widget.iconSize,
                  height: widget.iconSize,
                  child: widget.icon,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(widget.title, style: widget.titleStyle),
                    const SizedBox(height: 2),
                    Text(widget.subtitle, style: widget.subtitleStyle),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.highlight ? _gold : const Color(0xFFF4F5FA),
                ),
                child: const Icon(Icons.chevron_right_rounded,
                    size: 22, color: _navy),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
