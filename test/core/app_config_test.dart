import 'package:flutter_test/flutter_test.dart';

import 'package:dealker_app/core/config/app_config.dart';

void main() {
  test('environment defaults target the production Dealker services', () {
    final AppConfig config = AppConfig.fromEnvironment();

    expect(config.baseUrl, 'https://api.dealker.agnixstudio.in/api/v1');
    expect(config.socketUrl, 'https://api.dealker.agnixstudio.in');
    expect(config.webBaseUrl, 'https://dealker.in');
  });

  test('derives the socket origin and removes trailing slashes', () {
    final AppConfig config = AppConfig.fromValues(
      baseUrl: ' https://api.example.com/api/v1/ ',
      webBaseUrl: ' https://www.example.com/ ',
    );

    expect(config.baseUrl, 'https://api.example.com/api/v1');
    expect(config.socketUrl, 'https://api.example.com');
    expect(config.webBaseUrl, 'https://www.example.com');
  });

  test('uses an explicit socket origin when provided', () {
    final AppConfig config = AppConfig.fromValues(
      baseUrl: 'https://api.example.com/api/v1',
      socketUrl: 'wss://events.example.com/',
    );

    expect(config.socketUrl, 'wss://events.example.com');
  });

  test('combines, trims and deduplicates public TLS pins', () {
    final AppConfig config = AppConfig.fromValues(
      baseUrl: 'https://api.example.com',
      pin: ' abc ',
      backupPin: 'backup',
      pinList: 'abc, backup,def,',
    );

    expect(config.sslPins, <String>['abc', 'backup', 'def']);
  });
}
