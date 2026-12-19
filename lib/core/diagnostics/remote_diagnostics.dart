import 'dart:async';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dealker_app/core/constants/api_constants.dart';
import 'package:dealker_app/core/storage/secure_storage_service.dart';

/// Field diagnostics: startup steps, every API call, errors, the current screen and a
/// heartbeat, sent to `POST /app-diagnostics/events` so a phone that is stuck can be
/// watched live from the dashboard (System → App Diagnostics).
///
/// Never sends request bodies, headers or query strings, and never throws: if the
/// server is unreachable the events are dropped once the buffer is full.
class RemoteDiagnostics {
  RemoteDiagnostics._();

  static const String _path = '/app-diagnostics/events';
  static const int _maxBuffer = 400;
  static const int _batch = 50;

  /// Full detail (every API call) for this long after launch, then only errors,
  /// slow calls, screens and the heartbeat.
  static const Duration _detailWindow = Duration(minutes: 5);

  static final List<Map<String, dynamic>> _buffer = <Map<String, dynamic>>[];
  static DateTime _startedAt = DateTime.now();
  static String _deviceId = '';
  static String _sessionId = '';
  static String _appVersion = '';
  static String _route = '';
  static bool _enabled = true;
  static bool _sending = false;
  static Timer? _flushTimer;
  static Timer? _heartbeat;
  static Dio? _dio;

  static String get deviceId => _deviceId;
  static bool get detailed => DateTime.now().difference(_startedAt) < _detailWindow;

  /// Call first thing in `main()`. Cheap: one SharedPreferences read.
  static Future<void> init() async {
    _startedAt = DateTime.now();
    _sessionId = _randomId(16);
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance()
          .timeout(const Duration(seconds: 3));
      _deviceId = prefs.getString('diag_device_id') ?? '';
      if (_deviceId.isEmpty) {
        _deviceId = _randomId(20);
        await prefs.setString('diag_device_id', _deviceId);
      }
    } catch (_) {
      _deviceId = _randomId(20);
    }
    try {
      final PackageInfo info =
          await PackageInfo.fromPlatform().timeout(const Duration(seconds: 3));
      _appVersion = '${info.version}+${info.buildNumber}';
    } catch (_) {
      _appVersion = 'unknown';
    }
    log('app_start', data: <String, dynamic>{
      'platform': _platform,
      'os': defaultTargetPlatform.name,
      'release': kReleaseMode,
      'api': ApiConstants.baseUrl,
    });
    _flushTimer = Timer.periodic(const Duration(seconds: 5), (_) => flush());
    _heartbeat = Timer.periodic(const Duration(seconds: 15), (_) {
      log('heartbeat', data: <String, dynamic>{
        'route': _route,
        'uptimeS': DateTime.now().difference(_startedAt).inSeconds,
      });
    });
  }

  static String get _platform =>
      kIsWeb ? 'web' : defaultTargetPlatform.name.toLowerCase();

  static void log(
    String event, {
    String level = 'info',
    Map<String, dynamic>? data,
  }) {
    if (!_enabled) return;
    if (_buffer.length >= _maxBuffer) _buffer.removeAt(0);
    _buffer.add(<String, dynamic>{
      'event': event,
      'level': level,
      'at': DateTime.now().toUtc().toIso8601String(),
      if (data != null) 'data': data,
    });
    if (level == 'error' || _buffer.length >= _batch) unawaited(flush());
  }

  static void error(String event, Object err, [StackTrace? stack]) {
    log(event, level: 'error', data: <String, dynamic>{
      'error': _clip('$err', 600),
      if (stack != null) 'stack': _clip('$stack', 1500),
      'route': _route,
    });
  }

  /// Times one startup step and reports it, including failures and hangs.
  static Future<T> step<T>(String name, Future<T> Function() run) async {
    final Stopwatch sw = Stopwatch()..start();
    try {
      final T out = await run();
      log('startup_step', data: <String, dynamic>{'step': name, 'ms': sw.elapsedMilliseconds});
      return out;
    } catch (e, s) {
      log('startup_step', level: 'error', data: <String, dynamic>{
        'step': name,
        'ms': sw.elapsedMilliseconds,
        'error': _clip('$e', 600),
        'stack': _clip('$s', 800),
      });
      rethrow;
    }
  }

  static void route(String location) {
    final String path = location.split('?').first;
    if (path == _route) return;
    _route = path;
    log('route', data: <String, dynamic>{'route': path});
  }

  static void lifecycle(AppLifecycleState state) {
    log('lifecycle', data: <String, dynamic>{'state': state.name, 'route': _route});
    if (state == AppLifecycleState.paused) unawaited(flush());
  }

  static Future<void> flush() async {
    if (!_enabled || _sending || _buffer.isEmpty || _deviceId.isEmpty) return;
    _sending = true;
    final List<Map<String, dynamic>> batch =
        _buffer.take(_batch).toList(growable: false);
    try {
      final Dio dio = _dio ??= Dio(BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        contentType: 'application/json',
      ));
      String? token;
      try {
        token = await SecureStorageService()
            .getAccessToken()
            .timeout(const Duration(seconds: 2));
      } catch (_) {}
      final Response<dynamic> res = await dio.post<dynamic>(
        _path,
        data: <String, dynamic>{
          'deviceId': _deviceId,
          'sessionId': _sessionId,
          'appVersion': _appVersion,
          'platform': _platform,
          'events': batch,
        },
        options: Options(
          headers: <String, dynamic>{
            if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
          },
          validateStatus: (int? s) => s != null && s < 500,
        ),
      );
      final dynamic body = res.data;
      if (res.statusCode == 404) {
        // Server without this feature: stop trying for this launch.
        _stop();
      } else if (body is Map && body['data'] is Map && body['data']['enabled'] == false) {
        _stop();
      } else {
        _buffer.removeRange(0, batch.length.clamp(0, _buffer.length));
      }
    } catch (_) {
      // Offline or timed out: keep the events and try again on the next tick.
    } finally {
      _sending = false;
    }
  }

  static void _stop() {
    _enabled = false;
    _buffer.clear();
    _flushTimer?.cancel();
    _heartbeat?.cancel();
  }

  static String _clip(String s, int n) => s.length <= n ? s : s.substring(0, n);

  static String _randomId(int n) {
    const String chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final Random r = Random.secure();
    return List<String>.generate(n, (_) => chars[r.nextInt(chars.length)]).join();
  }

  @visibleForTesting
  static List<Map<String, dynamic>> get bufferForTest => _buffer;

  @visibleForTesting
  static void resetForTest() {
    _buffer.clear();
    _enabled = true;
    _route = '';
    _loopHits.clear();
    _loopReported.clear();
  }

  // ── API call reporting ────────────────────────────────────────────────

  static final Map<String, List<DateTime>> _loopHits = <String, List<DateTime>>{};
  static final Map<String, DateTime> _loopReported = <String, DateTime>{};

  /// Same request made 8+ times in 30 s = the app is stuck re-fetching (the
  /// 2026-12-19 home-screen hang). Reported once a minute per path.
  @visibleForTesting
  static void noteRequest(String method, String path) {
    final String key = '$method $path';
    final DateTime now = DateTime.now();
    final List<DateTime> hits = _loopHits.putIfAbsent(key, () => <DateTime>[])
      ..add(now)
      ..removeWhere((DateTime t) => now.difference(t) > const Duration(seconds: 30));
    final DateTime? last = _loopReported[key];
    if (hits.length >= 8 && (last == null || now.difference(last) > const Duration(minutes: 1))) {
      _loopReported[key] = now;
      log('refetch_loop', level: 'error', data: <String, dynamic>{
        'method': method,
        'path': path,
        'countIn30s': hits.length,
        'route': _route,
      });
    }
  }

  static void apiDone(RequestOptions o, int? status, {String? error, String? errorType}) {
    // ignore: parameter_assignments
    if (o.path == _path) return;
    final int? started = o.extra['diag_t0'] as int?;
    final int ms = started == null ? -1 : DateTime.now().millisecondsSinceEpoch - started;
    final String path = Uri.tryParse(o.path)?.path ?? o.path.split('?').first;
    noteRequest(o.method, path);
    // A 4xx reply (not found, signed out) is an answer, not a failure: warn, no error text.
    final bool answered = status != null && status < 500;
    final bool failed = !answered;
    final bool rejected = answered && status >= 400;
    if (!failed && !rejected && !detailed && ms < 3000) return;
    if (answered) error = null;
    log('api', level: failed ? 'error' : (rejected || ms >= 3000 ? 'warn' : 'info'), data: <String, dynamic>{
      'method': o.method,
      'path': path,
      'status': status,
      'ms': ms,
      if (errorType != null) 'errorType': errorType,
      if (error != null) 'error': _clip(error, 300),
      'route': _route,
    });
  }
}

/// Add to every Dio the app uses so each call shows up in the device timeline.
class DiagnosticsInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.extra['diag_t0'] = DateTime.now().millisecondsSinceEpoch;
    handler.next(options);
  }

  @override
  void onResponse(Response<dynamic> response, ResponseInterceptorHandler handler) {
    RemoteDiagnostics.apiDone(response.requestOptions, response.statusCode);
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    RemoteDiagnostics.apiDone(
      err.requestOptions,
      err.response?.statusCode,
      error: err.message ?? err.error?.toString() ?? err.type.name,
      errorType: err.type.name,
    );
    handler.next(err);
  }
}

/// Reports foreground / background changes.
class DiagnosticsLifecycleObserver with WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) =>
      RemoteDiagnostics.lifecycle(state);
}
