import 'package:dealker_app/shared/widgets/waiting_for_vendor.dart';
import 'package:dealker_app/features/sell_phone/presentation/sell_media.dart';
import 'package:dealker_app/features/sell_phone/presentation/sell_seller_id.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:dealker_app/shared/widgets/loading/dealker_page_loader.dart';
import 'package:dealker_app/core/utils/app_toast.dart';
import 'package:dealker_app/features/sell_phone/data/qc_models.dart';
import 'package:dealker_app/features/sell_phone/presentation/sell_qc_widgets.dart';
import 'package:dealker_app/features/sell_phone/data/sell_models.dart';
import 'package:dealker_app/features/sell_phone/data/sell_repository.dart';
import 'package:dealker_app/features/sell_phone/presentation/sell_providers.dart';
import 'package:dealker_app/core/theme/repair_tokens.dart';
import 'package:dealker_app/features/sell_phone/presentation/sell_ui.dart';

/// One sale from "offer accepted" to "money received": a single screen that always shows the next thing to do.
class SellStatusScreen extends ConsumerStatefulWidget {
  const SellStatusScreen({required this.requestId, super.key});
  final String requestId;

  @override
  ConsumerState<SellStatusScreen> createState() => _SellStatusScreenState();
}

class _SellStatusScreenState extends ConsumerState<SellStatusScreen> {
  Timer? _poll;
  bool _busy = false;

  // payout form
  String _method = 'UPI';
  final TextEditingController _upi = TextEditingController();
  final TextEditingController _holder = TextEditingController();
  final TextEditingController _acc = TextEditingController();
  final TextEditingController _acc2 = TextEditingController();
  final TextEditingController _ifsc = TextEditingController();

  // UPI ID for a direct payment at the buyer's store
  final TextEditingController _dealUpi = TextEditingController();
  bool _editDealUpi = false;

  @override
  void initState() {
    super.initState();
    _poll = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted && !_busy) {
        ref.invalidate(sellJourneyProvider(widget.requestId));
      }
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    for (final TextEditingController c in <TextEditingController>[
      _upi,
      _holder,
      _acc,
      _acc2,
      _ifsc,
      _dealUpi,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _reload() {
    ref.invalidate(sellJourneyProvider(widget.requestId));
    ref.invalidate(mySalesProvider);
  }

  Future<T?> _run<T>(Future<T> Function() fn) async {
    setState(() => _busy = true);
    try {
      final T r = await fn();
      _reload();
      return r;
    } catch (e) {
      if (mounted) AppToast.show(context, sellErrorMessage(e));
      return null;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Opens the chat with the buyer: the one whose offer was accepted, else the only
  /// buyer who has talked to the customer. With several buyers (or none) the offers
  /// screen is the right place, it lists every chat.
  Future<void> _openChat() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final List<SellThreadSummary> threads =
          await ref.read(sellRepositoryProvider).threads(widget.requestId);
      if (!mounted) return;
      final String? vendorId = pickSellChatVendor(threads);
      context.push(vendorId == null
          ? '/sell/${widget.requestId}/offers'
          : '/sell/${widget.requestId}/chat/$vendorId');
    } catch (e) {
      if (mounted) AppToast.show(context, sellErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _decide(bool accept) async {
    if (!accept) {
      final bool? yes = await showDialog<bool>(
        context: context,
        builder: (BuildContext ctx) => AlertDialog(
          title: const Text('Decline the new price?'),
          content: const Text(
            'The sale is cancelled and the buyer returns your phone.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Go back'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Decline'),
            ),
          ],
        ),
      );
      if (yes != true) return;
    }
    await _run(
      () => ref
          .read(sellRepositoryProvider)
          .decidePrice(widget.requestId, accept: accept),
    );
  }

  Future<void> _sendPayout() async {
    final Map<String, dynamic> body = <String, dynamic>{'method': _method};
    if (_method == 'UPI') {
      if (!RegExp(r'^[a-zA-Z0-9._-]{2,256}@[a-zA-Z][a-zA-Z0-9]{1,63}$')
          .hasMatch(_upi.text.trim())) {
        AppToast.show(context, 'Enter a valid UPI ID, like name@bank');
        return;
      }
      body['upiId'] = _upi.text.trim();
    } else if (_method == 'BANK') {
      final String acc = _acc.text.replaceAll(RegExp(r'\s'), '');
      if (_holder.text.trim().length < 2) {
        AppToast.show(context, 'Enter the account holder name');
        return;
      }
      if (!RegExp(r'^\d{9,18}$').hasMatch(acc)) {
        AppToast.show(context, 'Account number must be 9 to 18 digits');
        return;
      }
      if (acc != _acc2.text.replaceAll(RegExp(r'\s'), '')) {
        AppToast.show(context, 'The account numbers do not match');
        return;
      }
      if (!RegExp(r'^[A-Za-z]{4}0[A-Za-z0-9]{6}$')
          .hasMatch(_ifsc.text.trim())) {
        AppToast.show(context, 'Enter a valid IFSC code');
        return;
      }
      body['bank'] = <String, dynamic>{
        'holderName': _holder.text.trim(),
        'accountNumber': acc,
        'ifsc': _ifsc.text.trim().toUpperCase(),
      };
      body['confirmAccountNumber'] = acc;
    }
    await _run(
      () =>
          ref.read(sellRepositoryProvider).choosePayout(widget.requestId, body),
    );
  }

  Future<void> _saveDealUpi() async {
    final String upi = _dealUpi.text.trim();
    if (!RegExp(r'^[a-zA-Z0-9._-]{2,256}@[a-zA-Z][a-zA-Z0-9]{1,63}$')
        .hasMatch(upi)) {
      AppToast.show(context, 'Enter a valid UPI ID, like name@bank');
      return;
    }
    final SellJourney? j = await _run(
      () => ref.read(sellRepositoryProvider).saveDealUpi(widget.requestId, upi),
    );
    if (j != null && mounted) {
      setState(() => _editDealUpi = false);
      AppToast.show(context, 'UPI ID saved. The buyer can pay you now.');
    }
  }

  /// Store drop-off: where the buyer sends the money if they pay by UPI (cash needs nothing).
  Widget _dealUpiCard(SellJourney j) {
    final String? saved = j.dealUpi;
    final bool editing = saved == null || _editDealUpi;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: ReturnColors.indigoSoft,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: ReturnColors.indigoLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const SellImage(SellArt.upi, size: 40),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Get paid by UPI', style: sellHead(14.5)),
                    SizedBox(height: 2.h),
                    Text(
                      'Add your UPI ID. The buyer pays it from their UPI app at the store. You can also take cash.',
                      style: TextStyle(
                        fontSize: 12.sp,
                        height: 1.35,
                        color: ReturnColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          if (!editing)
            Row(
              children: <Widget>[
                Icon(
                  Icons.check_circle_rounded,
                  color: ReturnColors.green,
                  size: 20.sp,
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    saved,
                    style: TextStyle(
                      fontSize: 14.5.sp,
                      fontWeight: FontWeight.w800,
                      color: ReturnColors.ink,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => setState(() {
                            _dealUpi.text = saved;
                            _editDealUpi = true;
                          }),
                  child: const Text('Change'),
                ),
              ],
            )
          else ...<Widget>[
            TextField(
              controller: _dealUpi,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _saveDealUpi(),
              decoration: InputDecoration(
                labelText: 'Your UPI ID',
                hintText: 'name@okaxis',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
              ),
            ),
            SizedBox(height: 10.h),
            SellButton(
              'Save UPI ID',
              busy: _busy,
              onPressed: _saveDealUpi,
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _open(String url) async {
    final Uri? u = Uri.tryParse(url);
    if (u == null ||
        !await launchUrl(u, mode: LaunchMode.externalApplication) && mounted) {
      if (mounted) AppToast.show(context, 'Could not open the link');
    }
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<SellJourney> q =
        ref.watch(sellJourneyProvider(widget.requestId));
    final SellJourney? now = q.asData?.value;
    if (now != null && now.awaitingVendor && !now.ended) {
      return WaitingForVendorPage(
        repair: false,
        onRefresh: _reload,
        onBack: () => context.canPop() ? context.pop() : context.go('/sell'),
        onCancel: () async {
          try {
            await ref
                .read(sellRepositoryProvider)
                .cancel(widget.requestId, 'Cancelled while waiting for the buyer');
            _reload();
            return null;
          } catch (e) {
            return sellErrorMessage(e);
          }
        },
      );
    }
    return SellScaffold(
      title: 'Your sale',
      actions: <Widget>[
        if (now?.chatOpen ?? false)
        IconButton(
          tooltip: 'Message the buyer',
          icon: const Icon(Icons.chat_bubble_outline_rounded,
              color: ReturnColors.ink),
          onPressed: _openChat,
        ),
      ],
      onBack: () => context.canPop() ? context.pop() : context.go('/sell'),
      child: q.when(
        skipLoadingOnReload: true,
        loading: () => const DealkerPageLoader(),
        error: (Object e, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(sellErrorMessage(e, 'Could not load this sale.')),
              TextButton(onPressed: _reload, child: const Text('Try again')),
            ],
          ),
        ),
        data: (SellJourney j) => RefreshIndicator(
          color: ReturnColors.indigo,
          onRefresh: () async =>
              ref.refresh(sellJourneyProvider(widget.requestId).future),
          child: ListView(
            padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 32.h),
            children: <Widget>[
              SellSubmissionMedia(requestId: widget.requestId),
              SellStagesBar(current: sellStageIndex(j.stage)),
              SizedBox(height: 16.h),
              _action(j),
              SizedBox(height: 16.h),
              // Required before the buyer can pay: an ID photo and a live selfie.
              if (j.sellerIdRequired &&
                  !j.ended &&
                  j.stage != 'PAID' &&
                  j.stage != 'CLOSED' &&
                  j.stage != 'RETURNING') ...<Widget>[
                SellSellerIdCard(
                  requestId: widget.requestId,
                  submitted: j.sellerIdSubmitted,
                  type: j.sellerIdType,
                  onSaved: _reload,
                ),
                SizedBox(height: 16.h),
              ],
              if (_beforeHandover.contains(j.nextAction)) ...<Widget>[
                _lockReminder(),
                SizedBox(height: 16.h),
              ],
              if (ref.watch(sellQcResultProvider(widget.requestId)).value
                  case final QcResult report) ...<Widget>[
                SellQcResultCard(report),
                SizedBox(height: 16.h),
              ],
              if (j.dealMethod != null) ...<Widget>[
                SellDealProof(requestId: widget.requestId),
              ],
              if (j.agreedPrice != null) ...<Widget>[
                _summary(j),
                SizedBox(height: 16.h),
              ],
              Text('Step by step', style: sellHead(17)),
              SizedBox(height: 12.h),
              SellTracker(steps: j.steps),
            ],
          ),
        ),
      ),
    );
  }

  String _day(String? iso) {
    final DateTime? d = DateTime.tryParse(iso ?? '');
    return d == null ? (iso ?? '') : DateFormat('EEE, d MMM').format(d);
  }

  Widget _summary(SellJourney j) => SellCard(
        child: Column(
          children: <Widget>[
            _kv('Buyer', j.buyerName ?? '—'),
            _kv('Agreed price', inr(j.agreedPrice!)),
            if (j.fulfilmentMode == 'PICKUP' && j.pickupDate != null)
              _kv('Pickup', '${_day(j.pickupDate)} · ${j.pickupWindow ?? ''}'),
            if (j.fulfilmentMode == 'PICKUP' && j.pickupAddress != null)
              _kv('From', j.pickupAddress!),
            if (j.fulfilmentMode == 'DROP_OFF')
              _kv('Hand over at', j.buyerAddress ?? 'The buyer\'s store'),
            if (j.fulfilmentMode == 'IN_STORE')
              _kv('Meet at', j.buyerAddress ?? 'The buyer\'s store'),
            if (j.fulfilmentMode == 'MEET_UP') ...<Widget>[
              if (j.pickupDate != null)
                _kv('Meeting',
                    '${_day(j.pickupDate)} · ${j.pickupWindow ?? ''}'),
              if (j.pickupAddress != null) _kv('Place', j.pickupAddress!),
            ],
          ],
        ),
      );

  Widget _kv(String k, String v) => Padding(
        padding: EdgeInsets.symmetric(vertical: 4.h),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SizedBox(
              width: 96.w,
              child: Text(
                k,
                style: TextStyle(
                  fontSize: 12.5.sp,
                  color: ReturnColors.muted,
                ),
              ),
            ),
            Expanded(
              child: Text(
                v,
                style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w700,
                  color: ReturnColors.ink,
                ),
              ),
            ),
          ],
        ),
      );

  /// The one card that tells the customer what happens next.
  Widget _action(SellJourney j) {
    switch (j.nextAction) {
      case 'WAIT_FOR_OFFERS':
      case 'REFRESH_OFFERS':
        return _headline(
          SellArt.looking,
          'Your phone is listed',
          j.nextAction == 'REFRESH_OFFERS'
              ? 'The offers expired. Refresh to hear from buyers again.'
              : 'Buyers near you are making offers.',
          button: SellButton(
            'View offers',
            onPressed: () => context.go('/sell/${widget.requestId}/offers'),
          ),
        );
      case 'CHOOSE_FULFILMENT':
        return _headline(
          SellArt.deal,
          'Offer accepted',
          'Choose how you want to hand over your phone.',
          tone: SellTone.good,
          button: SellButton(
            'Choose how to hand over',
            onPressed: () => context.go('/sell/${widget.requestId}/book'),
          ),
        );
      case 'WAIT_FOR_BUYER_PAYMENT':
        return _headline(
          SellArt.wait,
          'Waiting for the buyer to pay',
          'Dealkr holds the buyer\'s payment before your pickup is arranged, so your money is safe. We will notify you.',
        );
      case 'WAIT_FOR_PICKUP_SLOT':
        return _headline(
          SellArt.courier,
          'Pickup requested',
          'The buyer is booking a courier (Porter or their own rider). You will be notified with the booking details. Nothing is paid in advance.',
          extra: j.storeDeal ? _dealUpiCard(j) : null,
        );
      case 'DROP_OFF_DEVICE':
        return _headline(
          j.storeDeal ? SellArt.store : SellArt.pin,
          'Bring your phone to the store',
          j.buyerAddress ?? 'The buyer has your drop-off request.',
          tone: SellTone.good,
          next: j.storeDeal
              ? 'The buyer checks your phone, then pays you at the store by UPI or cash. Nothing is paid to Dealkr.'
              : null,
          extra: j.storeDeal ? _dealUpiCard(j) : null,
          button: j.buyerPhone == null
              ? null
              : SellButton(
                  'Call the store',
                  icon: Icons.call_rounded,
                  onDark: true,
                  onPressed: () => _open('tel:${j.buyerPhone}'),
                ),
        );
      case 'VISIT_STORE':
        return _headline(
          SellArt.pin,
          'Visit the buyer\'s store',
          j.buyerAddress ?? 'The buyer has your store-visit request.',
          tone: SellTone.good,
          next: 'You get paid on the spot, by UPI or cash.',
          extra: _meetingChecklist(),
          button: j.buyerPhone == null
              ? null
              : SellButton(
                  'Call the store',
                  icon: Icons.call_rounded,
                  onDark: true,
                  onPressed: () => _open('tel:${j.buyerPhone}'),
                ),
        );
      case 'MEET_BUYER':
        return _headline(
          SellArt.deal,
          'The buyer will meet you',
          j.pickupDate != null
              ? '${_day(j.pickupDate)}${j.pickupWindow != null ? ' · ${j.pickupWindow}' : ''}\n${j.pickupAddress ?? ''}'
              : (j.pickupAddress ?? 'The buyer will contact you to meet.'),
          tone: SellTone.good,
          next: 'You get paid on the spot, by UPI or cash.',
          extra: _meetingChecklist(),
          button: j.buyerPhone == null
              ? null
              : SellButton(
                  'Call the buyer',
                  icon: Icons.call_rounded,
                  onDark: true,
                  onPressed: () => _open('tel:${j.buyerPhone}'),
                ),
        );
      case 'WAIT_FOR_PICKUP':
      case 'WAIT_FOR_DELIVERY_TO_BUYER':
        return _headline(
          j.nextAction == 'WAIT_FOR_PICKUP' ? SellArt.courier : SellArt.parcel,
          j.nextAction == 'WAIT_FOR_PICKUP'
              ? 'Pickup scheduled'
              : 'Your phone is on its way',
          j.pickupDate != null
              ? 'Keep your phone ready on ${_day(j.pickupDate)} (${j.pickupWindow ?? ''}).'
              : 'Keep your phone ready.',
          extra: Column(
            children: <Widget>[
              _courier(j),
              if (j.storeDeal) ...<Widget>[
                SizedBox(height: 10.h),
                _dealUpiCard(j),
              ],
            ],
          ),
        );
      case 'WAIT_FOR_INSPECTION':
        return _headline(
          SellArt.check,
          'Your phone is being checked',
          j.storeDeal
              ? (j.fulfilmentMode == 'PICKUP'
                  ? 'The buyer is checking it. If the price changes for any problem, you decide here.'
                  : 'The buyer is checking it at the store. If the price changes, you decide here.')
              : 'The buyer is inspecting it. This usually takes a few hours.',
          next: j.storeDeal
              ? 'If it is as you described, the buyer pays you the full price.'
              : null,
          extra: j.storeDeal ? _dealUpiCard(j) : null,
        );
      case 'GET_PAID_DIRECT':
        return _headline(
          SellArt.cash,
          'Get paid ${inr(j.amountDue ?? j.agreedPrice ?? 0)} by UPI',
          'Your phone is checked and the price is agreed. The buyer now pays you directly, so keep your UPI ID below up to date.',
          tone: SellTone.good,
          next: 'You see the payment in your UPI app. Then the sale is done.',
          extra: _dealUpiCard(j),
        );
      case 'GET_PAID_AT_STORE':
        return _headline(
          SellArt.cash,
          'Get paid ${inr(j.amountDue ?? j.agreedPrice ?? 0)} at the store',
          'Your phone is approved. The buyer pays you now, by UPI or cash. Check the money has reached you before you hand over the phone.',
          tone: SellTone.good,
          next:
              'The buyer takes a selfie with you and the phone. Then the sale is done.',
          extra: _dealUpiCard(j),
        );
      case 'DECIDE_FINAL_PRICE':
        return _priceChange(j);
      case 'CHOOSE_PAYOUT':
        return _payoutForm(j);
      case 'PAYOUT_PROCESSING':
        return _headline(
          SellArt.paid,
          'Payment on its way',
          '${inr(j.payoutAmount ?? 0)} is being sent to ${j.payoutDisplay ?? 'you'}. It usually reaches you within a few hours.',
          tone: SellTone.good,
        );
      case 'DONE':
        return _success(j);
      case 'DEVICE_RETURNING':
        return _headline(
          SellArt.parcel,
          'Your phone is coming back',
          'This sale did not go through. The buyer will return your phone.',
          tone: SellTone.warn,
        );
      default:
        return _headline(
          SellArt.shield,
          'This sale is closed',
          j.status == 'REJECTED' ? 'It was declined.' : 'Nothing more to do.',
          tone: SellTone.warn,
          button: SellButton(
            'Sell another phone',
            onPressed: () => context.go('/sell/new'),
          ),
        );
    }
  }

  Widget _headline(
    String art,
    String title,
    String body, {
    Widget? button,
    Widget? extra,
    String? next,
    SellTone tone = SellTone.info,
  }) {
    final String n = switch (art) {
      SellArt.looking =>
        'When a buyer makes an offer, we send you a notification.',
      SellArt.deal => 'Next, choose how to hand over your phone.',
      SellArt.wait =>
        'As soon as the payment is safe with Dealkr, we book the pickup.',
      SellArt.courier => 'After pickup, the buyer checks your phone.',
      SellArt.pin => 'The buyer checks your phone, then you get paid.',
      SellArt.parcel => 'The buyer checks your phone when it arrives.',
      SellArt.check => 'If it is as you described, you get the full price.',
      SellArt.paid => 'Nothing to do. We will tell you when it arrives.',
      _ => 'You can sell a phone again whenever you like.',
    };
    return SellGuideCard(
      guide: SellGuide(
        art: art,
        title: title,
        now: body,
        next: next ?? n,
        tone: tone,
        needsAction: button != null && tone == SellTone.good,
      ),
      child: (extra == null && button == null)
          ? null
          : Column(
              children: <Widget>[
                if (extra != null) extra,
                if (extra != null && button != null) SizedBox(height: 10.h),
                if (button != null) button,
              ],
            ),
    );
  }

  /// What to do at the face-to-face meeting, in the order it happens.
  static const Set<String> _beforeHandover = <String>{
    'WAIT_FOR_PICKUP_SLOT', 'WAIT_FOR_PICKUP', 'DROP_OFF_DEVICE', //
    'VISIT_STORE', 'MEET_BUYER',
  };

  Widget _lockReminder() => SellCard(
        child: Row(children: <Widget>[
          Image.asset(qcAsset('icloud_lock'), width: 52.w, height: 52.w),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Remove your accounts first', style: sellHead(14.5)),
                Text(
                  'Back up, then sign out of iCloud / Find My or your Google account. The buyer cannot approve a locked phone. Take out your SIM and memory card.',
                  style: sellBody(12.5),
                ),
              ],
            ),
          ),
        ]),
      );

  Widget _meetingChecklist() => Padding(
        padding: EdgeInsets.only(top: 12.h),
        child: Column(
          children: <Widget>[
            _checkRow(Icons.badge_rounded,
                'Carry a photo ID and your phone\'s charger'),
            _checkRow(Icons.payments_rounded,
                'Check the money (UPI or cash) before you hand over the phone'),
            _checkRow(Icons.photo_camera_front_rounded,
                'Take a selfie together holding the phone. The buyer uploads it'),
          ],
        ),
      );

  Widget _checkRow(IconData icon, String text) => Padding(
        padding: EdgeInsets.only(bottom: 8.h),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // On the navy card: gold icon, white text.
            Icon(icon, size: 20.sp, color: kSellGold),
            SizedBox(width: 10.w),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                    fontSize: 13.sp,
                    height: 1.35,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.96)),
              ),
            ),
          ],
        ),
      );

  Widget _courier(SellJourney j) {
    if (j.courier == null && j.awb == null && j.trackingUrl == null) {
      return const SizedBox.shrink();
    }
    return Container(
      padding: EdgeInsets.all(10.w),
      decoration: BoxDecoration(
        color: ReturnColors.indigoSoft,
        borderRadius: BorderRadius.circular(10.r),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.local_shipping_outlined,
            color: ReturnColors.indigo,
            size: 20.sp,
          ),
          SizedBox(width: 8.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  j.courier ?? 'Courier',
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontFamily: RT.head,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (j.awb != null)
                  Text(
                    'AWB ${j.awb}',
                    style: TextStyle(
                      fontSize: 11.5.sp,
                      color: ReturnColors.muted,
                    ),
                  ),
              ],
            ),
          ),
          if (j.trackingUrl != null)
            TextButton(
              onPressed: () => _open(j.trackingUrl!),
              child: const Text('Track'),
            ),
        ],
      ),
    );
  }

  Widget _priceChange(SellJourney j) {
    final double was = j.originalPrice ?? j.agreedPrice ?? 0;
    final double now = j.finalValuation ?? was;
    return SellCard(
      border: ReturnColors.amber.withValues(alpha: 0.5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'The buyer revised the price',
            style: TextStyle(
              fontSize: 16.sp,
              fontFamily: RT.head,
              fontWeight: FontWeight.w900,
              color: ReturnColors.ink,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            'After checking your phone, the price changed.',
            style: TextStyle(fontSize: 13.sp, color: ReturnColors.muted),
          ),
          SizedBox(height: 12.h),
          Row(
            children: <Widget>[
              Expanded(child: _price('Offered', inr(was), strike: true)),
              Icon(
                Icons.arrow_forward_rounded,
                color: ReturnColors.muted,
                size: 20.sp,
              ),
              Expanded(child: _price('New price', inr(now), strong: true)),
            ],
          ),
          SizedBox(height: 14.h),
          SellButton(
            'Accept ${inr(now)}',
            busy: _busy,
            onPressed: () => _decide(true),
          ),
          SizedBox(height: 8.h),
          SellButton(
            'Decline and get my phone back',
            outlined: true,
            danger: true,
            onPressed: _busy ? null : () => _decide(false),
          ),
        ],
      ),
    );
  }

  Widget _price(
    String label,
    String value, {
    bool strike = false,
    bool strong = false,
  }) =>
      Column(
        children: <Widget>[
          Text(
            label,
            style: TextStyle(fontSize: 11.5.sp, color: ReturnColors.muted),
          ),
          SizedBox(height: 2.h),
          Text(
            value,
            style: TextStyle(
              fontSize: strong ? 22.sp : 17.sp,
              fontFamily: RT.head,
              fontWeight: FontWeight.w900,
              color: strong ? ReturnColors.ink : ReturnColors.muted,
              decoration: strike ? TextDecoration.lineThrough : null,
            ),
          ),
        ],
      );

  Widget _payoutForm(SellJourney j) {
    final List<PayoutOption> opts = j.payoutOptions
        .where((PayoutOption o) => o.method != 'WALLET' || o.enabled)
        .toList();
    if (opts.isNotEmpty &&
        !opts.any((PayoutOption o) => o.method == _method && o.enabled)) {
      _method = opts
          .firstWhere((PayoutOption o) => o.enabled, orElse: () => opts.first)
          .method;
    }
    return SellCard(
      border: ReturnColors.green.withValues(alpha: 0.4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.verified_rounded,
                color: ReturnColors.green,
                size: 24.sp,
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  'Your phone is approved',
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontFamily: RT.head,
                    fontWeight: FontWeight.w900,
                    color: ReturnColors.ink,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 6.h),
          Text(
            'You will receive ${inr(j.payoutAmount ?? j.agreedPrice ?? 0)}. Choose how you want to be paid.',
            style: TextStyle(
              fontSize: 13.sp,
              height: 1.4,
              color: ReturnColors.muted,
            ),
          ),
          SizedBox(height: 12.h),
          ...opts.map((PayoutOption o) {
            final bool sel = _method == o.method;
            return Padding(
              padding: EdgeInsets.only(bottom: 8.h),
              child: InkWell(
                borderRadius: BorderRadius.circular(12.r),
                onTap:
                    o.enabled ? () => setState(() => _method = o.method) : null,
                child: Container(
                  padding: EdgeInsets.all(12.w),
                  decoration: BoxDecoration(
                    color: !o.enabled
                        ? ReturnColors.line.withValues(alpha: 0.3)
                        : sel
                            ? ReturnColors.indigoSoft
                            : Colors.white,
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: sel ? ReturnColors.indigo : ReturnColors.line,
                      width: sel ? 1.6 : 1,
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        switch (o.method) {
                          'UPI' => Icons.bolt_rounded,
                          'BANK' => Icons.account_balance_rounded,
                          _ => Icons.account_balance_wallet_rounded
                        },
                        color: sel ? ReturnColors.indigo : ReturnColors.muted,
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              o.label,
                              style: TextStyle(
                                fontSize: 14.sp,
                                fontFamily: RT.head,
                                fontWeight: FontWeight.w800,
                                color: o.enabled
                                    ? ReturnColors.ink
                                    : ReturnColors.muted,
                              ),
                            ),
                            Text(
                              o.hint,
                              style: TextStyle(
                                fontSize: 11.5.sp,
                                color: ReturnColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        sel
                            ? Icons.radio_button_checked_rounded
                            : Icons.radio_button_off_rounded,
                        color: sel ? ReturnColors.indigo : ReturnColors.muted,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
          if (_method == 'UPI') ...<Widget>[
            SizedBox(height: 6.h),
            TextField(
              controller: _upi,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: 'UPI ID',
                hintText: 'name@bank',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
              ),
            ),
          ],
          if (_method == 'BANK') ...<Widget>[
            SizedBox(height: 6.h),
            _field(_holder, 'Account holder name'),
            _field(_acc, 'Account number', digits: true),
            _field(_acc2, 'Confirm account number', digits: true),
            _field(_ifsc, 'IFSC code', caps: true),
          ],
          SizedBox(height: 12.h),
          SellButton(
            _method == 'WALLET'
                ? 'Add to my wallet'
                : 'Get ${inr(j.payoutAmount ?? j.agreedPrice ?? 0)}',
            busy: _busy,
            onPressed: _sendPayout,
          ),
          SizedBox(height: 8.h),
          Text(
            'Your payment details are stored encrypted and only used to pay you for this sale.',
            style: TextStyle(fontSize: 11.sp, color: ReturnColors.muted),
          ),
        ],
      ),
    );
  }

  Widget _field(
    TextEditingController c,
    String label, {
    bool digits = false,
    bool caps = false,
  }) =>
      Padding(
        padding: EdgeInsets.only(bottom: 10.h),
        child: TextField(
          controller: c,
          keyboardType: digits ? TextInputType.number : TextInputType.text,
          textCapitalization:
              caps ? TextCapitalization.characters : TextCapitalization.words,
          inputFormatters: digits
              ? <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly]
              : null,
          decoration: InputDecoration(
            labelText: label,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.r),
            ),
          ),
        ),
      );

  Widget _success(SellJourney j) => SellCard(
        border: ReturnColors.green.withValues(alpha: 0.5),
        tint: ReturnColors.greenSoft,
        child: Column(
          children: <Widget>[
            Icon(
              Icons.check_circle_rounded,
              color: ReturnColors.green,
              size: 54.sp,
            ),
            SizedBox(height: 8.h),
            Text(
              j.dealMethod != null ? 'Deal completed' : 'Payment successful',
              style: TextStyle(
                fontSize: 18.sp,
                fontFamily: RT.head,
                fontWeight: FontWeight.w900,
                color: ReturnColors.green,
              ),
            ),
            SizedBox(height: 4.h),
            Text(
              inr(j.payoutAmount ?? 0),
              style: TextStyle(
                fontSize: 30.sp,
                fontFamily: RT.head,
                fontWeight: FontWeight.w900,
                color: ReturnColors.ink,
              ),
            ),
            SizedBox(height: 6.h),
            if (j.dealMethod != null)
              Text(
                j.dealMethod == 'UPI' ? 'Paid by UPI' : 'Paid in cash',
                style: TextStyle(fontSize: 13.sp, color: ReturnColors.muted),
              )
            else if (j.payoutDisplay != null)
              Text(
                'Sent to ${j.payoutDisplay}',
                style: TextStyle(fontSize: 13.sp, color: ReturnColors.muted),
              ),
            if (j.dealReference != null)
              Text(
                'UPI reference ${j.dealReference}',
                style: TextStyle(fontSize: 12.sp, color: ReturnColors.muted),
              ),
            if (j.payoutRef != null)
              Text(
                'Reference ${j.payoutRef}',
                style: TextStyle(fontSize: 12.sp, color: ReturnColors.muted),
              ),
            if (j.paidAt != null)
              Text(
                returnDate(j.paidAt),
                style: TextStyle(fontSize: 12.sp, color: ReturnColors.muted),
              ),
            SizedBox(height: 14.h),
            SellButton('Back to home', onPressed: () => context.go('/home')),
          ],
        ),
      );
}

/// The vendor to chat with: the accepted offer's buyer, else the only buyer; null = let the customer choose.
String? pickSellChatVendor(List<SellThreadSummary> threads) {
  for (final SellThreadSummary t in threads) {
    if (t.offerStatus == 'ACCEPTED') return t.vendorId;
  }
  return threads.length == 1 ? threads.first.vendorId : null;
}
