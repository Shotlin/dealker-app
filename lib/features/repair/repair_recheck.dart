/// The shop's quality recheck: new problems waiting for the customer's answer.
library;

Map<String, dynamic> _m(Object? v) =>
    v is Map ? v.cast<String, dynamic>() : <String, dynamic>{};
List<Map<String, dynamic>> _l(Object? v) =>
    v is List ? [for (final e in v) _m(e)] : const [];
num _n(Object? v) => v is num ? v : num.tryParse('$v') ?? 0;

class RecheckLine {
  const RecheckLine({
    required this.label,
    required this.icon,
    required this.price,
    this.note,
    this.itemId,
    this.extra = '',
    this.approved = true,
    this.mediaId,
  });

  factory RecheckLine.fromJson(Map<String, dynamic> j) => RecheckLine(
        label: '${j['label']}',
        icon: '${j['icon']}',
        price: _n(j['price']),
        note: j['note'] as String?,
        itemId: j['itemId'] as String?,
        extra: '${j['extra'] ?? ''}',
        approved: j['approved'] != false,
        mediaId: j['mediaId'] as String?,
      );

  final String label;
  final String icon;
  final num price;
  final String? note;
  final String? itemId;

  /// The id sent back to approve just this problem.
  final String extra;

  /// The shop's short video of this problem (look its signed link up in the request's media), if any.
  final String? mediaId;

  /// False once the requester left this one out.
  final bool approved;

  String get asset => 'assets/3d/qc/$icon.png';
}

class Recheck {
  const Recheck({
    required this.status,
    required this.checked,
    required this.lines,
    this.id = 0,
    this.previousTotal = 0,
    this.extraTax = 0,
    this.extraTotal = 0,
    this.newTotal = 0,
    this.taxPct = 0,
    this.discountPct = 0,
  });

  static Recheck? fromJson(Object? v) {
    if (v is! Map) return null;
    final j = _m(v);
    final t = _m(j['totals']);
    return Recheck(
      id: _n(j['id']).toInt(),
      status: '${j['status']}',
      checked: _n(j['checked']).toInt(),
      lines: _l(j['lines']).map(RecheckLine.fromJson).toList(),
      previousTotal: _n(t['previousTotal']),
      extraTax: _n(t['extraTax']),
      extraTotal: _n(t['extraTotal']),
      newTotal: _n(t['newTotal']),
      taxPct: _n(t['taxPct']),
      discountPct: _n(t['discountPct']),
    );
  }

  final int id;

  /// CLEAN | PENDING | APPROVED | DECLINED | WITHDRAWN
  final String status;
  final int checked;
  final List<RecheckLine> lines;
  final num previousTotal;
  final num extraTax;
  final num extraTotal;
  final num newTotal;
  final num taxPct;
  final num discountPct;

  /// What approving just [chosen] adds, GST included (same rounding as the server).
  num extraFor(Iterable<RecheckLine> chosen) {
    final paise =
        chosen.fold<int>(0, (a, l) => a + (l.price * 100).round());
    final taxable = paise - (paise * discountPct / 100).round();
    return (taxable + (taxable * taxPct / 100).round()) / 100;
  }

  bool get pending => status == 'PENDING';
}
