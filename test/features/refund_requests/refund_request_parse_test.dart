import 'package:flutter_test/flutter_test.dart';

import 'package:dealker_app/features/refund_requests/data/datasources/refund_request_remote_datasource.dart';

void main() {
  test('pending request keeps reason, evidence and the journey from the server',
      () {
    final r = RefundRequestRemoteDataSource.parseStatus(<String, dynamic>{
      'id': 'a1',
      'order_id': 'o1',
      'order_number': 'MK-1',
      'item_scope': 'ALL',
      'description': 'Screen / Display Issue',
      'status': 'PENDING',
      'refund_amount': 4852,
      'created_at': '2026-10-10T17:10:00.000Z',
      'return_number': 'RTNA1B2C3D4',
      'reason_code': 'SCREEN_DISPLAY',
      'seller_name': 'TechZone',
      'evidence': <Map<String, String>>[
        <String, String>{'url': 'https://x/front.jpg', 'kind': 'IMAGE'},
        <String, String>{'url': 'https://x/clip.mp4', 'kind': 'VIDEO'},
      ],
      'timeline': <Map<String, Object?>>[
        <String, Object?>{
          'key': 'REQUESTED',
          'title': 'Return Requested',
          'at': '2026-10-10T17:10:00.000Z',
        },
        <String, Object?>{
          'key': 'UNDER_REVIEW',
          'title': 'Under Review',
          'at': null,
          'current': true,
        },
      ],
    });
    expect(r.isPending, isTrue);
    expect(r.returnNumber, 'RTNA1B2C3D4');
    expect(r.reasonCode, 'SCREEN_DISPLAY');
    expect(r.sellerName, 'TechZone');
    expect(r.evidence.map((e) => e.isVideo), <bool>[false, true]);
    expect(r.timeline.map((t) => t.key), <String>['REQUESTED', 'UNDER_REVIEW']);
    expect(r.timeline.last.current, isTrue);
    expect(r.timeline.last.at, isNull);
  });

  test('old server payload without the new fields still parses', () {
    final r = RefundRequestRemoteDataSource.parseStatus(<String, dynamic>{
      'id': 'a2',
      'status': 'APPROVED',
      'item_scope': 'SPECIFIC',
      'description': 'spoiled',
      'refund_amount': '90.00',
      'refund_to': 'wallet',
      'created_at': '2026-10-10T17:10:00.000Z',
    });
    expect(r.isApproved, isTrue);
    expect(r.refundAmount, 90);
    expect(r.refundTo, 'wallet');
    expect(r.evidence, isEmpty);
    expect(r.timeline, isEmpty);
    expect(r.returnNumber, isNull);
  });
}
