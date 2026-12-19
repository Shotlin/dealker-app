import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dealker_app/core/diagnostics/remote_diagnostics.dart';

void main() {
  setUp(RemoteDiagnostics.resetForTest);

  test('the same request 8 times in 30 s is reported once as a refetch loop', () {
    for (int i = 0; i < 12; i++) {
      RemoteDiagnostics.noteRequest('GET', '/theme/tabs/all/sections');
    }
    final loops = RemoteDiagnostics.bufferForTest
        .where((e) => e['event'] == 'refetch_loop')
        .toList();
    expect(loops, hasLength(1));
    expect((loops.first['data'] as Map)['path'], '/theme/tabs/all/sections');
  });

  test('a few normal requests are not a loop', () {
    for (int i = 0; i < 5; i++) {
      RemoteDiagnostics.noteRequest('GET', '/categories');
    }
    expect(
      RemoteDiagnostics.bufferForTest.where((e) => e['event'] == 'refetch_loop'),
      isEmpty,
    );
  });

  test('API calls are logged without the query string', () {
    final RequestOptions o = RequestOptions(
      path: '/exchange-requests/nearby?lat=22.9&lng=88.7',
      method: 'GET',
      extra: <String, dynamic>{'diag_t0': DateTime.now().millisecondsSinceEpoch},
    );
    RemoteDiagnostics.apiDone(o, 200);
    RemoteDiagnostics.apiDone(o, null, error: 'timeout', errorType: 'receiveTimeout');
    final api = RemoteDiagnostics.bufferForTest.where((e) => e['event'] == 'api').toList();
    expect(api, hasLength(2));
    expect((api.first['data'] as Map)['path'], '/exchange-requests/nearby');
    expect(api.last['level'], 'error');
    expect(api.toString(), isNot(contains('22.9')));
  });

  test('a 404 is a warning without error text, a timeout is an error', () {
    final RequestOptions o = RequestOptions(path: '/branding', method: 'GET');
    RemoteDiagnostics.apiDone(o, 404, error: 'bad response', errorType: 'badResponse');
    final Map<String, dynamic> e = RemoteDiagnostics.bufferForTest.last;
    expect(e['level'], 'warn');
    expect((e['data'] as Map).containsKey('error'), isFalse);
  });

  test('screen changes are logged once each', () {
    RemoteDiagnostics.route('/home');
    RemoteDiagnostics.route('/home?tab=mobile');
    RemoteDiagnostics.route('/cart');
    final routes = RemoteDiagnostics.bufferForTest
        .where((e) => e['event'] == 'route')
        .map((e) => (e['data'] as Map)['route'])
        .toList();
    expect(routes, <String>['/home', '/cart']);
  });
}
