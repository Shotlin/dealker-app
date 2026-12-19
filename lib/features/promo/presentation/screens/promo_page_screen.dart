import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:dealker_app/core/theme/promo_tokens.dart';
import 'package:dealker_app/features/promo/data/promo_products.dart';
import 'package:dealker_app/features/promo/data/promo_samples.dart';
import 'package:dealker_app/features/promo/domain/promo_page.dart';
import 'package:dealker_app/features/promo/presentation/widgets/promo_blocks.dart';
import 'package:dealker_app/features/promo/presentation/widgets/promo_hero.dart';
import 'package:dealker_app/shared/utils/link_tap_handler.dart';

/// `/promo/:slug` — a brand / offer landing page rendered from [PromoPage]
/// blocks. A first `hero` block becomes the collapsing header.
class PromoPageScreen extends ConsumerWidget {
  const PromoPageScreen({required this.slug, super.key});

  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<PromoPage?> async = ref.watch(promoPageProvider(slug));
    if (!async.hasValue && !async.hasError) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final PromoPage? page = async.value;
    if (page == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Text('This offer has ended', style: PromoTokens.h2),
        ),
      );
    }
    return PromoPageView(page: page);
  }
}

/// The page body, separate from the route so tests and the future dashboard
/// phone preview can render any [PromoPage] directly.
class PromoPageView extends ConsumerStatefulWidget {
  const PromoPageView({required this.page, super.key});

  final PromoPage page;

  @override
  ConsumerState<PromoPageView> createState() => _PromoPageViewState();
}

class _PromoPageViewState extends ConsumerState<PromoPageView> {
  final ScrollController _scroll = ScrollController();
  final Map<String, GlobalKey> _anchors = <String, GlobalKey>{};

  GlobalKey _anchorFor(String id) =>
      _anchors.putIfAbsent(id, () => GlobalKey(debugLabel: 'promo-$id'));

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _open(String target) async {
    if (target.startsWith('#')) {
      final String id = target.substring(1);
      // Slivers far below are not built yet: step down until the anchor exists.
      for (int i = 0; i < 12 && _anchors[id]?.currentContext == null; i++) {
        if (!_scroll.hasClients) return;
        final ScrollPosition pos = _scroll.position;
        if (pos.pixels >= pos.maxScrollExtent) break;
        _scroll.jumpTo(
            (pos.pixels + pos.viewportDimension).clamp(0, pos.maxScrollExtent));
        await WidgetsBinding.instance.endOfFrame;
        if (!mounted) return;
      }
      final RenderObject? ro = _anchors[id]?.currentContext?.findRenderObject();
      if (ro == null || !mounted) return;
      final double bar = MediaQuery.paddingOf(context).top + kToolbarHeight;
      final double to =
          RenderAbstractViewport.of(ro).getOffsetToReveal(ro, 0).offset - bar;
      await _scroll.animateTo(
        to.clamp(0, _scroll.position.maxScrollExtent),
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeInOutCubic,
      );
      return;
    }
    if (target.isNotEmpty) await handleLinkTap(context, target);
  }

  Future<void> _refresh() async {
    final Set<PromoSource> sources = <PromoSource>{
      for (final PromoBlock b in widget.page.blocks)
        if (b is RailBlock)
          b.source
        else if (b is GridBlock)
          b.source
        else if (b is HeroDealBlock)
          b.source,
    };
    for (final PromoSource s in sources) {
      ref.invalidate(promoSourceProvider(s));
    }
    ref.invalidate(promoPageProvider(widget.page.slug));
    await Future.wait(<Future<void>>[
      for (final PromoSource s in sources)
        ref.read(promoSourceProvider(s).future).then((_) {}, onError: (_) {}),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final PromoPage page = widget.page;
    final List<PromoBlock> blocks = page.blocks;
    final HeroBlock? hero = blocks.isNotEmpty && blocks.first is HeroBlock
        ? blocks.first as HeroBlock
        : null;
    final double w = MediaQuery.sizeOf(context).width;
    final double topPad = MediaQuery.paddingOf(context).top;
    final double barH = topPad + kToolbarHeight;

    return Scaffold(
      backgroundColor: PromoTokens.canvas,
      body: RefreshIndicator(
        color: PromoTokens.navy,
        edgeOffset: barH,
        onRefresh: _refresh,
        child: CustomScrollView(
          controller: _scroll,
          slivers: <Widget>[
            if (hero != null)
              SliverAppBar(
                pinned: true,
                automaticallyImplyLeading: false,
                backgroundColor: PromoTokens.canvas,
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                expandedHeight:
                    promoHeroHeight(w, barH, hasArt: hero.imageUrl != null) -
                        topPad,
                flexibleSpace: LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints c) {
                    final double maxH = promoHeroHeight(w, barH,
                        hasArt: hero.imageUrl != null);
                    final double t =
                        ((maxH - c.maxHeight) / (maxH - barH)).clamp(0.0, 1.0);
                    final bool solid = t > 0.9;
                    return AnnotatedRegion<SystemUiOverlayStyle>(
                      value: solid
                          ? SystemUiOverlayStyle.dark
                          : SystemUiOverlayStyle.light,
                      child: Stack(
                        fit: StackFit.expand,
                        children: <Widget>[
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            height: maxH,
                            child: PromoHero(
                              block: hero,
                              onCta: _open,
                              topInset: barH,
                              collapse: t,
                            ),
                          ),
                          // Solid bar fading in as the hero collapses.
                          Positioned(
                            left: 0,
                            right: 0,
                            top: 0,
                            height: barH,
                            child: IgnorePointer(
                              child: Opacity(
                                opacity: ((t - 0.8) / 0.2).clamp(0.0, 1.0),
                                child: Container(
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    border: Border(
                                        bottom: BorderSide(
                                            color: PromoTokens.border)),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            left: 8,
                            right: 16,
                            top: topPad,
                            height: kToolbarHeight,
                            child: Row(
                              children: <Widget>[
                                _BackButton(light: !solid),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Opacity(
                                    opacity:
                                        ((t - 0.85) / 0.15).clamp(0.0, 1.0),
                                    child: Text(
                                      page.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          PromoTokens.h2.copyWith(fontSize: 18),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              )
            else
              SliverAppBar(
                pinned: true,
                backgroundColor: Colors.white,
                surfaceTintColor: Colors.transparent,
                title: Text(page.title,
                    style: PromoTokens.h2.copyWith(fontSize: 18)),
              ),
            for (final PromoBlock b in hero == null ? blocks : blocks.skip(1))
              buildPromoBlock(b, onLink: _open, anchorFor: _anchorFor),
            SliverToBoxAdapter(
              child:
                  SizedBox(height: 24 + MediaQuery.paddingOf(context).bottom),
            ),
          ],
        ),
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton({required this.light});

  final bool light;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: light ? Colors.white.withValues(alpha: 0.16) : Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/');
          }
        },
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(
            Icons.arrow_back_rounded,
            color: light ? Colors.white : PromoTokens.ink,
          ),
        ),
      ),
    );
  }
}
