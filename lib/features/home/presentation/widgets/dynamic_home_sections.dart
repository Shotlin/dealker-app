import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dealker_app/core/theme/remote_theme_model.dart';
import 'package:dealker_app/core/theme/remote_theme_provider.dart';
import 'package:dealker_app/core/theme/section_manifest_model.dart';
import 'package:dealker_app/core/theme/section_manifest_provider.dart';
import 'package:dealker_app/features/home/presentation/widgets/section_registry.dart';
import 'package:dealker_app/features/home/presentation/widgets/shops_nearby_section.dart';
import 'package:dealker_app/shared/widgets/web_home_viewport.dart';
import 'package:dealker_app/shared/widgets/web_trust_strip.dart';
import 'package:dealker_app/shared/widgets/web_service_tiles.dart';
import 'package:dealker_app/shared/widgets/web_quad_cards.dart';
import 'package:dealker_app/shared/widgets/web_manifest_sections.dart';

class DynamicHomeSections extends ConsumerWidget {
  const DynamicHomeSections({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Use .select() to avoid rebuilding the full list on unrelated theme changes.
    final int sectionCount = ref.watch(
      activeSectionManifestProvider.select((m) => m.sections.length),
    );

    final List<SectionManifestEntry> sections = ref.watch(
      activeSectionManifestProvider.select((m) => m.sections),
    );

    final bool addShops = ref.watch(activeTabKeyProvider) == 'all' &&
        !sections.any(
            (entry) => entry.type == SectionType.shopsNearby && entry.visible);
    final wide = WebHomeViewport.widthOf(context) != null;
    final heroIndex = sections.indexWhere(
        (entry) => entry.visible && entry.type == SectionType.promoCarousel);
    if (wide) {
      final slots = <Widget>[];
      Widget section(SectionManifestEntry entry, {bool afterHeader = false}) =>
          _DynamicSectionSlot(
              key: ValueKey<String>('${entry.type}_${entry.id}'),
              entry: entry,
              afterHeader: afterHeader);
      if (heroIndex >= 0) slots.add(section(sections[heroIndex]));
      slots.add(const Padding(
          padding: EdgeInsets.only(top: 24), child: WebTrustStrip()));
      slots.add(const Padding(
          padding: EdgeInsets.only(top: 24), child: WebServiceTiles()));
      final hasOffer =
          sections.any((e) => e.visible && e.type == SectionType.bankOffers);
      final hasHub =
          sections.any((e) => e.visible && e.type == SectionType.categoryHub);
      var insertedQuad = false;
      void addQuad() {
        slots.add(const Padding(
            padding: EdgeInsets.only(top: 24), child: WebQuadCards()));
        insertedQuad = true;
      }

      if (!hasOffer && !hasHub) addQuad();
      if (addShops)
        slots.add(const Padding(
            padding: EdgeInsets.only(top: 24),
            child: ShopsNearbySection(config: kShopsNearbyDefaults)));
      var afterHeader = false;
      for (var i = 0; i < sections.length; i++) {
        if (i == heroIndex) continue;
        final entry = sections[i];
        if (!entry.visible || entry.type == SectionType.spacer) continue;
        if (entry.type == SectionType.customBanner ||
            entry.type == SectionType.animatedBanner) {
          final banners = <SectionManifestEntry>[];
          var j = i;
          while (j < sections.length) {
            final next = sections[j];
            if (!next.visible || next.type == SectionType.spacer) {
              j++;
              continue;
            }
            if (next.type != SectionType.customBanner &&
                next.type != SectionType.animatedBanner) break;
            if (next.imageUrl != null) banners.add(next);
            j++;
          }
          i = j - 1;
          for (var b = 0; b < banners.length;) {
            final pair = MediaQuery.sizeOf(context).width >= 900 &&
                b + 1 < banners.length;
            final first = banners[b++];
            final second = pair ? banners[b++] : null;
            Widget image(SectionManifestEntry e, double maxHeight) =>
                WebManifestImage(
                    url: e.imageUrl!,
                    link: e.config['link_url']?.toString(),
                    maxHeight: maxHeight);
            slots.add(Padding(
                padding: const EdgeInsets.only(top: 24),
                child: second == null
                    ? image(first, 360)
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                            Expanded(child: image(first, double.infinity)),
                            const SizedBox(width: 16),
                            Expanded(child: image(second, double.infinity)),
                          ])));
          }
          afterHeader = false;
          continue;
        }
        slots.add(section(entry, afterHeader: afterHeader));
        afterHeader = entry.type == SectionType.textHeader;
        if (!hasHub &&
            !insertedQuad &&
            entry.visible &&
            entry.type == SectionType.bankOffers) addQuad();
      }
      return SliverList(delegate: SliverChildListDelegate(slots));
    }
    final count = sectionCount + (addShops ? 1 : 0);
    if (count == 0) return const SliverToBoxAdapter(child: SizedBox.shrink());
    return SliverList(
        delegate: SliverChildBuilderDelegate((context, index) {
      if (addShops && index == 0)
        return const ShopsNearbySection(config: kShopsNearbyDefaults);
      final entry = sections[index - (addShops ? 1 : 0)];
      return _DynamicSectionSlot(
          key: ValueKey<String>('${entry.type}_${entry.id}'), entry: entry);
    }, childCount: count));
  }
}

class _DynamicSectionSlot extends ConsumerWidget {
  const _DynamicSectionSlot(
      {required this.entry, this.afterHeader = false, super.key});

  final SectionManifestEntry entry;
  final bool afterHeader;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!entry.visible) {
      return const SizedBox.shrink();
    }

    final builder = sectionRegistry[entry.type];
    if (builder == null) {
      return const SizedBox.shrink();
    }

    // Each section slot reads theme on its own — this means only THIS slot
    // rebuilds when the theme changes, not all siblings.
    final RemoteTheme theme = ref.watch(activeTabThemeProvider);

    final wide = WebHomeViewport.widthOf(context) != null;
    if (wide && entry.type == SectionType.feeStrip) {
      return const SizedBox.shrink();
    }
    final content = RepaintBoundary(
        child: wide
            ? buildWebNormalizedSection(entry, theme, ref) ??
                builder(entry, theme, ref)
            : builder(entry, theme, ref));
    if (!wide) return content;
    return Padding(
        padding: EdgeInsets.only(top: afterHeader ? 0 : 24), child: content);
  }
}
