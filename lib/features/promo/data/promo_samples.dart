import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dealker_app/core/di/providers.dart';
import 'package:dealker_app/features/promo/domain/promo_page.dart';

/// Fallback copy of the first page, shown when the server cannot be asked (not
/// yet updated, or unreachable). The dashboard's version wins whenever it loads.
/// Products are still real: every block reads them live through its `source`.
const Map<String, Map<String, dynamic>> kPromoSamplePages =
    <String, Map<String, dynamic>>{
  'apple-days': <String, dynamic>{
    'slug': 'apple-days',
    'title': 'Apple Days',
    'accent': '#FFC400',
    'blocks': <Map<String, dynamic>>[
      <String, dynamic>{
        'type': 'hero',
        'id': 'hero',
        'eyebrow': 'APPLE STORE',
        'title': 'Apple Days',
        'highlight': 'Up to 50% off',
        'subtitle':
            'iPhone, AirPods, Watch & Mac. New, open-box and certified pre-owned.',
        'imageUrl': 'asset:assets/images/promo_apple_days_hero.jpg',
        'gradient': <String>['#00103D', '#011652', '#02266E'],
        'endsAt': '2026-12-31T23:59:59+05:30',
        'ctaLabel': 'Shop all deals',
        'ctaTarget': '#grid',
      },
      <String, dynamic>{
        'type': 'offerStrip',
        'id': 'offers',
        'items': <Map<String, dynamic>>[
          <String, dynamic>{
            'title': 'Sell your old phone',
            'subtitle': 'Instant value',
            'icon': 'asset:assets/exchange/swap.png',
            'link': '/sell',
          },
          <String, dynamic>{
            'title': 'Dealkr Assured',
            'subtitle': 'Quality checked',
            'icon': 'asset:assets/cart/verified.png',
          },
          <String, dynamic>{
            'title': 'Fast delivery',
            'subtitle': 'Near you',
            'icon': 'asset:assets/cart/van.png',
          },
        ],
      },
      <String, dynamic>{
        'type': 'heroDeal',
        'id': 'deal',
        'title': 'Deal of the day',
        'tagline': 'Pro camera. Titanium design.',
        'productId': '5438a577-0eea-48c9-8223-b27c8d154424',
        'source': <String, dynamic>{'query': 'apple'},
        'endsAt': '2026-12-31T23:59:59+05:30',
      },
      <String, dynamic>{
        'type': 'rail',
        'id': 'iphones',
        'title': 'Latest iPhones',
        'subtitle': 'Brand new, sealed box',
        'source': <String, dynamic>{'query': 'apple'},
        'filter': <String, dynamic>{
          'match': <String>['iphone'],
          'exclude': <String>['adapter', 'charger', 'glass', 'cover', 'cable'],
          'conditions': <String>['NEW'],
        },
      },
      <String, dynamic>{
        'type': 'rail',
        'id': 'audio',
        'title': 'AirPods & Watch',
        'source': <String, dynamic>{'query': 'apple'},
        'filter': <String, dynamic>{
          'match': <String>['airpods', 'watch'],
          'exclude': <String>['adapter', 'charger', 'glass', 'cover', 'cable'],
        },
      },
      <String, dynamic>{
        'type': 'rail',
        'id': 'preowned',
        'title': 'Save more on pre-owned',
        'subtitle': 'Checked by Dealkr shops',
        'tint': '#FFF6D6',
        'source': <String, dynamic>{'query': 'apple'},
        'filter': <String, dynamic>{
          'conditions': <String>['REFURBISHED', 'OPEN_BOX', 'USED'],
          'inStockOnly': true,
        },
      },
      <String, dynamic>{
        'type': 'grid',
        'id': 'grid',
        'title': 'All Apple deals',
        'source': <String, dynamic>{'query': 'apple'},
        'chips': <Map<String, dynamic>>[
          <String, dynamic>{'label': 'All'},
          <String, dynamic>{
            'label': 'iPhone',
            'match': <String>['iphone'],
            'exclude': <String>['adapter', 'charger', 'glass', 'cover', 'cable']
          },
          <String, dynamic>{
            'label': 'AirPods',
            'match': <String>['airpods'],
            'exclude': <String>['adapter', 'charger', 'glass', 'cover', 'cable']
          },
          <String, dynamic>{
            'label': 'Watch',
            'match': <String>['watch']
          },
          <String, dynamic>{
            'label': 'Mac',
            'match': <String>['macbook']
          },
          <String, dynamic>{
            'label': 'Chargers',
            'match': <String>['adapter', 'charger']
          },
          <String, dynamic>{
            'label': 'Pre-owned',
            'conditions': <String>['REFURBISHED', 'OPEN_BOX', 'USED'],
          },
        ],
      },
    ],
  },
};

/// Home promo chips that open a promo page instead of their plain link. A chip
/// pointed at `/promo/<slug>` from the dashboard overrides this.
const Map<String, String> kPromoChipPages = <String, String>{
  'chip_apple': 'apple-days',
};

PromoPage? _bundledPage(String slug) {
  final Map<String, dynamic>? json = kPromoSamplePages[slug];
  return json == null ? null : PromoPage.fromJson(json);
}

/// The published page from `GET /promo-pages/:slug`; null when there is none.
final promoPageProvider = FutureProvider.autoDispose
    .family<PromoPage?, String>((Ref ref, String slug) async {
  try {
    final Response<dynamic> res = await ref
        .read(dioClientProvider)
        .get<dynamic>('/promo-pages/${Uri.encodeComponent(slug)}');
    final dynamic body = res.data;
    if (body is Map && body['data'] is Map) {
      return PromoPage.fromJson(
          Map<String, dynamic>.from(body['data'] as Map));
    }
  } on DioException catch (e) {
    // Taken down on purpose in the dashboard: do not bring back the old copy.
    final dynamic body = e.response?.data;
    if (body is Map && body['code'] == 'PROMO_NOT_LIVE') return null;
  }
  return _bundledPage(slug);
});
