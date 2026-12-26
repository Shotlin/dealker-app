import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dealker_app/core/utils/app_toast.dart';
import 'package:dealker_app/features/cart/domain/entities/bill_summary_entity.dart';
import 'package:dealker_app/features/cart/presentation/providers/cart_enhancement_providers.dart';
import 'package:dealker_app/features/exchange/data/exchange_repository.dart';
import 'package:dealker_app/features/exchange/presentation/exchange_providers.dart';

const Color _ink = Color(0xFF001F5F);
const Color _body = Color(0xFF4B5873);
const Color _red = Color(0xFFC62828);

/// White box on the cart and checkout: an exchange the customer added is not usable for the chosen address (or is no
/// longer offered). The credit is already out of the bill; the exchange stays saved, so picking an address near the
/// seller brings it back by itself. The words come from the server.
class ExchangeBlockedBox extends ConsumerStatefulWidget {
  const ExchangeBlockedBox({
    required this.blocked,
    required this.onChangeAddress,
    super.key,
  });

  final List<ExchangeBlocked> blocked;
  final VoidCallback onChangeAddress;

  @override
  ConsumerState<ExchangeBlockedBox> createState() => _ExchangeBlockedBoxState();
}

class _ExchangeBlockedBoxState extends ConsumerState<ExchangeBlockedBox> {
  String? _removing;

  Future<void> _remove(ExchangeBlocked x) async {
    if (_removing != null) return;
    setState(() => _removing = x.productId);
    try {
      await ref.read(exchangeRepositoryProvider).remove(x.productId);
      ref
        ..invalidate(appliedExchangeProvider(x.productId))
        ..invalidate(billSummaryProvider);
    } catch (e) {
      if (mounted) AppToast.show(context, ExchangeRepository.errorMessage(e));
    } finally {
      if (mounted) setState(() => _removing = null);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (final (int i, ExchangeBlocked x) in widget.blocked.indexed)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
              child: _box(x),
            ),
        ],
      );

  Widget _box(ExchangeBlocked x) => Semantics(
        liveRegion: true,
        container: true,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE3E8F2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    x.addressIssue
                        ? Icons.location_off_rounded
                        : Icons.info_rounded,
                    color: _red,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          x.title,
                          style: const TextStyle(
                            fontSize: 15,
                            height: 1.25,
                            fontWeight: FontWeight.w800,
                            color: _ink,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          x.message,
                          style: const TextStyle(
                              fontSize: 13, height: 1.4, color: _body),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          x.deviceName.isEmpty
                              ? 'The exchange discount is not in your total.'
                              : 'The discount for your ${x.deviceName} is not in your total.',
                          style: const TextStyle(
                            fontSize: 13,
                            height: 1.4,
                            fontWeight: FontWeight.w600,
                            color: _body,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(left: 20),
                child: Wrap(
                  children: <Widget>[
                    if (x.addressIssue)
                      TextButton(
                        onPressed: widget.onChangeAddress,
                        style: TextButton.styleFrom(foregroundColor: _ink),
                        child: const Text('Change address'),
                      ),
                    TextButton(
                      onPressed: _removing == null ? () => _remove(x) : null,
                      style: TextButton.styleFrom(foregroundColor: _body),
                      child: Text(_removing == x.productId
                          ? 'Removing…'
                          : 'Remove exchange'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}
