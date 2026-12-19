import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:jwt_decoder/jwt_decoder.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:dealker_app/core/diagnostics/remote_diagnostics.dart';
import 'package:dealker_app/core/di/providers.dart';
import 'package:dealker_app/core/security/root_detection.dart';
import 'package:dealker_app/core/constants/storage_keys.dart';
import 'package:dealker_app/core/session/session_ready_gate.dart';
import 'package:dealker_app/core/storage/hive_service.dart';
import 'package:dealker_app/features/auth/presentation/providers/auth_notifier.dart';
import 'package:dealker_app/features/location/data/guest_storefront_service.dart';
import 'package:dealker_app/routing/route_names.dart';

part 'splash_provider.g.dart';

@Riverpod(keepAlive: true)
class SplashController extends _$SplashController {
  @override
  void build() {}

  Future<void> handleStartup(BuildContext context) async {
    // The jailbreak check, the minimum logo time and the secure-storage token reads are independent:
    // run them together instead of one after another (each is a platform call).
    final bool minLogo = !(kIsWeb && MediaQuery.sizeOf(context).width >= 700);
    final secureStorage = ref.read(secureStorageProvider);
    final Future<String?> accessTokenF = secureStorage.getAccessToken();
    final Future<String?> refreshTokenF = secureStorage.getRefreshToken();
    final Future<void> logoF = minLogo
        ? Future<void>.delayed(const Duration(milliseconds: 300))
        : Future<void>.value();
    final blocked = await RootDetection.blockIfCompromised(context);
    if (blocked) {
      return;
    }

    // Everything below decides the real AuthState. Notification taps wait
    // on SessionReadyGate before navigating, so this MUST flip to "ready"
    // no matter which branch below returns (or throws) — otherwise a
    // notification tap during startup would wait forever.
    try {
      // Minimum time the splash logo stays visible so it doesn't just flash
      // by — NOT a loading wait. Session restore below reads from local
      // storage/cache and is typically faster than this on its own; keeping
      // this short (rather than the old fixed 2200ms) means the delay is
      // barely noticeable instead of adding real dead time to every launch.
      // No splash is shown on wide web screens, so there is nothing to keep visible.
      await logoF;
      final accessToken = await accessTokenF;
      final refreshToken = await refreshTokenF;

      if (!context.mounted) {
        return;
      }

      RemoteDiagnostics.log('splash', data: <String, dynamic>{
        'signedIn': accessToken != null && refreshToken != null,
      });
      if (accessToken == null || refreshToken == null) {
        // Guest: resolve the storefront from the device location first so the
        // home's products/banners load already scoped to the serving shop.
        // A returning guest already has a stored storefront token, so home can open with
        // it while the fresh location lookup finishes in the background (it overwrites the
        // token when done). Only a first-ever launch has to wait, and for far less than 15 s.
        final bool hasStoredStorefront =
            HiveService.settingsBox.get(StorageKeys.storefrontToken) != null;
        if (hasStoredStorefront) {
          // Returning guest: open home NOW with the stored storefront; the fresh lookup finishes in the
          // background and overwrites the token (it used to block the splash for up to 3 s every launch).
          unawaited(bootstrapGuestStorefront());
        } else {
          final bool ok = await bootstrapGuestStorefront().timeout(
            const Duration(seconds: 8),
            onTimeout: () {
              RemoteDiagnostics.log('splash', level: 'warn',
                  data: <String, dynamic>{'storefront': 'timeout_8s'});
              return false;
            },
          );
          RemoteDiagnostics.log('splash',
              data: <String, dynamic>{'storefront': ok ? 'ok' : 'not_found'});
        }
        if (!context.mounted) {
          return;
        }
        context.go(RouteNames.home);
        return;
      }

      if (!JwtDecoder.isExpired(accessToken)) {
        await RemoteDiagnostics.step(
          'restore_session',
          () => ref.read(authNotifierProvider.notifier).restoreSession(accessToken),
        );
        if (context.mounted) {
          context.go(RouteNames.home);
        }
        return;
      }

      await RemoteDiagnostics.step(
        'refresh_session',
        () => ref.read(authNotifierProvider.notifier).refreshSession(refreshToken),
      );

      if (!context.mounted) {
        return;
      }

      context.go(RouteNames.home);
    } finally {
      ref.read(sessionReadyGateProvider).markReady();
    }
  }
}
