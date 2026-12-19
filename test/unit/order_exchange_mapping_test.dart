import 'package:flutter_test/flutter_test.dart';

import 'package:dealker_app/features/cart/domain/entities/bill_summary_entity.dart';
import 'package:dealker_app/features/exchange/data/exchange_models.dart';
import 'package:dealker_app/features/orders/data/models/order_model.dart';
import 'package:dealker_app/features/orders/domain/entities/order_exchange.dart';

void main() {
  test('bill summary carries the server exchange deduction', () {
    final BillSummaryEntity s = BillSummaryEntity.fromJson(<String, dynamic>{
      'itemTotal': <String, dynamic>{'original': 95000, 'discounted': 95000},
      'deliveryFee': <String, dynamic>{},
      'handlingFee': <String, dynamic>{},
      'lateNightFee': <String, dynamic>{},
      'toPay': <String, dynamic>{'original': 95030, 'final': 63930},
      'savings': <String, dynamic>{},
      'deliveryEstimate': <String, dynamic>{},
      'totalPayable': 63930,
      'exchange': <String, dynamic>{
        'total': 31100,
        'items': <Map<String, dynamic>>[
          <String, dynamic>{'requestId': 'r', 'productId': 'p', 'deviceName': 'iPhone 13 128GB', 'credit': 31100},
        ],
      },
    });
    expect(s.exchange!.total, 31100);
    expect(s.exchange!.items.single.deviceName, 'iPhone 13 128GB');
    expect(s.payable, 63930); // never recomputed here
  });

  test('order detail JSON maps the exchange block, photos and pickup steps', () {
    final OrderExchange x = OrderExchange.fromJson(<String, dynamic>{
      'id': 'x1',
      'status': 'PICKUP_WITH_DELIVERY',
      'statusLabel': 'Pickup with delivery',
      'hint': 'Keep your old device ready',
      'credit': 23750,
      'device': <String, dynamic>{'name': 'iPhone 13 128GB', 'color': 'Blue', 'imei': '356938035643809', 'condition': 'GOOD'},
      'newItem': <String, dynamic>{'name': 'iPhone 17 PRO'},
      'media': <Map<String, dynamic>>[
        <String, dynamic>{'url': '/api/v1/media/sell-evidence/a?exp=1&sig=2', 'mediaType': 'IMAGE'},
        <String, dynamic>{'url': '/api/v1/media/sell-evidence/b?exp=1&sig=2', 'mediaType': 'VIDEO'},
      ],
      'steps': <Map<String, dynamic>>[
        <String, dynamic>{'key': 'SCHEDULED', 'label': 'Exchange scheduled', 'state': 'done'},
        <String, dynamic>{'key': 'PICKUP_WITH_DELIVERY', 'label': 'Pickup with delivery', 'state': 'current'},
        <String, dynamic>{'key': 'COLLECTED', 'label': 'Device collected', 'state': 'todo'},
      ],
    });
    expect(x.credit, 23750);
    expect(x.deviceName, 'iPhone 13 128GB');
    expect(x.photos.length, 2);
    expect(x.photos.last.isVideo, isTrue);
    expect(x.steps.map((ExchangeStep s) => s.state), <String>['done', 'current', 'todo']);
  });

  test('orders list carries the short exchange summary', () {
    final OrderModel m = OrderModel.fromJson(<String, dynamic>{
      'id': 'o1',
      'orderNumber': 'ORD-1',
      'status': 'ORDER_PLACED',
      'items': <Object>[],
      'subtotal': 95000,
      'totalAmount': 63905,
      'exchangeDiscount': 31100,
      'created_at': '2026-11-30T10:00:00Z',
      'exchange': <String, dynamic>{'credit': 31100, 'status': 'SCHEDULED', 'statusLabel': 'Exchange scheduled', 'deviceName': 'iPhone 13 128GB'},
    });
    expect(m.exchangeDiscount, 31100);
    expect(m.exchanges.single.statusLabel, 'Exchange scheduled');
    expect(m.toEntity().exchanges.single.deviceName, 'iPhone 13 128GB');
  });

  test('quote exposes the server net price and applied exchange parses', () {
    final ExchangeQuote q = ExchangeQuote.fromJson(<String, dynamic>{'quote': 31100, 'credit': 31100, 'condition': 'GOOD', 'base': 33000, 'deductions': <Object>[], 'netPrice': 63900});
    expect(q.netPrice, 63900);
    final AppliedExchange a = AppliedExchange.fromJson(<String, dynamic>{'requestId': 'r', 'productId': 'p', 'deviceName': 'iPhone 13', 'credit': 31100, 'price': 95000, 'netPrice': 63900});
    expect(a.netPrice, 63900);
  });
}
