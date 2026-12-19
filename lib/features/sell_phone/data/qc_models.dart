/// The inspection checklist and its recorded result, as the server sends them.
Iterable<Map<String, dynamic>> _maps(Object? v) => (v as List? ?? <Object?>[])
    .whereType<Map>()
    .map((Map m) => Map<String, dynamic>.from(m));

class QcOption {
  const QcOption(this.value, this.label, {this.ok});
  final String value;
  final String label;

  /// true good, false a problem, null not applicable.
  final bool? ok;
}

/// One question the seller can answer about their own phone.
class QcCheck {
  const QcCheck(
      {required this.key,
      required this.label,
      required this.hint,
      required this.icon,
      required this.options});
  final String key;
  final String label;
  final String hint;
  final String icon;
  final List<QcOption> options;
}

class QcSection {
  const QcSection(this.title, this.checks);
  final String title;
  final List<QcCheck> checks;

  /// Questions already asked elsewhere in the sell form, plus account locks (those are removed at handover).
  static const Set<String> _skip = <String>{
    'icloud_lock', 'google_lock', 'screen_glass', 'body_condition', 'fingerprint', 'face_unlock', //
    'rear_camera', 'front_camera', 'box', 'charger', 'bill',
  };

  /// The seller's part of the catalogue.
  static List<QcSection> selfCheckFrom(Map<String, dynamic> j) => <QcSection>[
        for (final Map<String, dynamic> s in _maps(j['sections']))
          QcSection('${s['title']}', <QcCheck>[
            for (final Map<String, dynamic> c in _maps(s['checks']))
              if (c['self'] == true && !_skip.contains(c['key']))
                QcCheck(
                  key: '${c['key']}',
                  label: '${c['label']}',
                  hint: '${c['hint']}',
                  icon: '${c['icon']}',
                  options: <QcOption>[
                    for (final Map<String, dynamic> o in _maps(c['options']))
                      QcOption('${o['value']}', '${o['label']}',
                          ok: o['ok'] as bool?),
                  ],
                ),
          ]),
      ].where((QcSection s) => s.checks.isNotEmpty).toList();
}

class QcResultItem {
  const QcResultItem(
      {required this.label,
      required this.value,
      required this.icon,
      this.ok,
      this.sellerSaid});
  final String label;
  final String value;
  final String icon;
  final bool? ok;

  /// What the seller had answered, only when the buyer found something else.
  final String? sellerSaid;
}

class QcResultSection {
  const QcResultSection(this.title, this.items);
  final String title;
  final List<QcResultItem> items;
}

/// What the buyer's inspection found.
class QcResult {
  const QcResult(
      {required this.passed,
      required this.failed,
      required this.sections,
      this.batteryHealth,
      this.imeiVerified,
      this.remarks,
      this.deductions = const <String>[]});

  /// From the request's `qc` object; null until an inspection with the checklist is recorded.
  static QcResult? fromQc(Object? qc) {
    if (qc is! Map || qc['report'] is! Map) return null;
    final Map<dynamic, dynamic> r = qc['report'] as Map<dynamic, dynamic>;
    return QcResult(
      passed: (r['passed'] as num?)?.toInt() ?? 0,
      failed: (r['failed'] as num?)?.toInt() ?? 0,
      batteryHealth: (qc['batteryHealth'] as num?)?.toInt(),
      imeiVerified: qc['imeiVerified'] as bool?,
      remarks: qc['remarks'] as String?,
      deductions: _maps(qc['autoDeductions'])
          .map((Map<String, dynamic> d) => '${d['label']}')
          .toList(),
      sections: <QcResultSection>[
        for (final Map<String, dynamic> s in _maps(r['sections']))
          QcResultSection('${s['title']}', <QcResultItem>[
            for (final Map<String, dynamic> i in _maps(s['items']))
              QcResultItem(
                label: '${i['label']}',
                value: '${i['value']}',
                icon: '${i['icon']}',
                ok: i['ok'] as bool?,
                sellerSaid: i['sellerSaid'] == i['value']
                    ? null
                    : i['sellerSaid'] as String?,
              ),
          ]),
      ],
    );
  }

  final int passed;
  final int failed;
  final int? batteryHealth;
  final bool? imeiVerified;
  final String? remarks;
  final List<String> deductions;
  final List<QcResultSection> sections;
}
