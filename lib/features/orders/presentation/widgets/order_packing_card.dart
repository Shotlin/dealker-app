import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import 'package:dealker_app/core/constants/api_constants.dart';
import 'package:dealker_app/core/di/providers.dart';
import 'package:dealker_app/features/orders/presentation/widgets/order_ui.dart';
import 'package:dealker_app/shared/widgets/media_gallery.dart';

/// Photos and videos each seller took while packing this order. The links are signed and short lived,
/// so they are fetched again whenever the order is opened.
final orderPackingProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>((Ref ref, String orderId) async {
  final res = await ref
      .watch(dioClientProvider)
      .get<Map<String, dynamic>>('/packing-proofs/order/$orderId');
  final data = (res.data?['data'] as Map?) ?? const <String, dynamic>{};
  return <Map<String, dynamic>>[
    for (final f in (data['files'] as List? ?? const <dynamic>[]))
      (f as Map).cast<String, dynamic>(),
  ];
});

/// Stays hidden until a seller has added something.
class OrderPackingCard extends ConsumerWidget {
  const OrderPackingCard({required this.orderId, super.key});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<Map<String, dynamic>> files =
        ref.watch(orderPackingProvider(orderId)).value ?? const <Map<String, dynamic>>[];
    if (files.isEmpty) return const SizedBox.shrink();
    final List<GalleryItem> media = <GalleryItem>[
      for (final Map<String, dynamic> f in files)
        GalleryItem('${ApiConstants.baseUrl}${f['path']}', isVideo: f['kind'] == 'VIDEO'),
    ];
    return OrderCardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              PhosphorIcon(PhosphorIcons.package, size: 20.sp, color: const Color(0xFF4F3FE0)),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  'Packing photos & video',
                  style: TextStyle(fontSize: 17.sp, fontWeight: FontWeight.w800, color: const Color(0xFF0B1033)),
                ),
              ),
            ],
          ),
          SizedBox(height: 4.h),
          Text(
            'Added by the seller while packing your order.',
            style: TextStyle(fontSize: 12.5.sp, color: const Color(0xFF6B7390)),
          ),
          SizedBox(height: 12.h),
          MediaSection(
            title: 'From the seller',
            items: media,
            accent: const Color(0xFF4F3FE0),
            ink: const Color(0xFF0B1033),
            muted: const Color(0xFF6B7390),
            softBg: const Color(0xFFEEEBFF),
          ),
        ],
      ),
    );
  }
}
