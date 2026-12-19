import 'package:flutter/material.dart';

/// One answered check of a device's visual QC (`checklist_report.sections[].items[]`).
class DeviceCheckItem {
  const DeviceCheckItem(
      {required this.label, required this.value, required this.icon, this.ok});
  final String label;
  final String value;
  final String icon;

  /// true good, false a problem, null not applicable.
  final bool? ok;
}

class DeviceCheckSectionData {
  const DeviceCheckSectionData(this.title, this.items);
  final String title;
  final List<DeviceCheckItem> items;
}

/// The server's `checklist_report` / `checklistReport` for one device.
class DeviceCheckReport {
  const DeviceCheckReport(
      {required this.passed, required this.failed, required this.sections});
  final int passed;
  final int failed;
  final List<DeviceCheckSectionData> sections;

  /// Null when [raw] is not a report with at least one section (callers then fall back to the old rendering).
  static DeviceCheckReport? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final List<DeviceCheckSectionData> sections = <DeviceCheckSectionData>[];
    for (final Object? s in (raw['sections'] as List? ?? <Object?>[])) {
      if (s is! Map) continue;
      final List<DeviceCheckItem> items = <DeviceCheckItem>[
        for (final Object? i in (s['items'] as List? ?? <Object?>[]))
          if (i is Map)
            DeviceCheckItem(
              label: '${i['label'] ?? ''}',
              value: '${i['value'] ?? ''}',
              icon: '${i['icon'] ?? ''}',
              ok: i['ok'] as bool?,
            ),
      ];
      if (items.isNotEmpty) {
        sections.add(DeviceCheckSectionData('${s['title'] ?? ''}', items));
      }
    }
    if (sections.isEmpty) return null;
    return DeviceCheckReport(
      passed: (raw['passed'] as num?)?.toInt() ?? 0,
      failed: (raw['failed'] as num?)?.toInt() ?? 0,
      sections: sections,
    );
  }
}

/// One device in a listing / auction with its visual QC (`devices[]` of an auction, `units[]` of a product page).
class DeviceCheckInfo {
  const DeviceCheckInfo(
      {this.unitNo,
      this.imeiMasked,
      this.batteryHealth,
      this.score,
      this.hasInvoice = false,
      this.report});
  final String? unitNo;
  final String? imeiMasked;
  final int? batteryHealth;
  final int? score;
  final bool hasInvoice;
  final DeviceCheckReport? report;

  /// Reads either snake_case or camelCase keys. [listHasInvoice] is the listing-level `has_invoice`.
  static DeviceCheckInfo fromJson(Map<dynamic, dynamic> j,
      {bool listHasInvoice = false}) {
    Object? pick(String a, String b) => j[a] ?? j[b];
    String? str(Object? v) {
      final String t = '${v ?? ''}'.trim();
      return t.isEmpty || t == 'null' ? null : t;
    }

    return DeviceCheckInfo(
      unitNo: str(pick('unitNo', 'unit_no')),
      imeiMasked: str(pick('imeiMasked', 'imei_masked')),
      batteryHealth: (pick('batteryHealth', 'battery_health') as num?)?.toInt(),
      score: (j['score'] as num?)?.toInt(),
      hasInvoice: pick('hasInvoice', 'has_invoice') == true || listHasInvoice,
      report: DeviceCheckReport.tryParse(
          pick('checklistReport', 'checklist_report')),
    );
  }

  /// Devices from a JSON list that carry a sectioned report.
  static List<DeviceCheckInfo> listFrom(Object? raw,
      {bool listHasInvoice = false}) {
    if (raw is! List) return const <DeviceCheckInfo>[];
    return <DeviceCheckInfo>[
      for (final Object? d in raw)
        if (d is Map) DeviceCheckInfo.fromJson(d, listHasInvoice: listHasInvoice),
    ].where((DeviceCheckInfo d) => d.report != null).toList();
  }
}

const Color _ink = Color(0xFF0F1B3D);
const Color _muted = Color(0xFF6B7280);
const Color _line = Color(0xFFE6EAF2);
const Color _green = Color(0xFF15803D);
const Color _red = Color(0xFFB91C1C);

String _qcAsset(String icon) => 'assets/qc/$icon.png';

/// "Purchase invoice verified" chip.
class InvoiceVerifiedChip extends StatelessWidget {
  const InvoiceVerifiedChip({super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
            color: const Color(0xFFECFDF3),
            borderRadius: BorderRadius.circular(20)),
        child: const Row(mainAxisSize: MainAxisSize.min, children: <Widget>[
          Icon(Icons.verified_rounded, size: 15, color: _green),
          SizedBox(width: 5),
          Text('Purchase invoice verified',
              style: TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _green)),
        ]),
      );
}

/// The "Device check" block: one card per device with battery, masked IMEI, invoice chip and the
/// sectioned checklist (icons from `assets/qc/`, a missing icon just leaves a blank tile).
class DeviceCheckSection extends StatelessWidget {
  const DeviceCheckSection(
      {required this.devices, this.title = 'Device check', super.key});
  final List<DeviceCheckInfo> devices;
  final String title;

  @override
  Widget build(BuildContext context) {
    if (devices.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
      Text(title,
          style: const TextStyle(
              fontFamily: 'PlusJakartaSans',
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: _ink)),
      const SizedBox(height: 8),
      for (int i = 0; i < devices.length; i++)
        _DeviceCard(
            d: devices[i],
            label: devices.length > 1 ? 'Device ${i + 1}' : null),
    ]);
  }
}

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({required this.d, this.label});
  final DeviceCheckInfo d;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final DeviceCheckReport r = d.report!;
    final List<String> facts = <String>[
      '${r.passed} passed',
      if (r.failed > 0) '${r.failed} to note',
      if (d.batteryHealth != null) 'Battery ${d.batteryHealth}%',
      if (d.imeiMasked != null) 'IMEI ${d.imeiMasked}',
      if (d.score != null) 'Score ${d.score}',
    ];
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
        if (label != null)
          Text(label!,
              style: const TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: _ink)),
        Text(facts.join(' · '),
            style: const TextStyle(
                fontFamily: 'PlusJakartaSans', fontSize: 12.5, color: _muted)),
        if (d.hasInvoice) ...<Widget>[
          const SizedBox(height: 8),
          const InvoiceVerifiedChip(),
        ],
        for (final DeviceCheckSectionData s in r.sections)
          Material(
            type: MaterialType.transparency,
            child: ExpansionTile(
              shape: const Border(),
              collapsedShape: const Border(),
              tilePadding: EdgeInsets.zero,
              initiallyExpanded: s.items.any((DeviceCheckItem i) => i.ok == false),
              title: Text(s.title,
                  style: const TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: _ink)),
              children: <Widget>[for (final DeviceCheckItem i in s.items) _row(i)],
            ),
          ),
      ]),
    );
  }

  Widget _row(DeviceCheckItem i) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(children: <Widget>[
          Image.asset(_qcAsset(i.icon),
              width: 34,
              height: 34,
              errorBuilder: (_, __, ___) => const SizedBox(width: 34, height: 34)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
              Text(i.label,
                  style: const TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: _ink)),
              Text(i.value,
                  style: TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 12,
                      color: i.ok == false ? _red : _muted)),
            ]),
          ),
          Icon(
              i.ok == null
                  ? Icons.remove_circle_outline
                  : i.ok!
                      ? Icons.check_circle
                      : Icons.cancel,
              size: 18,
              color: i.ok == null ? _muted : (i.ok! ? _green : _red)),
        ]),
      );
}
