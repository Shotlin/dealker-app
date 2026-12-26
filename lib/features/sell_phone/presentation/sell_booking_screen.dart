import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:dealker_app/routing/route_names.dart';
import 'package:dealker_app/features/sell_phone/presentation/sell_status_screen.dart';
import 'package:dealker_app/shared/widgets/loading/dealker_page_loader.dart';
import 'package:dealker_app/core/utils/app_toast.dart';
import 'package:dealker_app/features/addresses/domain/entities/address_entity.dart';
import 'package:dealker_app/features/addresses/presentation/providers/address_provider.dart';
import 'package:dealker_app/features/sell_phone/data/sell_models.dart';
import 'package:dealker_app/features/sell_phone/data/sell_repository.dart';
import 'package:dealker_app/features/sell_phone/presentation/sell_providers.dart';
import 'package:dealker_app/core/theme/repair_tokens.dart';
import 'package:dealker_app/features/sell_phone/presentation/sell_ui.dart';

/// After accepting an offer: home pickup (address, day, time window) or drop-off at the buyer's store.
class SellBookingScreen extends ConsumerStatefulWidget {
  const SellBookingScreen({required this.requestId, super.key});
  final String requestId;

  @override
  ConsumerState<SellBookingScreen> createState() => _SellBookingScreenState();
}

class _SellBookingScreenState extends ConsumerState<SellBookingScreen> {
  String _mode = 'PICKUP';
  String? _addressId;
  DateTime _date = DateTime.now().add(const Duration(days: 1));
  String? _window;
  final TextEditingController _note = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final DateTime now = DateTime.now();
    final DateTime? d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: now,
      lastDate: now.add(const Duration(days: 14)),
    );
    if (d != null) setState(() => _date = d);
  }

  /// Opens the address form; the address just added becomes the chosen one.
  Future<void> _addAddress(List<AddressEntity> before) async {
    final Set<String> known = before.map((AddressEntity a) => a.id).toSet();
    final bool? added = await context.push<bool>(RouteNames.addAddress);
    if (added != true || !mounted) return;
    try {
      final List<AddressEntity> now = await ref.read(addressProvider.future);
      final AddressEntity? fresh =
          now.where((AddressEntity a) => !known.contains(a.id)).firstOrNull;
      if (fresh != null && mounted) setState(() => _addressId = fresh.id);
    } catch (_) {
      // The list shows its own error; nothing to select.
    }
  }

  bool get _needsAddress => _mode == 'PICKUP' || _mode == 'MEET_UP';
  bool get _faceToFace => _mode == 'IN_STORE' || _mode == 'MEET_UP';

  Future<void> _confirm(SellConfig cfg) async {
    if (_needsAddress) {
      if (_addressId == null) {
        AppToast.show(
          context,
          _mode == 'PICKUP'
              ? 'Choose the address we should collect the phone from'
              : 'Choose the address where you can meet the buyer',
        );
        return;
      }
      if (_window == null) {
        AppToast.show(
          context,
          _mode == 'PICKUP' ? 'Choose a pickup time' : 'Choose a time to meet',
        );
        return;
      }
    }
    setState(() => _busy = true);
    try {
      if (_needsAddress) {
        // Check the choice against the server's current list so a stale
        // cached address never reaches the API.
        final fresh = await ref.read(getAddressesUseCaseProvider).call();
        final List<AddressEntity>? current =
            fresh.fold((_) => null, (List<AddressEntity> l) => l);
        if (current != null && !current.any((a) => a.id == _addressId)) {
          ref.invalidate(addressProvider);
          if (mounted) {
            setState(() => _addressId = null);
            AppToast.show(
              context,
              'Your saved addresses changed. Please choose the address again.',
            );
          }
          return;
        }
      }
      await ref
          .read(sellRepositoryProvider)
          .bookFulfilment(widget.requestId, <String, dynamic>{
        'fulfilment': _mode,
        if (_needsAddress) ...<String, dynamic>{
          'addressId': _addressId,
          'date': DateFormat('yyyy-MM-dd').format(_date),
          'window': _window,
        } else
          'date': DateFormat('yyyy-MM-dd').format(_date),
        if (_note.text.trim().isNotEmpty) 'note': _note.text.trim(),
      });
      ref.invalidate(sellJourneyProvider(widget.requestId));
      ref.invalidate(mySalesProvider);
      if (mounted) context.go('/sell/${widget.requestId}');
    } catch (e) {
      if (mounted) AppToast.show(context, sellErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<SellConfig> cfg = ref.watch(sellConfigProvider);
    final AsyncValue<SellJourney> j =
        ref.watch(sellJourneyProvider(widget.requestId));
    final AsyncValue<List<AddressEntity>> addresses =
        ref.watch(addressProvider);
    // Nothing to book until the buyer has confirmed: the sale page shows the waiting screen.
    if (j.asData?.value.awaitingVendor ?? false) {
      return SellStatusScreen(requestId: widget.requestId);
    }
    return SellScaffold(
      title: 'How to hand over your phone',
      onBack: () => context.go('/sell/${widget.requestId}'),
      bottom: SellButton(
        switch (_mode) {
          'PICKUP' => 'Request pickup',
          'IN_STORE' => 'Confirm store visit',
          'MEET_UP' => 'Confirm meet-up',
          _ => 'Confirm drop-off',
        },
        busy: _busy,
        onPressed: cfg.hasValue ? () => _confirm(cfg.requireValue) : null,
      ),
      child: cfg.when(
        loading: () => const DealkerPageLoader(),
        error: (Object e, _) => Center(child: Text(sellErrorMessage(e))),
        data: (SellConfig c) {
          final SellJourney? jr = j.asData?.value;
          if (_mode == 'PICKUP' && !c.pickupEnabled && c.dropoffEnabled) {
            _mode = 'DROP_OFF';
          }
          return ListView(
            padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 28.h),
            children: <Widget>[
              SellCard(
                tint: ReturnColors.greenSoft,
                border: ReturnColors.green.withValues(alpha: 0.35),
                child: Row(
                  children: <Widget>[
                    Icon(
                      Icons.check_circle_rounded,
                      color: ReturnColors.green,
                      size: 26.sp,
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Offer accepted',
                            style: TextStyle(
                              fontSize: 14.sp,
                              fontFamily: RT.head,
                              fontWeight: FontWeight.w800,
                              color: ReturnColors.green,
                            ),
                          ),
                          if (jr?.agreedPrice != null)
                            Text(
                              '${inr(jr!.agreedPrice!)}${jr.buyerName != null ? ' from ${jr.buyerName}' : ''}',
                              style: TextStyle(
                                fontSize: 12.5.sp,
                                color: ReturnColors.ink,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 16.h),
              const SellHeading('Choose how you want to sell'),
              if (c.pickupEnabled)
                _modeTile(
                  'PICKUP',
                  Icons.local_shipping_rounded,
                  'Home pickup',
                  'A courier collects it from your address.',
                ),
              if (c.dropoffEnabled)
                _modeTile(
                  'DROP_OFF',
                  Icons.storefront_rounded,
                  'Drop at the buyer\'s store',
                  'Take it to the shop. The buyer checks it, then pays you there by UPI or cash. No waiting for Dealkr.',
                ),
              _modeTile(
                'IN_STORE',
                Icons.handshake_rounded,
                'Visit the buyer\'s store',
                'Sell face to face at the shop. Get paid on the spot by UPI or cash.',
              ),
              _modeTile(
                'MEET_UP',
                Icons.directions_walk_rounded,
                'Meet the buyer in person',
                'The buyer comes to you. Get paid on the spot by UPI or cash.',
              ),
              SizedBox(height: 14.h),
              if (_needsAddress) ...<Widget>[
                Text(
                  _mode == 'PICKUP' ? 'Pickup address' : 'Where can you meet?',
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontFamily: RT.head,
                    fontWeight: FontWeight.w800,
                    color: ReturnColors.ink,
                  ),
                ),
                SizedBox(height: 8.h),
                addresses.when(
                  loading: () => const LinearProgressIndicator(
                    color: ReturnColors.indigo,
                  ),
                  error: (Object e, _) => const SellInlineMessage(
                    'Could not load your saved addresses.',
                    tone: SellTone.bad,
                  ),
                  data: (List<AddressEntity> list) {
                    if (list.isEmpty) {
                      return Column(
                        children: <Widget>[
                          const SellInlineMessage(
                            'Add an address so we know where to collect the phone.',
                            tone: SellTone.warn,
                          ),
                          SizedBox(height: 8.h),
                          SellButton(
                            'Add an address',
                            outlined: true,
                            onPressed: () => _addAddress(list),
                          ),
                        ],
                      );
                    }
                    // Re-resolve on every build: the list shows the cached
                    // addresses first and is then refreshed from the server,
                    // so a previously chosen id may no longer exist.
                    _addressId = (list.firstWhere(
                      (AddressEntity a) => a.id == _addressId,
                      orElse: () => list.firstWhere(
                        (AddressEntity a) => a.isDefault,
                        orElse: () => list.first,
                      ),
                    )).id;
                    return Column(
                      children: <Widget>[
                        ...list.map((AddressEntity a) {
                          final bool sel = a.id == _addressId;
                          return Padding(
                            padding: EdgeInsets.only(bottom: 8.h),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12.r),
                              onTap: () => setState(() => _addressId = a.id),
                              child: Container(
                                padding: EdgeInsets.all(12.w),
                                decoration: BoxDecoration(
                                  color: sel
                                      ? ReturnColors.indigoSoft
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(12.r),
                                  border: Border.all(
                                    color: sel
                                        ? ReturnColors.indigo
                                        : ReturnColors.line,
                                    width: sel ? 1.6 : 1,
                                  ),
                                ),
                                child: Row(
                                  children: <Widget>[
                                    Icon(
                                      sel
                                          ? Icons.radio_button_checked_rounded
                                          : Icons.radio_button_off_rounded,
                                      color: sel
                                          ? ReturnColors.indigo
                                          : ReturnColors.muted,
                                    ),
                                    SizedBox(width: 10.w),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Text(
                                            a.label,
                                            style: TextStyle(
                                              fontSize: 13.sp,
                                              fontFamily: RT.head,
                                              fontWeight: FontWeight.w800,
                                              color: ReturnColors.ink,
                                            ),
                                          ),
                                          Text(
                                            '${a.addressLine1}${a.addressLine2 != null && a.addressLine2!.isNotEmpty ? ', ${a.addressLine2}' : ''}, ${a.city} - ${a.pincode}',
                                            style: TextStyle(
                                              fontSize: 12.sp,
                                              height: 1.3,
                                              color: ReturnColors.muted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                        SellButton(
                          'Add new address',
                          outlined: true,
                          onPressed: () => _addAddress(list),
                        ),
                      ],
                    );
                  },
                ),
                SizedBox(height: 10.h),
                Text(
                  _mode == 'PICKUP'
                      ? 'Pickup date & time'
                      : 'Meeting date & time',
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontFamily: RT.head,
                    fontWeight: FontWeight.w800,
                    color: ReturnColors.ink,
                  ),
                ),
                SizedBox(height: 8.h),
                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(12.r),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 13.h,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(color: ReturnColors.line),
                    ),
                    child: Row(
                      children: <Widget>[
                        const Icon(
                          Icons.calendar_today_rounded,
                          color: ReturnColors.indigo,
                          size: 20,
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: Text(
                            DateFormat('EEE, d MMM yyyy').format(_date),
                            style: TextStyle(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.expand_more_rounded,
                          color: ReturnColors.muted,
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 10.h),
                Wrap(
                  spacing: 8.w,
                  runSpacing: 8.h,
                  children: c.pickupWindows
                      .map(
                        (String w) => SellChoice(
                          label: w,
                          selected: _window == w,
                          onTap: () => setState(() => _window = w),
                        ),
                      )
                      .toList(),
                ),
                SizedBox(height: 12.h),
                TextField(
                  controller: _note,
                  maxLength: 300,
                  decoration: InputDecoration(
                    labelText: _mode == 'PICKUP'
                        ? 'Note for the pickup (optional)'
                        : 'Note for the buyer (optional)',
                    hintText: _mode == 'PICKUP'
                        ? 'Please call before coming'
                        : 'Near the main gate, call when you arrive',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                ),
              ] else if (_mode == 'IN_STORE')
                const SellInlineMessage(
                  'After you confirm, the buyer\'s store address appears on your sale screen. Take the phone, its charger and a photo ID.',
                  icon: Icons.storefront_rounded,
                )
              else
                const SellInlineMessage(
                  'The buyer will contact you to meet. Once you confirm, you will see their phone number on your sale screen.',
                  icon: Icons.storefront_rounded,
                ),
              SizedBox(height: 14.h),
              if (_faceToFace)
                const SellInlineMessage(
                  'The buyer pays you directly, by UPI or cash. They must upload a selfie of both of you holding the phone (and the UPI screenshot if paid by UPI). Check the money before you hand over the phone.',
                  tone: SellTone.good,
                  icon: Icons.verified_user_rounded,
                )
              else if (_mode == 'DROP_OFF')
                const SellInlineMessage(
                  'The buyer checks your phone at the store, then pays you there by UPI or cash. Add your UPI ID on the next screen. Check the money has reached you before you leave the phone.',
                  tone: SellTone.good,
                  icon: Icons.storefront_rounded,
                )
              else
                const SellInlineMessage(
                  'The buyer pays Dealkr before the pickup, so your money is safe. You are paid after the phone is checked.',
                  tone: SellTone.good,
                  icon: Icons.shield_rounded,
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _modeTile(String mode, IconData icon, String title, String sub) {
    final bool sel = _mode == mode;
    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: InkWell(
        borderRadius: BorderRadius.circular(14.r),
        onTap: () => setState(() => _mode = mode),
        child: Container(
          padding: EdgeInsets.all(14.w),
          decoration: BoxDecoration(
            color: sel ? ReturnColors.indigoSoft : Colors.white,
            borderRadius: BorderRadius.circular(14.r),
            border: Border.all(
              color: sel ? ReturnColors.indigo : ReturnColors.line,
              width: sel ? 1.8 : 1,
            ),
          ),
          child: Row(
            children: <Widget>[
              Icon(
                icon,
                color: sel ? ReturnColors.indigo : ReturnColors.muted,
                size: 26.sp,
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14.5.sp,
                        fontFamily: RT.head,
                        fontWeight: FontWeight.w800,
                        color: ReturnColors.ink,
                      ),
                    ),
                    Text(
                      sub,
                      style: TextStyle(
                        fontSize: 12.sp,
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
  }
}
