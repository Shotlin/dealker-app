import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import 'package:dealker_app/core/utils/app_toast.dart';
import 'package:dealker_app/core/utils/extensions/double_extensions.dart';
import 'package:dealker_app/features/auth/domain/entities/user_entity.dart';
import 'package:dealker_app/features/orders/data/balance_pay_service.dart';
import 'package:dealker_app/features/orders/domain/entities/order_entity.dart';
import 'package:dealker_app/features/orders/presentation/providers/my_orders_provider.dart';
import 'package:dealker_app/features/orders/presentation/providers/order_detail_provider.dart';
import 'package:dealker_app/features/wallet/presentation/providers/wallet_provider.dart';
import 'package:dealker_app/routing/app_router.dart' show currentUserProvider;
import 'package:dealker_app/routing/route_names.dart';

const Color _ink = Color(0xFF001F5F);
const Color _accent = Color(0xFF1558E8);

/// A part-paid order that still owes money and is not finished or cancelled.
bool canPayBalance(OrderEntity o) =>
    o.isPartiallyPaid && o.amountDue > 0.5 && o.isActive;

/// The red box around the money a customer still has to pay on an order.
class BalanceDueBox extends StatelessWidget {
  const BalanceDueBox({super.key, required this.child});
  final Widget child;

  static const Color red = Color(0xFFD92D20);

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: EdgeInsets.symmetric(vertical: 8.h),
        padding: EdgeInsets.all(12.w),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF3F2),
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: red, width: 2),
        ),
        child: child,
      );
}

/// "Pay balance ₹X now": opens the Razorpay / wallet sheet; on success refreshes the order and says "Paid in full".
/// Hidden once the server says the courier will collect the balance on delivery.
class PayBalanceButton extends ConsumerWidget {
  const PayBalanceButton(
      {super.key, required this.order, this.compact = false});
  final OrderEntity order;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final collects =
        ref.watch(courierCollectsOrdersProvider).contains(order.id);
    if (!canPayBalance(order) || collects) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(
          top: compact ? 10.h : 12.h, bottom: compact ? 0 : 6.h),
      child: FilledButton(
        onPressed: () async {
          final done = await showPayBalanceSheet(context, ref, order);
          if (done && context.mounted) {
            AppToast.show(context, 'Paid in full', type: ToastType.success);
          }
        },
        style: FilledButton.styleFrom(
          backgroundColor: BalanceDueBox.red,
          minimumSize: Size.fromHeight(compact ? 44.h : 50.h),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14.r)),
        ),
        child: Text('Pay balance ${order.amountDue.toInrCurrency} now',
            style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w800)),
      ),
    );
  }
}

/// Returns true once the balance is paid and the order has been refreshed.
Future<bool> showPayBalanceSheet(
    BuildContext context, WidgetRef ref, OrderEntity order) async {
  final bool? done = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22.r))),
    builder: (_) => PayBalanceSheet(order: order),
  );
  return done ?? false;
}

class PayBalanceSheet extends ConsumerStatefulWidget {
  const PayBalanceSheet({super.key, required this.order});
  final OrderEntity order;

  @override
  ConsumerState<PayBalanceSheet> createState() => _PayBalanceSheetState();
}

class _PayBalanceSheetState extends ConsumerState<PayBalanceSheet> {
  String _method = 'ONLINE';
  double? _wallet;
  bool _busy = false;
  String? _error;
  double? _shortfall;

  @override
  void initState() {
    super.initState();
    _loadWallet();
  }

  Future<void> _loadWallet() async {
    try {
      final b = await ref.read(balancePayServiceProvider).walletBalance();
      if (mounted) setState(() => _wallet = b);
    } catch (_) {}
  }

  void _refresh() {
    ref
      ..invalidate(orderDetailProvider(widget.order.id))
      ..invalidate(myOrdersProvider)
      ..invalidate(walletProvider);
  }

  Future<void> _pay() async {
    setState(() {
      _busy = true;
      _error = null;
      _shortfall = null;
    });
    final svc = ref.read(balancePayServiceProvider);
    final UserEntity? user = ref.read(currentUserProvider);
    final BalancePayResult r = _method == 'WALLET'
        ? await svc.payWithWallet(widget.order.id)
        : await svc.payOnline(widget.order.id,
            contact: user?.phone, email: user?.email, name: user?.name);
    if (!mounted) return;
    if (r.isPaid) {
      _refresh();
      Navigator.pop(context, true);
      return;
    }
    if (r.isCancelled) {
      setState(() => _busy = false);
      return;
    }
    if (r.courierCollects) {
      ref.read(courierCollectsOrdersProvider.notifier).add(widget.order.id);
    }
    if (r.nothingDue) _refresh();
    setState(() {
      _busy = false;
      _error = r.message;
      _shortfall = r.insufficientWallet ? (r.shortfall ?? 0) : null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    final collects = ref.watch(courierCollectsOrdersProvider).contains(o.id);
    final walletOk = _wallet == null || _wallet! >= o.amountDue;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20.w, 20.h, 20.w, 20.h + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Pay balance',
              style: TextStyle(
                  color: _ink, fontSize: 18.sp, fontWeight: FontWeight.w800)),
          SizedBox(height: 4.h),
          Text(
              'Paid ${o.amountPaid.toInrCurrency} · Balance ${o.amountDue.toInrCurrency}',
              style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700)),
          SizedBox(height: 10.h),
          RadioListTile<String>(
            activeColor: _accent,
            contentPadding: EdgeInsets.zero,
            dense: true,
            value: 'ONLINE',
            groupValue: _method,
            onChanged: (v) => setState(() => _method = v!),
            title: Text('Razorpay',
                style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w700)),
            subtitle: Text('UPI, cards, netbanking',
                style: TextStyle(fontSize: 12.sp)),
          ),
          RadioListTile<String>(
            activeColor: _accent,
            contentPadding: EdgeInsets.zero,
            dense: true,
            value: 'WALLET',
            groupValue: _method,
            onChanged: (v) => setState(() => _method = v!),
            title: Text(
                _wallet == null
                    ? 'Dealkr wallet'
                    : 'Dealkr wallet (${_wallet!.toInrCurrency})',
                style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w700)),
            subtitle: walletOk
                ? null
                : Text('Not enough balance', style: TextStyle(fontSize: 12.sp)),
          ),
          if (_error != null)
            Padding(
              padding: EdgeInsets.only(top: 6.h),
              child: Text(_error!,
                  style:
                      TextStyle(color: Colors.red.shade700, fontSize: 12.sp)),
            ),
          if (_shortfall != null)
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
                context.push(RouteNames.topup);
              },
              child: Text(_shortfall! > 0
                  ? 'Add ${_shortfall!.toInrCurrency} to wallet'
                  : 'Add money to wallet'),
            ),
          SizedBox(height: 10.h),
          if (!collects)
            FilledButton(
              onPressed: _busy ? null : _pay,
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
                          strokeWidth: 2.4, color: Colors.white))
                  : Text('Pay ${o.amountDue.toInrCurrency}',
                      style: TextStyle(
                          fontSize: 15.sp, fontWeight: FontWeight.w800)),
            ),
        ],
      ),
    );
  }
}
