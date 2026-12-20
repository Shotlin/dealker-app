import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import 'package:dealker_app/core/di/providers.dart';
import 'package:dealker_app/core/utils/app_toast.dart';
import 'package:dealker_app/core/utils/extensions/double_extensions.dart';
import 'package:dealker_app/core/utils/server_error.dart';
import 'package:dealker_app/features/checkout/domain/repositories/checkout_repository.dart';
import 'package:dealker_app/features/payments/presentation/providers/payment_provider.dart';
import 'package:dealker_app/routing/route_names.dart';

const Color _ink = Color(0xFF001F5F);
const Color _accent = Color(0xFF1558E8);

/// Winner payment: pick a saved address and pay from the wallet or online.
/// Returns true when an order was created (and, for wallet, paid).
Future<bool> showAuctionCheckoutSheet(
  BuildContext context,
  WidgetRef ref, {
  required String auctionId,
  required double amountDue,
  double? partialAdvance,
  double? partialBalance,
}) async {
  final bool? done = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22.r)),
    ),
    builder: (BuildContext c) =>
        _CheckoutSheet(
            auctionId: auctionId,
            amountDue: amountDue,
            partialAdvance: partialAdvance,
            partialBalance: partialBalance),
  );
  return done ?? false;
}

class _CheckoutSheet extends ConsumerStatefulWidget {
  const _CheckoutSheet(
      {required this.auctionId,
      required this.amountDue,
      this.partialAdvance,
      this.partialBalance});

  final String auctionId;
  final double amountDue;
  final double? partialAdvance;
  final double? partialBalance;

  @override
  ConsumerState<_CheckoutSheet> createState() => _CheckoutSheetState();
}

class _CheckoutSheetState extends ConsumerState<_CheckoutSheet> {
  List<Map<String, dynamic>> _addresses = const <Map<String, dynamic>>[];
  String? _addressId;
  double _wallet = 0;
  String _method = 'ONLINE';
  bool _loading = true;
  bool _busy = false;
  String? _error;

  /// The amount the SERVER says is due (re-read when the sheet opens). The value passed in from the previous
  /// screen is only a placeholder until then, never the number the winner is asked to pay.
  late double _amountDue = widget.amountDue;

  /// "Partial payment": the advance payable now and the balance on delivery (null = this auction is pay-in-full only).
  late double? _advance = widget.partialAdvance;
  late double? _balance = widget.partialBalance;
  bool _partial = false;

  bool get _hasPartial => (_advance ?? 0) > 0;

  /// What leaves the buyer's account right now.
  double get _payNow => (_partial && _hasPartial) ? _advance! : _amountDue;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final dio = ref.read(dioClientProvider);
      final List<dynamic> res2 = await Future.wait<dynamic>(<Future<dynamic>>[
        dio.get<dynamic>('/addresses'),
        dio.get<dynamic>('/wallet'),
      ]);
      final dynamic a = (res2[0] as dynamic).data;
      final dynamic w = (res2[1] as dynamic).data;
      final List<Map<String, dynamic>> list = <Map<String, dynamic>>[
        if (a is Map && a['data'] is List)
          for (final dynamic r in a['data'] as List)
            if (r is Map) Map<String, dynamic>.from(r),
      ];
      final double bal = (w is Map && w['data'] is Map)
          ? ((w['data']['balance'] as num?) ?? 0).toDouble()
          : 0;
      // Ask the server what is due right now.
      try {
        final dynamic det =
            (await dio.get<dynamic>('/auctions/${widget.auctionId}')).data;
        final dynamic my = (det is Map && det['data'] is Map)
            ? (det['data'] as Map)['my']
            : null;
        final dynamic due = my is Map ? my['amount_due'] : null;
        if (due is num) _amountDue = due.toDouble();
        final dynamic adv = my is Map ? my['partial_advance'] : null;
        final dynamic bal = my is Map ? my['partial_balance'] : null;
        if (my is Map) {
          _advance = adv is num ? adv.toDouble() : null;
          _balance = bal is num ? bal.toDouble() : null;
        }
      } catch (_) {
        // keep the value passed in; the server still refuses a different amount at pay time
      }
      if (!mounted) return;
      setState(() {
        _addresses = list;
        _addressId = list.isEmpty
            ? null
            : (list.firstWhere(
                (Map<String, dynamic> r) => r['isDefault'] == true,
                orElse: () => list.first)['id'] as String);
        _wallet = bal;
        _method = bal >= _payNow ? 'WALLET' : 'ONLINE';
        _loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Could not load your addresses. Please try again.';
        });
      }
    }
  }

  Future<void> _pay() async {
    if (_addressId == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = await ref.read(dioClientProvider).post<dynamic>(
        '/auctions/${widget.auctionId}/checkout',
        data: <String, dynamic>{
          'addressId': _addressId,
          'paymentMethod': _method,
          // The amount shown on this sheet — the server refuses (409) if it is no longer what is due.
          'expectedAmount': double.parse(_amountDue.toStringAsFixed(2)),
          if (_partial && _hasPartial) ...<String, dynamic>{
            'partial': true,
            'expectedAdvance': double.parse(_advance!.toStringAsFixed(2)),
          },
        },
      );
      final dynamic d = r.data is Map ? (r.data as Map)['data'] : null;
      if (d is! Map) throw StateError('bad response');
      if (_method == 'ONLINE' && d['payment_required'] == true) {
        final bool part = _partial && _hasPartial;
        final double total = part
            ? ((d['advance_paid_now'] as num?) ?? _advance!).toDouble()
            : ((d['amount_due'] as num?) ?? _amountDue).toDouble();
        final PaymentActionResult res =
            await ref.read(paymentProvider.notifier).startRazorpayFlow(
                  PlacedOrderEntity(
                    id: '${d['order_id']}',
                    orderNumber: '${d['order_number']}',
                    status: 'PENDING',
                    subtotal: ((d['subtotal'] as num?) ?? total).toDouble(),
                    discountAmount: ((d['fee_credit'] as num?) ?? 0).toDouble(),
                    deliveryFee: 0,
                    platformFee: 0,
                    totalAmount: total,
                    paymentMethod: 'ONLINE',
                    paymentStatus: 'PENDING',
                    createdAt: DateTime.now(),
                    auctionId: widget.auctionId,
                  ),
                );
        if (!res.isSuccess) {
          if (mounted) setState(() => _error = res.errorMessage);
          return;
        }
        if (mounted) Navigator.pop(context, true);
        return;
      }
      if (mounted) {
        Navigator.pop(context, true);
        AppToast.show(context, 'Payment done. Your order is placed.');
        context.go('${RouteNames.orders}/${d['order_id']}');
      }
    } catch (e) {
      final ServerError err = ServerError.from(e);
      // 409 PRICE_CHANGED: show the real amount due and ask again — nothing was charged.
      String? changed;
      if (e is DioException && e.response?.data is Map) {
        final Map<dynamic, dynamic> body = e.response!.data as Map;
        if (body['code'] == 'PRICE_CHANGED' && body['data'] is Map) {
          final dynamic due = (body['data'] as Map)['amount_due'];
          if (due is num) {
            _amountDue = due.toDouble();
            final dynamic adv = (body['data'] as Map)['partial_advance'];
            if (adv is num) _advance = adv.toDouble();
            changed =
                'The amount to pay changed to ${_amountDue.toInrCurrency}. Nothing was charged — review it and tap Pay again.';
          }
        }
      }
      if (mounted) setState(() => _error = changed ?? err.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool walletOk = _wallet >= _payNow;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20.w, 20.h, 20.w, 20.h + MediaQuery.viewInsetsOf(context).bottom),
      child: _loading
          ? SizedBox(
              height: 160.h,
              child: const Center(child: CircularProgressIndicator()),
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Complete your purchase',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 18.sp,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  _partial && _hasPartial
                      ? 'Pay now: ${_payNow.toInrCurrency} · ${(_balance ?? (_amountDue - _payNow)).toInrCurrency} on delivery'
                      : 'Amount to pay: ${_amountDue.toInrCurrency}',
                  style:
                      TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700),
                ),
                if (_hasPartial) ...<Widget>[
                  SizedBox(height: 10.h),
                  RadioListTile<bool>(
                    key: const Key('auction-pay-full'),
                    activeColor: _accent,
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    value: false,
                    groupValue: _partial,
                    onChanged: (bool? v) => setState(() {
                      _partial = false;
                      _error = null;
                    }),
                    title: Text(
                      'Pay in full ${_amountDue.toInrCurrency}',
                      style: TextStyle(
                          fontSize: 13.sp, fontWeight: FontWeight.w700),
                    ),
                  ),
                  RadioListTile<bool>(
                    key: const Key('auction-pay-partial'),
                    activeColor: _accent,
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    value: true,
                    groupValue: _partial,
                    onChanged: (bool? v) => setState(() {
                      _partial = true;
                      _error = null;
                    }),
                    title: Text(
                      'Pay partial ${_advance!.toInrCurrency} now · ${(_balance ?? (_amountDue - _advance!)).toInrCurrency} on delivery',
                      style: TextStyle(
                          fontSize: 13.sp, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
                SizedBox(height: 14.h),
                Text(
                  'Deliver to',
                  style:
                      TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w800),
                ),
                if (_addresses.isEmpty)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 8.h),
                    child: Row(
                      children: <Widget>[
                        const Expanded(
                            child: Text('You have no saved address.')),
                        TextButton(
                          onPressed: () {
                            Navigator.pop(context, false);
                            context.push('${RouteNames.profile}/addresses/add');
                          },
                          child: const Text('Add address'),
                        ),
                      ],
                    ),
                  )
                else
                  for (final Map<String, dynamic> a in _addresses)
                    RadioListTile<String>(
                      activeColor: _accent,
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      value: '${a['id']}',
                      groupValue: _addressId,
                      onChanged: (String? v) => setState(() => _addressId = v),
                      title: Text(
                        '${a['label'] ?? 'Address'}',
                        style: TextStyle(
                            fontSize: 13.sp, fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${a['addressLine2'] ?? ''} ${a['addressLine1'] ?? ''}'
                            .trim(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12.sp),
                      ),
                    ),
                SizedBox(height: 8.h),
                Text(
                  'Pay with',
                  style:
                      TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w800),
                ),
                RadioListTile<String>(
                  activeColor: _accent,
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  value: 'WALLET',
                  groupValue: _method,
                  onChanged: walletOk
                      ? (String? v) => setState(() => _method = v!)
                      : null,
                  title: Text(
                    'Dealkr wallet (${_wallet.toInrCurrency})',
                    style:
                        TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w700),
                  ),
                  subtitle: walletOk
                      ? null
                      : Text(
                          'Not enough balance for this order',
                          style: TextStyle(fontSize: 12.sp),
                        ),
                ),
                RadioListTile<String>(
                  activeColor: _accent,
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  value: 'ONLINE',
                  groupValue: _method,
                  onChanged: (String? v) => setState(() => _method = v!),
                  title: Text(
                    'UPI / Card / Net banking',
                    style:
                        TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w700),
                  ),
                ),
                if (_error != null)
                  Padding(
                    padding: EdgeInsets.only(top: 6.h),
                    child: Text(
                      _error!,
                      style: TextStyle(
                          color: Colors.red.shade700, fontSize: 12.sp),
                    ),
                  ),
                SizedBox(height: 10.h),
                FilledButton(
                  onPressed: (_addressId == null || _busy) ? null : _pay,
                  style: FilledButton.styleFrom(
                    backgroundColor: _accent,
                    minimumSize: Size.fromHeight(50.h),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14.r)),
                  ),
                  child: _busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2.4, color: Colors.white),
                        )
                      : Text(
                          _partial && _hasPartial
                              ? 'Pay partial ${_payNow.toInrCurrency}'
                              : 'Pay ${_amountDue.toInrCurrency}',
                          style: TextStyle(
                              fontSize: 15.sp, fontWeight: FontWeight.w800),
                        ),
                ),
              ],
            ),
    );
  }
}
