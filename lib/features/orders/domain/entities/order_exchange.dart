/// One step of the exchange pickup ("Exchange scheduled" → … → "Exchange completed"). Made by the server.
class ExchangeStep {
  const ExchangeStep({required this.key, required this.label, required this.state, this.hint = '', this.at});

  factory ExchangeStep.fromJson(Map<String, dynamic> j) => ExchangeStep(
        key: '${j['key']}',
        label: '${j['label'] ?? ''}',
        hint: '${j['hint'] ?? ''}',
        state: '${j['state'] ?? 'todo'}',
        at: DateTime.tryParse('${j['at'] ?? ''}'),
      );

  final String key;
  final String label;
  final String hint;

  /// done | current | todo | cancelled
  final String state;
  final DateTime? at;
}

class ExchangePhoto {
  const ExchangePhoto({required this.url, this.isVideo = false});
  final String url;
  final bool isVideo;
}

/// The old device traded in against an order, as the server froze it when the order was placed.
class OrderExchange {
  const OrderExchange({
    required this.id,
    required this.status,
    required this.statusLabel,
    required this.credit,
    required this.deviceName,
    this.hint = '',
    this.color,
    this.imei,
    this.condition,
    this.revaluedAmount,
    this.differenceDue = 0,
    this.newItemName,
    this.photos = const <ExchangePhoto>[],
    this.steps = const <ExchangeStep>[],
  });

  /// Full block (order detail) or the short summary the orders list carries (credit, status, deviceName).
  factory OrderExchange.fromJson(Map<String, dynamic> j) {
    final Map<String, dynamic> device =
        j['device'] is Map ? Map<String, dynamic>.from(j['device'] as Map) : <String, dynamic>{};
    final Map<String, dynamic> item =
        j['newItem'] is Map ? Map<String, dynamic>.from(j['newItem'] as Map) : <String, dynamic>{};
    return OrderExchange(
      id: '${j['id'] ?? ''}',
      status: '${j['status'] ?? ''}',
      statusLabel: '${j['statusLabel'] ?? ''}',
      hint: '${j['hint'] ?? ''}',
      credit: (j['credit'] as num?)?.toDouble() ?? 0,
      deviceName: '${device['name'] ?? j['deviceName'] ?? ''}',
      color: device['color'] as String?,
      imei: device['imei'] as String?,
      condition: device['condition'] as String?,
      revaluedAmount: (j['revaluedAmount'] as num?)?.toDouble(),
      differenceDue: (j['differenceDue'] as num?)?.toDouble() ?? 0,
      newItemName: item['name'] as String?,
      photos: (j['media'] as List? ?? const <Object?>[])
          .whereType<Map>()
          .map((Map m) => ExchangePhoto(url: '${m['url']}', isVideo: m['mediaType'] == 'VIDEO'))
          .toList(growable: false),
      steps: (j['steps'] as List? ?? const <Object?>[])
          .whereType<Map>()
          .map((Map m) => ExchangeStep.fromJson(Map<String, dynamic>.from(m)))
          .toList(growable: false),
    );
  }

  final String id;
  final String status;
  final String statusLabel;
  final String hint;
  final double credit;
  final String deviceName;
  final String? color;
  final String? imei;
  final String? condition;
  final double? revaluedAmount;
  final double differenceDue;
  final String? newItemName;
  final List<ExchangePhoto> photos;
  final List<ExchangeStep> steps;
}
