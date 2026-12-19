import 'dart:typed_data';

import 'package:dio/dio.dart';

/// One message in the return conversation.
/// A photo or file attached to a support message (already uploaded; we only hold its link).
class ChatAttachment {
  const ChatAttachment(
      {required this.url,
      required this.name,
      required this.isImage,
      this.size});

  final String url;
  final String name;
  final bool isImage;
  final int? size;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'url': url,
        'name': name,
        'type': isImage ? 'IMAGE' : 'FILE',
        if (size != null) 'size': size,
      };

  static ChatAttachment? fromJson(Object? j) {
    if (j is! Map || j['url'] == null) return null;
    return ChatAttachment(
      url: '${j['url']}',
      name: '${j['name'] ?? 'File'}',
      isImage: j['type'] == 'IMAGE',
      size: j['size'] is num ? (j['size'] as num).toInt() : null,
    );
  }
}

class ReturnChatMessage {
  const ReturnChatMessage({
    required this.id,
    required this.body,
    required this.fromCustomer,
    required this.senderName,
    required this.at,
    this.attachments = const <ChatAttachment>[],
  });

  final List<ChatAttachment> attachments;
  final String id;
  final String body;
  final bool fromCustomer;
  final String? senderName;
  final DateTime at;
}

class ReturnChatThread {
  const ReturnChatThread({
    required this.ticketId,
    required this.ticketNumber,
    required this.status,
    required this.messages,
  });

  final String ticketId;
  final String ticketNumber;
  final String status;
  final List<ReturnChatMessage> messages;

  bool get isClosed => status == 'CLOSED';
}

/// The customer support chat (`/support/tickets`) tied to one refund request.
class ReturnChatRepository {
  const ReturnChatRepository(this._dio);

  final Dio _dio;

  /// The conversation for this refund request, or null when none was started yet.
  Future<ReturnChatThread?> find(String refundRequestId) async {
    final Response<dynamic> r = await _dio.get<dynamic>('/support/tickets');
    final Object? list = (r.data as Map)['data'];
    if (list is! List) return null;
    for (final Object? t in list) {
      if (t is Map &&
          t['refund'] is Map &&
          (t['refund'] as Map)['id'] == refundRequestId) {
        return open('${t['id']}');
      }
    }
    return null;
  }

  /// The customer's latest open general conversation (one not tied to a
  /// refund request), or null when none exists — the Account screen's
  /// "Chat with Support" continues it instead of opening a new ticket.
  Future<ReturnChatThread?> findGeneral() async {
    final Response<dynamic> r = await _dio.get<dynamic>('/support/tickets');
    final Object? list = (r.data as Map)['data'];
    if (list is! List) return null;
    for (final Object? t in list) {
      if (t is Map && t['refund'] == null && t['status'] != 'CLOSED') {
        return open('${t['id']}');
      }
    }
    return null;
  }

  Future<ReturnChatThread> startGeneral(String message,
      {String? orderNumber}) async {
    final Response<dynamic> r = await _dio.post<dynamic>(
      '/support/tickets',
      data: <String, dynamic>{
        'subject':
            orderNumber == null ? 'Customer support' : 'Order $orderNumber',
        'message': message,
        'category': 'GENERAL',
      },
    );
    return _thread((r.data as Map)['data'] as Map);
  }

  Future<ReturnChatThread> open(String ticketId) async {
    final Response<dynamic> r =
        await _dio.get<dynamic>('/support/tickets/$ticketId');
    return _thread((r.data as Map)['data'] as Map);
  }

  Future<ReturnChatThread> start({
    required String orderId,
    required String refundRequestId,
    required String returnNumber,
    required String message,
  }) async {
    final Response<dynamic> r = await _dio.post<dynamic>(
      '/support/tickets',
      data: <String, dynamic>{
        'subject': 'Return $returnNumber',
        'message': message,
        'category': 'RETURN_REFUND',
        'orderId': orderId,
        'refundRequestId': refundRequestId,
      },
    );
    return _thread((r.data as Map)['data'] as Map);
  }

  Future<void> send(String ticketId, String body,
      {List<ChatAttachment> attachments = const <ChatAttachment>[]}) async {
    await _dio.post<dynamic>(
      '/support/tickets/$ticketId/messages',
      data: <String, dynamic>{
        'body': body,
        if (attachments.isNotEmpty)
          'attachments':
              attachments.map((ChatAttachment a) => a.toJson()).toList(),
      },
    );
  }

  static const int maxAttachmentBytes = 10 * 1024 * 1024;
  static const int maxPhotoBytes = 5 * 1024 * 1024;

  /// Uploads one picked photo (`/uploads/local`) or file (`/uploads/support-file`) and returns its link.
  Future<ChatAttachment> uploadAttachment({
    required String name,
    required bool isImage,
    String? path,
    Uint8List? bytes,
    int? size,
  }) async {
    if ((size ?? 0) > (isImage ? maxPhotoBytes : maxAttachmentBytes)) {
      throw FormatException(isImage
          ? 'Photos must be 5 MB or smaller.'
          : 'Files must be 10 MB or smaller.');
    }
    final MultipartFile part = bytes != null
        ? MultipartFile.fromBytes(bytes, filename: name)
        : await MultipartFile.fromFile(path!, filename: name);
    final Response<dynamic> r = await _dio.post<dynamic>(
      isImage ? '/uploads/local' : '/uploads/support-file',
      data: FormData.fromMap(<String, dynamic>{'file': part}),
      options: Options(
        sendTimeout: const Duration(seconds: 90),
        receiveTimeout: const Duration(seconds: 90),
      ),
    );
    final Object? d = (r.data as Map)['data'];
    String? url;
    if (d is Map) {
      final Object? urls = d['urls'];
      url = urls is List && urls.isNotEmpty
          ? '${urls.first}'
          : d['url']?.toString();
    }
    if (url == null || url.isEmpty) throw StateError('Upload failed');
    return ChatAttachment(url: url, name: name, isImage: isImage, size: size);
  }

  ReturnChatThread _thread(Map<dynamic, dynamic> d) {
    final Map<dynamic, dynamic> t =
        (d['ticket'] as Map?) ?? const <String, dynamic>{};
    final List<dynamic> msgs = (d['messages'] as List?) ?? const <dynamic>[];
    return ReturnChatThread(
      ticketId: '${t['id']}',
      ticketNumber: '${t['ticket_number'] ?? ''}',
      status: '${t['status'] ?? 'OPEN'}',
      messages: msgs
          .whereType<Map>()
          .map(
            (Map m) => ReturnChatMessage(
              id: '${m['id']}',
              body: '${m['body'] ?? ''}',
              fromCustomer: m['sender_type'] == 'CUSTOMER',
              senderName: m['sender_name'] as String?,
              at: DateTime.tryParse('${m['created_at']}')?.toLocal() ??
                  DateTime.now(),
              attachments: ((m['attachments'] as List?) ?? const <dynamic>[])
                  .map(ChatAttachment.fromJson)
                  .whereType<ChatAttachment>()
                  .toList(),
            ),
          )
          .toList(),
    );
  }

  static String errorMessage(Object e) {
    if (e is DioException) {
      final Object? d = e.response?.data;
      if (d is Map && d['message'] is String) return d['message'] as String;
    }
    return 'Something went wrong. Please try again.';
  }
}
