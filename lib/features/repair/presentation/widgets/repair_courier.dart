import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import 'package:dealker_app/core/files/pdf_file.dart';
import 'package:dealker_app/core/theme/repair_tokens.dart';
import 'package:dealker_app/features/repair/presentation/widgets/repair_ui.dart';
import 'package:dealker_app/features/repair/repair_models.dart';
import 'package:dealker_app/features/repair/repair_providers.dart';

// Pickup label (download, pop-up) and the pickup & delivery charge, shared by the booking, tracking and payment screens.

/// Downloads the label and opens it, so the customer can print or save it. Returns an error text, or null when it worked.
Future<String?> downloadPickupLabel(WidgetRef ref, RepairRequest r) async {
  try {
    final List<int> bytes =
        await ref.read(repairApiProvider).pickupLabelPdf(r.id);
    if (bytes.isEmpty) return 'Could not load the label. Please try again.';
    final String code = r.code.replaceAll(RegExp('[^A-Za-z0-9_-]'), '_');
    final bool opened =
        await openSavedPdf(await savePdf(bytes, 'pickup-label-$code.pdf'));
    ref.invalidate(repairRequestProvider(r.id));
    return opened
        ? null
        : 'The label is saved, but this phone has no app to open a PDF.';
  } catch (_) {
    return 'Could not load the label. Check your connection and try again.';
  }
}

const List<(String, String)> _labelSteps = <(String, String)>[
  ('Download the label', 'Print it at home or at any print shop'),
  ('Pack your phone', 'Use a small box and fill the empty space'),
  ('Stick the label on the box', 'Keep the barcode flat and easy to scan'),
];

class _LabelSteps extends StatelessWidget {
  const _LabelSteps();

  @override
  Widget build(BuildContext context) => Column(
        children: <Widget>[
          for (final (int i, (String, String) s) in _labelSteps.indexed)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 26,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: RT.tint,
                      shape: BoxShape.circle,
                    ),
                    child: Text('${i + 1}', style: rtHead(13, color: RT.blue)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(s.$1, style: rtHead(14.5, w: FontWeight.w700)),
                        Text(s.$2, style: rtBody(12.5)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      );
}

/// Labels already shown in the pop-up since the app was opened (a new courier booking has a new ref).
final Set<String> _popped = <String>{};

@visibleForTesting
void resetPickupLabelPopups() => _popped.clear();

/// The pop-up that tells the customer the label is ready. Shown once per booking each time the app is opened, until downloaded.
Future<void> maybeShowPickupLabelPopup(
    BuildContext context, RepairRequest r) async {
  final RepairPickupLabel? l = r.pickupLabel;
  if (l == null || l.downloaded || !_popped.add('${r.id}|${l.ref}')) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (BuildContext _) => _LabelSheet(request: r),
  );
}

class _LabelSheet extends ConsumerStatefulWidget {
  const _LabelSheet({required this.request});

  final RepairRequest request;

  @override
  ConsumerState<_LabelSheet> createState() => _LabelSheetState();
}

class _LabelSheetState extends ConsumerState<_LabelSheet> {
  bool _busy = false;
  String? _error;

  Future<void> _download() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final String? error = await downloadPickupLabel(ref, widget.request);
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final String? courier = widget.request.pickupLabel?.courier;
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(RT.sheetRadius),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: RT.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 14),
              Image.asset('assets/sell/parcel.png', width: 104, height: 104),
              const SizedBox(height: 10),
              Text(
                'Your pickup label is ready',
                textAlign: TextAlign.center,
                style: rtHead(21),
              ),
              const SizedBox(height: 6),
              Text(
                '${courier ?? 'The courier'} will collect your phone. Stick this label on the box before the pickup.',
                textAlign: TextAlign.center,
                style: rtBody(14, h: 1.4),
              ),
              const SizedBox(height: 20),
              const _LabelSteps(),
              if (_error != null) ...<Widget>[
                const SizedBox(height: 14),
                RBand(_error!, kind: BandKind.danger),
              ],
              const SizedBox(height: 20),
              RButton(
                label: 'Download label',
                icon: PhosphorIconsBold.downloadSimple,
                loading: _busy,
                onTap: _busy ? null : _download,
              ),
              const SizedBox(height: 4),
              RLink('Later', onTap: () => Navigator.of(context).pop()),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Pickup label" on the tracking screen, from the courier booking until the phone is collected.
class RepairPickupLabelCard extends ConsumerStatefulWidget {
  const RepairPickupLabelCard({required this.request, super.key});

  final RepairRequest request;

  @override
  ConsumerState<RepairPickupLabelCard> createState() =>
      _RepairPickupLabelCardState();
}

class _RepairPickupLabelCardState extends ConsumerState<RepairPickupLabelCard> {
  bool _busy = false;
  String? _error;

  Future<void> _download() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final String? error = await downloadPickupLabel(ref, widget.request);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final RepairPickupLabel? l = widget.request.pickupLabel;
    if (l == null) return const SizedBox.shrink();
    return RCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Image.asset('assets/sell/parcel.png', width: 56, height: 56),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Pickup label', style: rtHead(16)),
                    const SizedBox(height: 2),
                    Text(
                      l.downloaded
                          ? 'Downloaded. Stick it on the box.'
                          : 'Download it and stick it on the box',
                      style: rtBody(13),
                    ),
                  ],
                ),
              ),
              if (l.downloaded)
                const PhosphorIcon(
                  PhosphorIconsFill.checkCircle,
                  size: 24,
                  color: RT.green,
                ),
            ],
          ),
          if (!l.downloaded) ...<Widget>[
            const SizedBox(height: 16),
            const _LabelSteps(),
          ],
          if (_error != null) ...<Widget>[
            const SizedBox(height: 12),
            RBand(_error!, kind: BandKind.danger),
          ],
          const SizedBox(height: 16),
          RButton(
            label: l.downloaded ? 'Open label again' : 'Download label',
            icon: PhosphorIconsBold.downloadSimple,
            outline: l.downloaded,
            loading: _busy,
            onTap: _busy ? null : _download,
          ),
        ],
      ),
    );
  }
}

String _legPrice(RepairCourierLeg l) =>
    l.customerPays ? rupees(l.amount) : 'Free';

/// Booking screen: what pickup and delivery cost, before the customer confirms.
class RepairCourierQuoteCard extends StatelessWidget {
  const RepairCourierQuoteCard({
    required this.quote,
    required this.repairPrice,
    super.key,
  });

  final RepairCourierQuote quote;
  final double repairPrice;

  @override
  Widget build(BuildContext context) => RCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('What you pay', style: rtHead(15.5)),
            const SizedBox(height: 8),
            RepairAmountRow('Repair price', rupees(repairPrice)),
            RepairAmountRow('Pickup from you', _legPrice(quote.pickup)),
            RepairAmountRow('Delivery back to you', _legPrice(quote.delivery)),
            const Divider(height: 20, color: RT.border),
            RepairAmountRow('Total', rupees(repairPrice + quote.customerTotal),
                bold: true),
            const SizedBox(height: 4),
            Text(
              quote.customerTotal > 0
                  ? 'You pay after the shop checks your phone. The pickup and delivery charge also applies if you decline the repair later.'
                  : 'You pay after the shop checks your phone.',
              style: rtBody(12, color: RT.muted, h: 1.4),
            ),
          ],
        ),
      );
}

/// Pickup / delivery lines of a bill; nothing when the server sent no charges.
List<Widget> repairCourierRows(RepairRequest r) => <Widget>[
      if (r.courierPickup != null)
        RepairAmountRow('Pickup from you', _legPrice(r.courierPickup!)),
      if (r.courierDelivery != null)
        RepairAmountRow('Delivery back to you', _legPrice(r.courierDelivery!)),
    ];

class RepairAmountRow extends StatelessWidget {
  const RepairAmountRow(this.label, this.value, {this.bold = false, super.key});

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                label,
                style: rtBody(14,
                    color: bold ? RT.ink : RT.grey,
                    w: bold ? FontWeight.w700 : FontWeight.w400),
              ),
            ),
            Text(
              value,
              style: rtHead(14.5,
                  color: value == 'Free' ? RT.green : RT.ink,
                  w: bold ? FontWeight.w800 : FontWeight.w700),
            ),
          ],
        ),
      );
}
