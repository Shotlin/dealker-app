import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import 'package:dealker_app/shared/widgets/loading/dealker_page_loader.dart';
import 'package:dealker_app/core/di/providers.dart';
import 'package:dealker_app/core/utils/app_toast.dart';
import 'package:dealker_app/core/utils/server_error.dart';
import 'package:dealker_app/core/utils/extensions/double_extensions.dart';
import 'package:dealker_app/features/auth/presentation/providers/auth_gate_controller.dart';
import 'package:dealker_app/features/auctions/presentation/widgets/auction_checkout_sheet.dart';
import 'package:dealker_app/features/auctions/presentation/widgets/auction_media_gallery.dart';
import 'package:dealker_app/features/home/presentation/widgets/dealer_blocks.dart';
import 'package:dealker_app/routing/route_names.dart';
import 'package:dealker_app/shared/widgets/web_service_frame.dart';

const Color _ink = Color(0xFF1B1B4B);
const Color _accent = Color(0xFF4F3FE0);
const Color _live = Color(0xFFE0262F);
const Color _good = Color(0xFF1FB454);
const Color _bg = Color(0xFFF7F5FF);

typedef AuctionApiError = ServerError;

/// One auction, fetched fresh and refreshed every few seconds while it is live.
final auctionDetailProvider = FutureProvider.autoDispose
    .family<LiveAuctionData, String>((Ref ref, String id) async {
  final dio = ref.watch(dioClientProvider);
  final response = await dio.get<dynamic>('/auctions/$id');
  final dynamic body = response.data;
  final dynamic data = body is Map ? body['data'] : null;
  if (data is! Map) throw StateError('Auction not found');
  final DateTime? server = DateTime.tryParse('${data['server_time']}');
  return LiveAuctionData(
    Map<String, dynamic>.from(data),
    server == null ? Duration.zero : server.difference(DateTime.now()),
  );
});

final auctionBidsProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>((Ref ref, String id) async {
  final dio = ref.watch(dioClientProvider);
  final response = await dio.get<dynamic>('/auctions/$id/bids',
      queryParameters: <String, dynamic>{'limit': 20});
  final dynamic data =
      response.data is Map ? (response.data as Map)['data'] : null;
  return <Map<String, dynamic>>[
    if (data is List)
      for (final dynamic r in data)
        if (r is Map) Map<String, dynamic>.from(r),
  ];
});

class AuctionDetailScreen extends ConsumerStatefulWidget {
  const AuctionDetailScreen({required this.auctionId, super.key});

  final String auctionId;

  @override
  ConsumerState<AuctionDetailScreen> createState() =>
      _AuctionDetailScreenState();
}

class _AuctionDetailScreenState extends ConsumerState<AuctionDetailScreen> {
  Timer? _poll;
  Timer? _tick;
  bool _busy = false;
  bool? _watchOverride;

  @override
  void initState() {
    super.initState();
    _poll = Timer.periodic(const Duration(seconds: 6), (_) {
      if (!mounted || _busy) return;
      ref.invalidate(auctionDetailProvider(widget.auctionId));
      ref.invalidate(auctionBidsProvider(widget.auctionId));
    });
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    _tick?.cancel();
    super.dispose();
  }

  void _refresh() {
    ref.invalidate(auctionDetailProvider(widget.auctionId));
    ref.invalidate(auctionBidsProvider(widget.auctionId));
  }

  Future<bool> _needLogin(String what) {
    return ref.read(authGateControllerProvider).protectRoute(
          context,
          route: '/auctions/${widget.auctionId}',
          title: 'Log in to $what',
          message: 'Please log in to take part in auctions.',
        );
  }

  Future<void> _toggleWatch(bool watching) async {
    if (!await _needLogin('watch auctions') || !mounted) return;
    setState(() => _watchOverride = !watching);
    try {
      final dio = ref.read(dioClientProvider);
      if (watching) {
        await dio.delete<dynamic>('/auctions/${widget.auctionId}/watch');
      } else {
        await dio.post<dynamic>('/auctions/${widget.auctionId}/watch');
      }
    } catch (_) {
      if (mounted) setState(() => _watchOverride = watching);
    }
  }

  Future<void> _join(Map<String, dynamic> a) async {
    if (!await _needLogin('join this auction') || !mounted) return;
    final num fee = (a['registration_fee'] as num?) ?? 0;
    final bool agreed = await showModalBottomSheet<bool>(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(22.r)),
          ),
          builder: (BuildContext c) => _JoinSheet(
            fee: fee,
            policy: '${a['fee_policy'] ?? ''}',
          ),
        ) ??
        false;
    if (!agreed || !mounted) return;
    await _run(() async {
      await ref.read(dioClientProvider).post<dynamic>(
        '/auctions/${widget.auctionId}/register',
        data: <String, dynamic>{'consent': true},
      );
      if (mounted) AppToast.show(context, 'You have joined this auction');
    }, walletHint: true);
  }

  Future<void> _bid(Map<String, dynamic> a) async {
    final num minNext = (a['min_next_bid'] as num?) ?? 0;
    final num inc = (a['increment'] as num?) ?? 1;
    final num? myMax = (a['my'] is Map) ? a['my']['my_max'] as num? : null;
    final double? amount = await showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22.r)),
      ),
      builder: (BuildContext c) => _BidSheet(
        minNext: minNext.toDouble(),
        increment: inc.toDouble(),
        myMax: myMax?.toDouble(),
      ),
    );
    if (amount == null || !mounted) return;
    await _run(() async {
      final Response<dynamic> r =
          await ref.read(dioClientProvider).post<dynamic>(
        '/auctions/${widget.auctionId}/bids',
        data: <String, dynamic>{'maxAmount': amount},
      );
      final dynamic d = r.data is Map ? (r.data as Map)['data'] : null;
      final bool leading = d is Map && d['you_are_leading'] == true;
      if (mounted) {
        AppToast.show(
          context,
          leading
              ? 'You are the highest bidder'
              : 'Bid placed, but someone has a higher maximum. Bid higher to lead.',
        );
      }
    });
  }

  Future<void> _buyNow(Map<String, dynamic> a) async {
    final num price = (a['buy_now_price'] as num?) ?? 0;
    final bool ok = await showDialog<bool>(
          context: context,
          builder: (BuildContext c) => AlertDialog(
            title: const Text('Buy now?'),
            content: Text(
              'You will win this auction immediately at ${price.toInrCurrency}. You can then pay for it.',
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: const Text('Buy now'),
              ),
            ],
          ),
        ) ??
        false;
    if (!ok || !mounted) return;
    await _run(() async {
      await ref
          .read(dioClientProvider)
          .post<dynamic>('/auctions/${widget.auctionId}/buy-now');
      if (mounted)
        AppToast.show(context, 'You won this auction. Complete your payment.');
    });
  }

  Future<void> _pay(Map<String, dynamic> a) async {
    final bool done = await showAuctionCheckoutSheet(
      context,
      ref,
      auctionId: widget.auctionId,
      amountDue: ((a['my'] as Map)['amount_due'] as num?)?.toDouble() ?? 0,
    );
    if (done) _refresh();
  }

  Future<void> _run(Future<void> Function() action,
      {bool walletHint = false}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      _refresh();
    } catch (e) {
      final AuctionApiError err = AuctionApiError.from(e);
      if (!mounted) return;
      if (err.code == 'INSUFFICIENT_WALLET' && walletHint) {
        final bool add = await showDialog<bool>(
              context: context,
              builder: (BuildContext c) => AlertDialog(
                title: const Text('Add money to your wallet'),
                content: Text(
                  '${err.message}${err.shortfall != null ? '\n\nYou need ${err.shortfall!.toInrCurrency} more.' : ''}',
                ),
                actions: <Widget>[
                  TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: const Text('Not now'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(c, true),
                    child: const Text('Add money'),
                  ),
                ],
              ),
            ) ??
            false;
        if (add && mounted) context.push(RouteNames.topup);
      } else {
        AppToast.show(context, err.message);
      }
      _refresh();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _left(Duration d) {
    if (d.isNegative) return 'Ended';
    if (d.inDays > 0) return '${d.inDays}d ${d.inHours % 24}h left';
    if (d.inHours > 0) return '${d.inHours}h ${d.inMinutes % 60}m left';
    return '${d.inMinutes}m ${(d.inSeconds % 60).toString().padLeft(2, '0')}s left';
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<LiveAuctionData> async =
        ref.watch(auctionDetailProvider(widget.auctionId));

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: _ink),
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(RouteNames.auctions),
        ),
        title: Text(
          'Auction',
          style: TextStyle(
            color: _ink,
            fontSize: 18.sp,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: async.when(
        loading: () => const DealkerPageLoader(),
        error: (Object e, StackTrace _) => Center(
          child: Padding(
            padding: EdgeInsets.all(24.w),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Text('This auction could not be loaded.'),
                SizedBox(height: 12.h),
                OutlinedButton(onPressed: _refresh, child: const Text('Retry')),
              ],
            ),
          ),
        ),
        data: (LiveAuctionData data) =>
            WebServiceFrame(panelColor: _bg, child: _body(data)),
      ),
    );
  }

  Widget _body(LiveAuctionData data) {
    final Map<String, dynamic> a = data.auction;
    final String status = '${a['status']}';
    final Map<String, dynamic> my = a['my'] is Map
        ? Map<String, dynamic>.from(a['my'] as Map)
        : <String, dynamic>{};
    final bool registered = my['registered'] == true;
    final bool leading = my['is_leading'] == true;
    final bool winner = my['is_winner'] == true;
    final bool watching = _watchOverride ?? (a['watching'] == true);
    final bool isLive = status == 'LIVE';
    final bool upcoming = status == 'SCHEDULED';
    final num current = (a['current_price'] as num?) ?? 0;
    final num minNext = (a['min_next_bid'] as num?) ?? 0;
    final num? buyNow = a['buy_now_price'] as num?;
    final int bids = (a['bid_count'] as num?)?.toInt() ?? 0;
    final DateTime? ends = DateTime.tryParse('${a['ends_at']}');
    final DateTime? starts = DateTime.tryParse('${a['starts_at']}');
    final Duration left = isLive && ends != null
        ? ends.difference(data.now)
        : upcoming && starts != null
            ? starts.difference(data.now)
            : Duration.zero;
    final List<String> images = <String>[
      for (final dynamic i in (a['images'] as List? ?? const <dynamic>[])) '$i',
    ];
    if (images.isEmpty && a['image_url'] != null)
      images.add('${a['image_url']}');
    final String seller =
        a['seller'] is Map ? '${a['seller']['name'] ?? ''}' : '';

    return Stack(
      children: <Widget>[
        RefreshIndicator(
          onRefresh: () async => _refresh(),
          child: ListView(
            padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 130.h),
            children: <Widget>[
              AuctionMediaGallery(
                images: images,
                videoUrl: '${a['video_url'] ?? ''}'.isEmpty
                    ? null
                    : '${a['video_url']}',
                qc: AuctionQc.from(a['qc_report']),
                overlay: GestureDetector(
                  onTap: () => _toggleWatch(watching),
                  child: CircleAvatar(
                    backgroundColor: Colors.white,
                    child: Icon(
                      watching ? Icons.favorite : Icons.favorite_border,
                      color: watching ? _live : _ink,
                    ),
                  ),
                ),
              ),
              SizedBox(height: 14.h),
              Row(
                children: <Widget>[
                  _chip(
                    isLive
                        ? 'LIVE'
                        : upcoming
                            ? 'STARTS SOON'
                            : status.replaceAll('_', ' '),
                    isLive ? _live : _accent,
                  ),
                  const Spacer(),
                  if (isLive || upcoming)
                    Text(
                      upcoming
                          ? 'Starts in ${_left(left).replaceAll(' left', '')}'
                          : _left(left),
                      style: TextStyle(
                        color: _live,
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                ],
              ),
              SizedBox(height: 8.h),
              Text(
                '${a['title']}',
                style: TextStyle(
                  color: _ink,
                  fontSize: 20.sp,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (seller.isNotEmpty)
                Padding(
                  padding: EdgeInsets.only(top: 2.h),
                  child: Text(
                    'Sold by $seller',
                    style: TextStyle(color: Colors.black54, fontSize: 13.sp),
                  ),
                ),
              SizedBox(height: 14.h),
              Container(
                padding: EdgeInsets.all(16.w),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16.r),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      bids > 0 ? 'Current bid' : 'Starting bid',
                      style: TextStyle(color: Colors.black54, fontSize: 12.sp),
                    ),
                    Text(
                      current.toInrCurrency,
                      style: TextStyle(
                        color: _ink,
                        fontSize: 30.sp,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 8.h),
                    Row(
                      children: <Widget>[
                        _stat('Bids', '$bids'),
                        _stat('Bidders', '${a['bidder_count'] ?? 0}'),
                        _stat('Increment',
                            ((a['increment'] as num?) ?? 0).toInrCurrency),
                      ],
                    ),
                    if (isLive) ...<Widget>[
                      Divider(height: 22.h),
                      Text(
                        'Next minimum bid: ${minNext.toInrCurrency}',
                        style: TextStyle(
                          color: _ink,
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                    if ('${a['reserve_status']}' == 'NOT_MET')
                      Padding(
                        padding: EdgeInsets.only(top: 6.h),
                        child: Text(
                          'Reserve price not met yet',
                          style: TextStyle(
                              color: Colors.orange.shade800, fontSize: 12.sp),
                        ),
                      ),
                  ],
                ),
              ),
              if (registered)
                Container(
                  margin: EdgeInsets.only(top: 12.h),
                  padding: EdgeInsets.all(14.w),
                  decoration: BoxDecoration(
                    color: winner
                        ? _good.withValues(alpha: 0.12)
                        : leading
                            ? _good.withValues(alpha: 0.12)
                            : isLive && bids > 0
                                ? _live.withValues(alpha: 0.08)
                                : Colors.white,
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  child: Text(
                    winner
                        ? (status == 'AWAITING_PAYMENT'
                            ? 'You won! Pay ${((my['amount_due'] as num?) ?? 0).toInrCurrency} to complete your purchase.'
                            : 'You won this auction.')
                        : leading
                            ? 'You are the highest bidder (your max ${((my['my_max'] as num?) ?? 0).toInrCurrency}).'
                            : my['my_max'] != null && isLive
                                ? 'You have been outbid. Your max was ${((my['my_max'] as num).toInrCurrency)}.'
                                : 'You are registered as bidder #${my['bidder_no']}.',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              SizedBox(height: 14.h),
              if ('${a['description'] ?? ''}'.trim().isNotEmpty) ...<Widget>[
                Text(
                  'About this item',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  '${a['description']}',
                  style: TextStyle(
                      color: Colors.black87, fontSize: 13.sp, height: 1.4),
                ),
                SizedBox(height: 14.h),
              ],
              if ('${a['fee_policy'] ?? ''}'.isNotEmpty) ...<Widget>[
                Text(
                  'Registration fee',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  '${a['fee_policy']}',
                  style: TextStyle(
                      color: Colors.black87, fontSize: 13.sp, height: 1.4),
                ),
                SizedBox(height: 14.h),
              ],
              _BidHistory(auctionId: widget.auctionId),
            ],
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: _actionBar(
            a: a,
            status: status,
            registered: registered,
            winner: winner,
            buyNow: buyNow,
            my: my,
          ),
        ),
      ],
    );
  }

  Widget _actionBar({
    required Map<String, dynamic> a,
    required String status,
    required bool registered,
    required bool winner,
    required num? buyNow,
    required Map<String, dynamic> my,
  }) {
    Widget? primary;
    Widget? secondary;
    String? note;

    if (winner && status == 'AWAITING_PAYMENT' && my['order_id'] == null) {
      primary = _btn('Pay ${((my['amount_due'] as num?) ?? 0).toInrCurrency}',
          () => _pay(a));
    } else if (winner && my['order_id'] != null) {
      primary = _btn('View my order',
          () => context.go('${RouteNames.orders}/${my['order_id']}'));
    } else if (status == 'LIVE' || status == 'SCHEDULED') {
      if (!registered) {
        final num fee = (a['registration_fee'] as num?) ?? 0;
        primary = _btn(
          fee > 0 ? 'Join auction · ${fee.toInrCurrency} fee' : 'Join auction',
          () => _join(a),
        );
      } else if (status == 'LIVE') {
        primary = _btn('Place bid', () => _bid(a));
        if (buyNow != null) {
          secondary = _btn('Buy now ${buyNow.toInrCurrency}', () => _buyNow(a),
              outlined: true);
        }
      } else {
        note = 'Bidding opens when the auction starts.';
      }
    } else {
      note = 'This auction has ended.';
    }

    return Container(
      padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 22.h),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: <BoxShadow>[
          BoxShadow(color: Color(0x14000000), blurRadius: 12)
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (note != null)
            Text(note,
                style: TextStyle(color: Colors.black54, fontSize: 13.sp)),
          if (primary != null) primary,
          if (secondary != null) ...<Widget>[SizedBox(height: 8.h), secondary],
        ],
      ),
    );
  }

  Widget _btn(String label, VoidCallback onTap, {bool outlined = false}) {
    final Widget child = _busy
        ? SizedBox(
            width: 20.w,
            height: 20.w,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              color: outlined ? _accent : Colors.white,
            ),
          )
        : Text(
            label,
            style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w800),
          );
    final ButtonStyle shape = ButtonStyle(
      minimumSize: WidgetStatePropertyAll<Size>(Size.fromHeight(50.h)),
      shape: WidgetStatePropertyAll<OutlinedBorder>(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(14.r)),
      ),
    );
    return outlined
        ? OutlinedButton(
            onPressed: _busy ? null : onTap,
            style: shape,
            child: child,
          )
        : FilledButton(
            onPressed: _busy ? null : onTap,
            style: shape.merge(
              FilledButton.styleFrom(backgroundColor: _accent),
            ),
            child: child,
          );
  }

  Widget _chip(String t, Color c) => Container(
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
        decoration:
            BoxDecoration(color: c, borderRadius: BorderRadius.circular(8.r)),
        child: Text(
          t,
          style: TextStyle(
            color: Colors.white,
            fontSize: 11.sp,
            fontWeight: FontWeight.w800,
          ),
        ),
      );

  Widget _stat(String l, String v) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(l, style: TextStyle(color: Colors.black54, fontSize: 11.sp)),
            Text(
              v,
              style: TextStyle(
                color: _ink,
                fontSize: 14.sp,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      );
}

class _BidHistory extends ConsumerWidget {
  const _BidHistory({required this.auctionId});

  final String auctionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<Map<String, dynamic>> bids =
        ref.watch(auctionBidsProvider(auctionId)).asData?.value ??
            const <Map<String, dynamic>>[];
    if (bids.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Recent bids',
          style: TextStyle(
            color: _ink,
            fontSize: 15.sp,
            fontWeight: FontWeight.w800,
          ),
        ),
        SizedBox(height: 6.h),
        for (final Map<String, dynamic> b in bids.take(10))
          Padding(
            padding: EdgeInsets.symmetric(vertical: 4.h),
            child: Row(
              children: <Widget>[
                Text(
                  b['is_you'] == true ? 'You' : '${b['alias'] ?? 'Bidder'}',
                  style: TextStyle(color: Colors.black87, fontSize: 13.sp),
                ),
                const Spacer(),
                Text(
                  ((b['amount'] as num?) ?? 0).toInrCurrency,
                  style: TextStyle(
                    color: _ink,
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _JoinSheet extends StatefulWidget {
  const _JoinSheet({required this.fee, required this.policy});

  final num fee;
  final String policy;

  @override
  State<_JoinSheet> createState() => _JoinSheetState();
}

class _JoinSheetState extends State<_JoinSheet> {
  bool _agree = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20.w, 20.h, 20.w, 20.h + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Join this auction',
            style: TextStyle(
              color: _ink,
              fontSize: 18.sp,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            widget.fee > 0
                ? 'A registration fee of ${widget.fee.toInrCurrency} will be charged to your Dealker wallet now.'
                : 'There is no registration fee for this auction.',
            style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600),
          ),
          if (widget.policy.isNotEmpty) ...<Widget>[
            SizedBox(height: 8.h),
            Text(
              widget.policy,
              style: TextStyle(
                  color: Colors.black54, fontSize: 12.sp, height: 1.4),
            ),
          ],
          SizedBox(height: 8.h),
          CheckboxListTile(
            activeColor: _accent,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _agree,
            onChanged: (bool? v) => setState(() => _agree = v ?? false),
            title: Text(
              'I understand and agree to the registration terms.',
              style: TextStyle(fontSize: 13.sp),
            ),
          ),
          SizedBox(height: 6.h),
          FilledButton(
            onPressed: _agree ? () => Navigator.pop(context, true) : null,
            style: FilledButton.styleFrom(
              backgroundColor: _accent,
              minimumSize: Size.fromHeight(50.h),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14.r)),
            ),
            child: Text(
              widget.fee > 0
                  ? 'Pay ${widget.fee.toInrCurrency} & join'
                  : 'Join',
              style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _BidSheet extends StatefulWidget {
  const _BidSheet({
    required this.minNext,
    required this.increment,
    required this.myMax,
  });

  final double minNext;
  final double increment;
  final double? myMax;

  @override
  State<_BidSheet> createState() => _BidSheetState();
}

class _BidSheetState extends State<_BidSheet> {
  late final TextEditingController _c = TextEditingController(
    text: widget.minNext.toStringAsFixed(0),
  );
  String? _error;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _set(double v) => setState(() {
        _c.text = v.toStringAsFixed(0);
        _error = null;
      });

  void _submit() {
    final double? v = double.tryParse(_c.text.trim());
    if (v == null || v < widget.minNext) {
      setState(() => _error = 'Enter at least ${widget.minNext.toInrCurrency}');
      return;
    }
    Navigator.pop(context, v);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20.w, 20.h, 20.w, 20.h + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Place your bid',
            style: TextStyle(
              color: _ink,
              fontSize: 18.sp,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            'Enter the most you are willing to pay. We bid for you only as much as needed to keep you in front.',
            style:
                TextStyle(color: Colors.black54, fontSize: 12.sp, height: 1.4),
          ),
          if (widget.myMax != null)
            Padding(
              padding: EdgeInsets.only(top: 6.h),
              child: Text(
                'Your current maximum: ${widget.myMax!.toInrCurrency}',
                style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w700),
              ),
            ),
          SizedBox(height: 12.h),
          TextField(
            controller: _c,
            keyboardType: TextInputType.number,
            inputFormatters: <TextInputFormatter>[
              FilteringTextInputFormatter.digitsOnly
            ],
            style: TextStyle(fontSize: 22.sp, fontWeight: FontWeight.w800),
            decoration: InputDecoration(
              prefixText: '₹ ',
              errorText: _error,
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12.r)),
            ),
            onChanged: (_) => setState(() => _error = null),
          ),
          SizedBox(height: 10.h),
          Wrap(
            spacing: 8.w,
            children: <Widget>[
              for (final int n in <int>[0, 1, 2, 5])
                ActionChip(
                  label: Text(
                    n == 0
                        ? 'Min ${widget.minNext.toInrCurrency}'
                        : '+${(widget.increment * n).toInrCurrency}',
                  ),
                  onPressed: () => _set(widget.minNext + widget.increment * n),
                ),
            ],
          ),
          SizedBox(height: 14.h),
          FilledButton(
            onPressed: _submit,
            style: FilledButton.styleFrom(
              backgroundColor: _accent,
              minimumSize: Size.fromHeight(50.h),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14.r)),
            ),
            child: Text(
              'Confirm bid',
              style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}
