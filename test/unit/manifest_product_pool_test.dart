import 'package:flutter_test/flutter_test.dart';

import 'package:dealker_app/core/theme/manifest_product_pool.dart';

void main() {
  const Map<String, Object> p1 = <String, Object>{'id': '1', 'name': 'A'};
  const Map<String, Object> p2 = <String, Object>{'id': '2', 'name': 'B'};

  test('expands pool references in sections and in config.tabs', () {
    final Map<String, dynamic> out = hydrateProductPool(<String, dynamic>{
      'tab_key': 'all',
      'product_pool': <String, dynamic>{'1': p1, '2': p2},
      'sections': <dynamic>[
        <String, dynamic>{
          'id': 's1',
          'products': <dynamic>['@1', '@2'],
        },
        <String, dynamic>{
          'id': 's2',
          'config': <String, dynamic>{
            'tabs': <dynamic>[
              <String, dynamic>{
                'label': 'x',
                'products': <dynamic>['@2'],
              },
              <String, dynamic>{'label': 'y', 'products': <dynamic>[]},
            ],
          },
        },
      ],
    });

    expect(out.containsKey('product_pool'), isFalse);
    final List<dynamic> sections = out['sections'] as List<dynamic>;
    expect((sections[0] as Map)['products'], <Object>[p1, p2]);
    final List<dynamic> tabs =
        ((sections[1] as Map)['config'] as Map)['tabs'] as List<dynamic>;
    expect((tabs[0] as Map)['products'], <Object>[p2]);
    expect((tabs[1] as Map)['products'], isEmpty);
  });

  test('returns a classic (non-compact) manifest untouched', () {
    final Map<String, dynamic> classic = <String, dynamic>{
      'sections': <dynamic>[
        <String, dynamic>{
          'products': <dynamic>[p1],
        },
      ],
    };
    expect(identical(hydrateProductPool(classic), classic), isTrue);
  });

  test('leaves a plain list of ids under "products" alone', () {
    final Map<String, dynamic> out = hydrateProductPool(<String, dynamic>{
      'product_pool': <String, dynamic>{'1': p1},
      'sections': <dynamic>[
        <String, dynamic>{
          'config': <String, dynamic>{
            'products': <dynamic>['1'],
          },
        },
      ],
    });
    final Map<dynamic, dynamic> config =
        ((out['sections'] as List<dynamic>)[0] as Map)['config'] as Map;
    expect(config['products'], <String>['1']);
  });
}
