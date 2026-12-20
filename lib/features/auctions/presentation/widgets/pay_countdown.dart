import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:dealker_app/features/auctions/data/auction_view.dart';
import 'package:dealker_app/features/auctions/presentation/widgets/auction_ui.dart';

/// How long is left to pay for an auction win. Pure, so it can be tested.
class PayLeft {
  const PayLeft(this.remaining);
  final Duration? remaining; // null = no deadline

  bool get hasDeadline => remaining != null;
  bool get closed => remaining != null && remaining! <= Duration.zero;

  /// Red when under 6 hours or closed.
  bool get urgent => closed || (remaining != null && remaining!.inHours < 6);

  /// "23h 59m" (minutes only above an hour), "42m 05s" under an hour. Empty if there is no deadline.
  String get short {
    final r = remaining;
    if (r == null) return '';
    if (r <= Duration.zero) return '0m 00s';
    final s = r.inSeconds;
    if (s >= 86400) return '${s ~/ 86400}d ${(s % 86400) ~/ 3600}h ${(s % 3600) ~/ 60}m';
    if (s >= 3600) return '${s ~/ 3600}h ${((s % 3600) ~/ 60)}m';
    return '${s ~/ 60}m ${(s % 60).toString().padLeft(2, '0')}s';
  }

  String get payWithin =>
      !hasDeadline ? 'Pay soon' : closed ? 'Payment window closed' : 'Pay within $short';
}

PayLeft payLeftFor(DateTime? deadline, Duration serverOffset, [DateTime? now]) =>
    PayLeft(deadline?.difference((now ?? DateTime.now()).add(serverOffset)));

/// Rebuilds [builder] live while the payment window runs: every 30 s, every second once under an hour.
/// Calls [onExpired] once when it reaches zero (e.g. to refresh the list of wins).
class PayCountdown extends StatefulWidget {
  const PayCountdown({
    super.key,
    required this.deadline,
    required this.serverOffset,
    required this.builder,
    this.onExpired,
  });
  final DateTime? deadline;
  final Duration serverOffset;
  final Widget Function(BuildContext context, PayLeft left) builder;
  final VoidCallback? onExpired;

  @override
  State<PayCountdown> createState() => _PayCountdownState();
}

class _PayCountdownState extends State<PayCountdown> {
  Timer? _t;
  bool _fired = false;

  PayLeft get _left => payLeftFor(widget.deadline, widget.serverOffset);

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  @override
  void didUpdateWidget(covariant PayCountdown old) {
    super.didUpdateWidget(old);
    if (old.deadline != widget.deadline) {
      _fired = false;
      _schedule();
    }
  }

  void _schedule() {
    _t?.cancel();
    final l = _left;
    if (!l.hasDeadline) return;
    if (l.closed) {
      _expire();
      return;
    }
    final fast = l.remaining! < const Duration(hours: 1, seconds: 1);
    _t = Timer(Duration(seconds: fast ? 1 : 30), () {
      if (!mounted) return;
      setState(() {});
      _schedule();
    });
  }

  void _expire() {
    if (_fired) return;
    _fired = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onExpired?.call();
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _left);
}

/// "Pay within 23h 59m" for an auction the customer won and still has to pay for (live, red under 6 h).
class PayDueLine extends StatelessWidget {
  const PayDueLine(this.a, {this.onExpired, super.key});
  final AuctionView a;
  final VoidCallback? onExpired;

  @override
  Widget build(BuildContext context) {
    if (a.paymentDeadline == null) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(top: 4.h),
      child: PayCountdown(
        deadline: a.paymentDeadline,
        serverOffset: a.clockOffset,
        onExpired: onExpired,
        builder: (BuildContext context, PayLeft pl) => Text(pl.payWithin,
            style: dm(12.5.sp,
                w: FontWeight.w800, color: pl.urgent ? AU.live : AU.amberText)),
      ),
    );
  }
}
