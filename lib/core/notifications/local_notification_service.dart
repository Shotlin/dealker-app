import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class LocalNotificationService {
  LocalNotificationService({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const _androidChannelId = 'dealker_notifications';
  static const _androidChannelName = 'Dealkr Notifications';
  static const _androidChannelDescription = 'Order, payment and app updates';
  static const _repairChannelId = 'vendor_repairs';
  static const _repairSound = 'repair_alert';

  /// Channels that ring their own sound. Ids and sound names are a contract with
  /// the backend (utils/alert-profiles.js); a channel's sound can never be changed
  /// once created, so use a new id instead of editing one.
  static const _alertChannels = <String, ({String name, String about, String sound})>{
    _repairChannelId: (name: 'Repair updates', about: 'A shop quoted or accepted your repair', sound: _repairSound),
    'customer_orders': (name: 'Order placed and delivered', about: 'Your order was received or delivered', sound: 'order_alert'),
    'customer_auctions': (name: 'Live auctions', about: 'An auction has started', sound: 'auction_alert'),
  };

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  Future<void> initialize({
    void Function(Map<String, dynamic> payload)? onTap,
  }) async {
    if (_initialized) {
      return;
    }

    // A full-color launcher icon here renders wrong on Android's status bar
    // — notification icons are forced through an alpha-only silhouette mask
    // (Android 5.0+), so ic_launcher either shows as a blank white blob or
    // falls back to a generic placeholder. ic_stat_notification is a
    // proper white-on-transparent silhouette made for this purpose.
    const androidSettings = AndroidInitializationSettings(
      '@drawable/ic_stat_notification',
    );
    const iosSettings = DarwinInitializationSettings();

    await _plugin.initialize(
      const InitializationSettings(android: androidSettings, iOS: iosSettings),
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload == null || payload.isEmpty || onTap == null) {
          return;
        }

        try {
          final decoded = jsonDecode(payload);
          if (decoded is Map) {
            onTap(Map<String, dynamic>.from(decoded));
          }
        } catch (_) {
          // Ignore malformed payloads.
        }
      },
    );

    const channel = AndroidNotificationChannel(
      _androidChannelId,
      _androidChannelName,
      description: _androidChannelDescription,
      importance: Importance.max,
    );
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.createNotificationChannel(channel);
    for (final entry in _alertChannels.entries) {
      await androidPlugin?.createNotificationChannel(AndroidNotificationChannel(
        entry.key,
        entry.value.name,
        description: entry.value.about,
        importance: Importance.max,
        sound: RawResourceAndroidNotificationSound(entry.value.sound),
      ));
    }

    _initialized = true;
  }

  Future<void> show(RemoteMessage message) async {
    final title = _stringValue(message.data['title']) ??
        message.notification?.title ??
        'Dealkr';
    final body =
        _stringValue(message.data['body']) ?? message.notification?.body ?? '';

    if (title.isEmpty && body.isEmpty) {
      return;
    }

    final idSeed = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final notificationId = idSeed.remainder(2147483647);

    // Check for image URL in data payload or notification
    final imageUrl = _stringValue(message.data['imageUrl']) ??
        _stringValue(message.data['image_url']) ??
        message.notification?.android?.imageUrl;

    AndroidNotificationDetails androidDetails;
    final alertId = _stringValue(message.data['channelId']);
    final alert = _alertChannels[alertId];
    if (alertId != null && alert != null) {
      androidDetails = AndroidNotificationDetails(
        alertId,
        alert.name,
        importance: Importance.max,
        priority: Priority.max,
        sound: RawResourceAndroidNotificationSound(alert.sound),
      );
    } else if (imageUrl != null && imageUrl.startsWith('https://')) {
      // Big picture style for image notifications
      try {
        final styleInfo = BigPictureStyleInformation(
          FilePathAndroidBitmap(imageUrl),
          hideExpandedLargeIcon: true,
          contentTitle: title,
          summaryText: body,
        );
        androidDetails = AndroidNotificationDetails(
          _androidChannelId,
          _androidChannelName,
          channelDescription: _androidChannelDescription,
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
          styleInformation: styleInfo,
        );
      } catch (_) {
        // Fall back to normal if image fails
        androidDetails = _defaultAndroidDetails();
      }
    } else {
      androidDetails = _defaultAndroidDetails();
    }

    await _plugin.show(
      notificationId,
      title,
      body,
      NotificationDetails(
        android: androidDetails,
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: jsonEncode(message.data),
    );
  }

  AndroidNotificationDetails _defaultAndroidDetails() {
    return const AndroidNotificationDetails(
      _androidChannelId,
      _androidChannelName,
      channelDescription: _androidChannelDescription,
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
    );
  }

  String? _stringValue(Object? value) {
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }
    return null;
  }
}
