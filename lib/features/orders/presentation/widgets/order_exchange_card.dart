import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import 'package:dealker_app/core/constants/api_constants.dart';
import 'package:dealker_app/core/utils/extensions/double_extensions.dart';
import 'package:dealker_app/features/orders/domain/entities/order_exchange.dart';
import 'package:dealker_app/features/orders/presentation/widgets/order_ui.dart';
import 'package:dealker_app/shared/widgets/media_gallery.dart';

/// "Your exchange": the old device you traded in, its photos, what it was worth and where the pickup is.
/// Everything shown is the server's snapshot of the order — nothing is calculated here.
class OrderExchangeCard extends StatelessWidget {
  const OrderExchangeCard({required this.exchange, super.key});
  final OrderExchange exchange;

  static const Color _ink = Color(0xFF0B1033);
  static const Color _muted = Color(0xFF6B7390);
  static const Color _green = Color(0xFF15803D);
  static const Color _blue = Color(0xFF4F3FE0);

  @override
  Widget build(BuildContext context) {
    final List<GalleryItem> media = <GalleryItem>[
      for (final ExchangePhoto p in exchange.photos)
        if (ApiConstants.resolveMediaUrl(p.url) != null)
          GalleryItem(ApiConstants.resolveMediaUrl(p.url)!, isVideo: p.isVideo),
    ];
    final bool done = exchange.status == 'COMPLETED';
    final bool problem = exchange.status == 'REVALUED' || exchange.status == 'REJECTED';
    return OrderCardBox(
      padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 14.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              PhosphorIcon(PhosphorIcons.arrowsClockwise, size: 20.sp, color: _blue),
              SizedBox(width: 8.w),
              Expanded(child: Text('Your exchange', style: _t(19, w: FontWeight.w800))),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: problem ? OV.amberSoft : done ? OV.greenSoft : const Color(0xFFEEEBFF),
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: Text(
                  exchange.statusLabel,
                  style: _t(11.5, color: problem ? OV.amber : done ? _green : _blue, w: FontWeight.w700),
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          Text(exchange.deviceName, style: _t(16, w: FontWeight.w700)),
          SizedBox(height: 4.h),
          Text(
            <String>[
              if (exchange.color != null && exchange.color!.isNotEmpty) exchange.color!,
              if (exchange.condition != null && exchange.condition!.isNotEmpty) 'Condition ${exchange.condition!.toLowerCase()}',
              if (exchange.imei != null && exchange.imei!.isNotEmpty && !exchange.imei!.startsWith('NA-')) 'IMEI ${exchange.imei}',
            ].join(' · '),
            style: _t(12.5, color: _muted),
          ),
          SizedBox(height: 10.h),
          _kv('Exchange value', '-${exchange.credit.toInrCurrency}', color: _green, bold: true),
          if (exchange.differenceDue > 0)
            _kv('Difference to pay', exchange.differenceDue.toInrCurrency, color: OV.amber, bold: true),
          if (exchange.hint.isNotEmpty && (problem || exchange.steps.isEmpty)) ...<Widget>[
            SizedBox(height: 6.h),
            Text(exchange.hint, style: _t(12.5, color: _muted)),
          ],
          if (exchange.steps.isNotEmpty) ...<Widget>[
            SizedBox(height: 14.h),
            for (int i = 0; i < exchange.steps.length; i++)
              _StepRow(step: exchange.steps[i], last: i == exchange.steps.length - 1),
          ],
          if (media.isNotEmpty) ...<Widget>[
            SizedBox(height: 12.h),
            MediaSection(
              title: 'Photos of your old device',
              items: media,
              accent: _blue,
              ink: _ink,
              muted: _muted,
              softBg: const Color(0xFFEEEBFF),
            ),
          ],
        ],
      ),
    );
  }

  Widget _kv(String k, String v, {Color color = _ink, bool bold = false}) => Padding(
        padding: EdgeInsets.symmetric(vertical: 3.h),
        child: Row(
          children: <Widget>[
            Expanded(child: Text(k, style: _t(14, color: _muted))),
            Text(v, style: _t(14.5, color: color, w: bold ? FontWeight.w800 : FontWeight.w600)),
          ],
        ),
      );

  static TextStyle _t(double size, {Color color = _ink, FontWeight w = FontWeight.w500}) =>
      TextStyle(fontSize: size.sp, color: color, fontWeight: w, height: 1.25);
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.step, required this.last});
  final ExchangeStep step;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final bool done = step.state == 'done';
    final bool current = step.state == 'current';
    final Color c = done ? OrderExchangeCard._green : current ? OrderExchangeCard._blue : const Color(0xFFC9CEDD);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Column(
            children: <Widget>[
              Container(
                width: 18.w,
                height: 18.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: done ? c : Colors.white,
                  border: Border.all(color: c, width: 2),
                ),
                child: done ? Icon(Icons.check, size: 11.sp, color: Colors.white) : null,
              ),
              if (!last) Expanded(child: Container(width: 2, color: done ? c : const Color(0xFFE3E6F0))),
            ],
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 12.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    step.label,
                    style: TextStyle(
                      fontSize: 13.5.sp,
                      fontWeight: current || done ? FontWeight.w700 : FontWeight.w500,
                      color: step.state == 'todo' ? OrderExchangeCard._muted : OrderExchangeCard._ink,
                    ),
                  ),
                  if (current && step.hint.isNotEmpty)
                    Padding(
                      padding: EdgeInsets.only(top: 2.h),
                      child: Text(step.hint, style: TextStyle(fontSize: 12.sp, color: OrderExchangeCard._muted)),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
