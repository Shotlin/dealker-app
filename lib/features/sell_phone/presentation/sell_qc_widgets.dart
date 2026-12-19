import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:dealker_app/features/sell_phone/data/qc_models.dart';
import 'package:dealker_app/features/sell_phone/presentation/sell_ui.dart';

String qcAsset(String icon) => 'assets/qc/$icon.png';

Widget _icon(String icon, double size) => Image.asset(qcAsset(icon),
    width: size,
    height: size,
    errorBuilder: (_, __, ___) => SizedBox(width: size, height: size));

/// The buyer's inspection, as the seller sees it: problems first-class, passed groups folded away.
class SellQcResultCard extends StatelessWidget {
  const SellQcResultCard(this.result, {super.key});
  final QcResult result;

  @override
  Widget build(BuildContext context) => SellCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(children: <Widget>[
              _icon('qc_done', 52.w),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Device check report', style: sellHead(17)),
                    Text(
                      <String>[
                        '${result.passed} passed',
                        '${result.failed} to note',
                        if (result.batteryHealth != null)
                          'battery ${result.batteryHealth}%',
                        if (result.imeiVerified == true) 'IMEI verified',
                        if (result.imeiVerified == false) 'IMEI did not match',
                      ].join(' · '),
                      style: sellBody(12.5),
                    ),
                  ],
                ),
              ),
            ]),
            if (result.deductions.isNotEmpty) ...<Widget>[
              SizedBox(height: 10.h),
              Text('Why the price changed', style: sellHead(14)),
              for (final String d in result.deductions)
                Text('• $d', style: sellBody(13)),
            ],
            if ((result.remarks ?? '').isNotEmpty) ...<Widget>[
              SizedBox(height: 8.h),
              Text('Buyer’s note: ${result.remarks}', style: sellBody(13)),
            ],
            for (final QcResultSection s in result.sections)
              Material(
                type: MaterialType.transparency,
                child: ExpansionTile(
                  shape: const Border(),
                  tilePadding: EdgeInsets.zero,
                  initiallyExpanded:
                      s.items.any((QcResultItem i) => i.ok == false),
                  title: Text(s.title, style: sellHead(14)),
                  children: <Widget>[
                    for (final QcResultItem i in s.items) _row(i)
                  ],
                ),
              ),
          ],
        ),
      );

  Widget _row(QcResultItem i) => Padding(
        padding: EdgeInsets.only(bottom: 8.h),
        child: Row(children: <Widget>[
          _icon(i.icon, 36.w),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(i.label, style: sellHead(13)),
                Text(
                  i.sellerSaid == null
                      ? i.value
                      : '${i.value} · you said “${i.sellerSaid}”',
                  style: sellBody(12,
                      color: i.ok == false
                          ? ReturnColors.red
                          : ReturnColors.muted),
                ),
              ],
            ),
          ),
          Icon(
            i.ok == null
                ? Icons.remove_circle_outline
                : i.ok!
                    ? Icons.check_circle
                    : Icons.cancel,
            size: 18.sp,
            color: i.ok == null
                ? ReturnColors.muted
                : i.ok!
                    ? ReturnColors.green
                    : ReturnColors.red,
          ),
        ]),
      );
}

/// The full phone check in the sell form (optional in the repair form). Answers are written into [answers].
/// When [required], every question must be answered before "Done", and "All good" fills in the good answer for each.
class SellSelfCheckScreen extends StatefulWidget {
  const SellSelfCheckScreen(
      {required this.sections,
      required this.answers,
      this.required = false,
      bool? allGood,
      super.key})
      : allGood = allGood ?? required;
  final List<QcSection> sections;
  final Map<String, String> answers;
  final bool required;

  /// Offers the "All good" button. Defaults to [required]; the optional repair check turns it on too.
  final bool allGood;

  @override
  State<SellSelfCheckScreen> createState() => _SellSelfCheckScreenState();
}

class _SellSelfCheckScreenState extends State<SellSelfCheckScreen> {
  int get _left => <QcCheck>[
        for (final QcSection s in widget.sections) ...s.checks
      ].where((QcCheck c) => !widget.answers.containsKey(c.key)).length;

  /// Every question gets its good answer; the seller then changes only what is wrong.
  void _allGood() => setState(() {
        for (final QcSection s in widget.sections) {
          for (final QcCheck c in s.checks) {
            for (final QcOption o in c.options) {
              if (o.ok == true) {
                widget.answers[c.key] = o.value;
                break;
              }
            }
          }
        }
      });

  @override
  Widget build(BuildContext context) => SellScaffold(
        title: 'Check your phone',
        bottom: SellButton(
            widget.required && _left > 0 ? '$_left left to answer' : 'Done',
            onPressed: widget.required && _left > 0
                ? null
                : () => Navigator.pop(context)),
        child: ListView(
          padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 24.h),
          children: <Widget>[
            Text(
              widget.required
                  ? 'Answer every question. Telling the buyer about a problem now means no surprise price cut later.'
                  : 'Answer what you can. Telling the buyer about a problem now means no surprise price cut later.',
              style: sellBody(13.5),
            ),
            if (widget.allGood) ...<Widget>[
              SizedBox(height: 12.h),
              OutlinedButton.icon(
                key: const ValueKey<String>('self-check-all-good'),
                onPressed: _allGood,
                icon: const Icon(Icons.done_all),
                label: const Text('All good - nothing is wrong'),
              ),
            ],
            for (final QcSection s in widget.sections) ...<Widget>[
              SizedBox(height: 16.h),
              Text(s.title, style: sellHead(16)),
              for (final QcCheck c in s.checks) _check(c),
            ],
          ],
        ),
      );

  Widget _check(QcCheck c) => Padding(
        padding: EdgeInsets.only(top: 10.h),
        child: SellCard(
          padding: EdgeInsets.all(12.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(children: <Widget>[
                _icon(c.icon, 48.w),
                SizedBox(width: 10.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(c.label, style: sellHead(14)),
                      Text(c.hint, style: sellBody(12)),
                    ],
                  ),
                ),
              ]),
              SizedBox(height: 8.h),
              Wrap(spacing: 8.w, children: <Widget>[
                for (final QcOption o in c.options)
                  ChoiceChip(
                    label: Text(o.label),
                    selected: widget.answers[c.key] == o.value,
                    showCheckmark: false,
                    backgroundColor: Colors.white,
                    selectedColor:
                        (o.ok == false ? ReturnColors.red : ReturnColors.indigo)
                            .withValues(alpha: 0.14),
                    // tapping the chosen answer again clears it
                    onSelected: (bool on) => setState(() => on
                        ? widget.answers[c.key] = o.value
                        : widget.answers.remove(c.key)),
                  ),
              ]),
            ],
          ),
        ),
      );
}
