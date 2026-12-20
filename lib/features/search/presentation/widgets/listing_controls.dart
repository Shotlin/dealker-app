import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import 'package:dealker_app/core/theme/app_colors.dart';
import 'package:dealker_app/core/theme/search_tokens.dart';
import 'package:dealker_app/core/utils/extensions/double_extensions.dart';
import 'package:dealker_app/features/products/domain/entities/product_entity.dart';
import 'package:dealker_app/features/products/presentation/providers/product_list_provider.dart';
import 'package:dealker_app/features/search/domain/search_filters.dart';
import 'package:dealker_app/features/search/presentation/widgets/search_sheets.dart';

const String _font = 'PlusJakartaSans';

/// The sort and filters picked on a product listing.
@immutable
class ListingSelection {
  const ListingSelection({
    this.sort = SearchSort.relevance,
    this.filters = const SearchFilters(),
  });

  /// [SearchSort.relevance] is the server's own order ("Recommended").
  final SearchSort sort;
  final SearchFilters filters;

  bool get isDefault => filters.isDefault && sort == SearchSort.relevance;

  List<ProductEntity> apply(List<ProductEntity> all) =>
      applySearch(all, filters, sort);

  ListingSelection withFilters(SearchFilters f) =>
      ListingSelection(sort: sort, filters: f);

  ListingSelection withSort(SearchSort s) =>
      ListingSelection(sort: s, filters: filters);

  /// Same sort, no filters (used when the category changes).
  ListingSelection get withoutFilters => ListingSelection(sort: sort);
}

/// One removable chip per applied value.
List<({String label, SearchFilters without})> appliedFilterChips(
  SearchFilters f,
) {
  Set<String> drop(Set<String> set, String v) =>
      <String>{...set.where((String x) => x != v)};
  final double? lo = f.minPrice;
  final double? hi = f.maxPrice;
  String money(double v) => v.round().toInrCurrency;
  return <({String label, SearchFilters without})>[
    for (final String b in f.brands)
      (label: b, without: f.copyWith(brands: drop(f.brands, b))),
    for (final String c in f.conditions)
      (label: c, without: f.copyWith(conditions: drop(f.conditions, c))),
    if (f.hasPrice)
      (
        label: lo == null
            ? 'Under ${money(hi!)}'
            : hi == null
                ? 'Above ${money(lo)}'
                : '${money(lo)} - ${money(hi)}',
        without: f.copyWith(minPrice: null, maxPrice: null),
      ),
    if (f.minDiscount != null)
      (
        label: '${f.minDiscount!.round()}% off or more',
        without: f.copyWith(minDiscount: null),
      ),
    for (final String s in f.sellers)
      (label: s, without: f.copyWith(sellers: drop(f.sellers, s))),
    if (f.minRating != null)
      (
        label: '${f.minRating!.round()}★ & above',
        without: f.copyWith(minRating: null),
      ),
    if (f.inStockOnly)
      (label: 'In stock', without: f.copyWith(inStockOnly: false)),
  ];
}

/// "3 of 7 products" while filters hide some, else "7 products".
String listingCountLabel({
  required int shown,
  required int loaded,
  required bool hasMore,
  required bool filtered,
  int total = 0,
}) {
  String products(int n) => n == 1 ? '1 product' : '$n products';
  if (filtered) return '$shown of ${products(loaded)}';
  if (!hasMore) return products(loaded);
  return total > loaded ? products(total) : '$loaded+ products';
}

/// Sort / Filter pills and the applied-filter chips of a product listing.
class ListingControls extends ConsumerStatefulWidget {
  const ListingControls({
    required this.params,
    required this.selection,
    required this.onChanged,
    this.horizontalPadding = 16,
    super.key,
  });

  final ProductListParams params;
  final ListingSelection selection;
  final ValueChanged<ListingSelection> onChanged;
  final double horizontalPadding;

  @override
  ConsumerState<ListingControls> createState() => _ListingControlsState();
}

class _ListingControlsState extends ConsumerState<ListingControls> {
  /// Which sheet is waiting for the rest of the products.
  String? _opening;

  /// Loads every page, so facets and counts cover the whole list.
  Future<List<ProductEntity>?> _loadEverything(String which) async {
    if (_opening != null) return null;
    setState(() => _opening = which);
    final ProductListViewState? before =
        ref.read(productListProvider(widget.params)).asData?.value;
    if (before != null && before.hasMore) {
      await ref.read(productListProvider(widget.params).notifier).loadAll();
    }
    if (!mounted) return null;
    setState(() => _opening = null);
    return ref.read(productListProvider(widget.params)).asData?.value.items;
  }

  Future<void> _openFilters() async {
    final List<ProductEntity>? all = await _loadEverything('filter');
    if (all == null || !mounted) return;
    final SearchFilters? picked = await showSearchFilterSheet(
      context,
      initial: widget.selection.filters,
      products: all,
      totalOnServer: all.length,
    );
    if (picked == null || !mounted) return;
    widget.onChanged(widget.selection.withFilters(picked));
  }

  Future<void> _openSort() async {
    final List<ProductEntity>? all = await _loadEverything('sort');
    if (all == null || !mounted) return;
    final SearchSort? picked = await showSearchSortSheet(
      context,
      current: widget.selection.sort,
      options: listingSortOptions(all),
      relevanceLabel: 'Recommended',
    );
    if (picked == null || !mounted) return;
    widget.onChanged(widget.selection.withSort(picked));
  }

  @override
  Widget build(BuildContext context) {
    final ListingSelection selection = widget.selection;
    final SearchFilters f = selection.filters;
    final ProductListViewState? view =
        ref.watch(productListProvider(widget.params)).asData?.value;

    // A sort or filter kept from before (or a refresh) still needs every page.
    if (!selection.isDefault &&
        view != null &&
        view.hasMore &&
        !view.isLoadingMore &&
        view.paginationMessage == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ref.read(productListProvider(widget.params).notifier).loadAll();
        }
      });
    }

    final List<({String label, SearchFilters without})> chips =
        appliedFilterChips(f);
    final EdgeInsets side =
        EdgeInsets.symmetric(horizontal: widget.horizontalPadding);

    return ColoredBox(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: side,
                clipBehavior: Clip.hardEdge,
                children: <Widget>[
                  _ControlPill(
                    label: selection.sort == SearchSort.relevance
                        ? 'Sort'
                        : selection.sort.pillLabel,
                    icon: PhosphorIconsRegular.arrowsDownUp,
                    active: selection.sort != SearchSort.relevance,
                    busy: _opening == 'sort',
                    onTap: _openSort,
                  ),
                  const SizedBox(width: 8),
                  _ControlPill(
                    label: 'Filter',
                    icon: PhosphorIconsRegular.slidersHorizontal,
                    count: f.activeCount,
                    active: f.activeCount > 0,
                    busy: _opening == 'filter',
                    onTap: _openFilters,
                  ),
                ],
              ),
            ),
            if (chips.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              SizedBox(
                height: 32,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: side,
                  children: <Widget>[
                    for (final chip in chips)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _AppliedChip(
                          label: chip.label,
                          onRemove: () => widget
                              .onChanged(selection.withFilters(chip.without)),
                        ),
                      ),
                    TextButton(
                      onPressed: () =>
                          widget.onChanged(selection.withoutFilters),
                      style: TextButton.styleFrom(
                        foregroundColor: SearchTokens.accent,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        minimumSize: const Size(0, 32),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text(
                        'Clear all',
                        style: TextStyle(
                          fontFamily: _font,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ControlPill extends StatelessWidget {
  const _ControlPill({
    required this.label,
    required this.icon,
    required this.onTap,
    this.active = false,
    this.busy = false,
    this.count = 0,
  });

  final String label;
  final PhosphorIconData icon;
  final VoidCallback onTap;
  final bool active;
  final bool busy;
  final int count;

  @override
  Widget build(BuildContext context) {
    final Color fg = active ? SearchTokens.accent : SearchTokens.ink;
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: active ? SearchTokens.accentSoft : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: active ? SearchTokens.accent : SearchTokens.chipBorder,
              width: active ? 1.4 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (busy)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: SearchTokens.accent,
                  ),
                )
              else
                PhosphorIcon(icon, size: 17, color: fg),
              const SizedBox(width: 7),
              Text(
                label,
                style: TextStyle(
                  fontFamily: _font,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
              if (count > 0) ...<Widget>[
                const SizedBox(width: 7),
                Container(
                  width: 19,
                  height: 19,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: SearchTokens.accent,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '$count',
                    style: const TextStyle(
                      fontFamily: _font,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      height: 1,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AppliedChip extends StatelessWidget {
  const _AppliedChip({required this.label, required this.onRemove});

  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Remove filter $label',
      child: GestureDetector(
        onTap: onRemove,
        child: Container(
          height: 32,
          padding: const EdgeInsets.only(left: 12, right: 8),
          decoration: BoxDecoration(
            color: SearchTokens.accentSoft,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: SearchTokens.accentBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                label,
                style: const TextStyle(
                  fontFamily: _font,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: SearchTokens.ink,
                ),
              ),
              const SizedBox(width: 6),
              const PhosphorIcon(
                PhosphorIconsBold.x,
                size: 12,
                color: SearchTokens.grey,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shown when the list has products but the filters hide all of them.
class ListingNoMatches extends StatelessWidget {
  const ListingNoMatches({required this.onClear, super.key});

  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Image.asset('assets/loading/all.png', width: 96, height: 96),
            const SizedBox(height: 16),
            const Text(
              'No products match',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: _font,
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.brandNavy,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Try removing a filter or two.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'DMSans',
                fontSize: 13.5,
                color: SearchTokens.grey,
              ),
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: onClear,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.brandNavy,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Clear filters',
                style: TextStyle(
                  fontFamily: _font,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
