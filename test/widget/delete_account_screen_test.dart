import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:dealker_app/features/profile/data/account_deletion_repository.dart';
import 'package:dealker_app/features/profile/presentation/providers/account_deletion_providers.dart';
import 'package:dealker_app/features/profile/presentation/screens/delete_account_screen.dart';
import 'package:dealker_app/routing/route_names.dart';
import 'package:dealker_app/features/auth/domain/entities/user_entity.dart';
import 'package:dealker_app/features/auth/presentation/providers/auth_notifier.dart';
import 'package:dealker_app/features/auth/presentation/providers/auth_state.dart';

const _allowed = <String, Object>{'can_delete': true, 'blockers': []};
const _blocker = <String, Object>{
  'type': 'WALLET_BALANCE',
  'message': 'Use or withdraw your wallet balance first.',
  'count': 2,
};

class _DeletionApi {
  Map<String, Object> eligibility = _allowed;
  bool conflict = false;
  bool checkUnavailable = false;
  int deleteCalls = 0;
  Object? reason;

  Dio createClient() {
    final client = Dio();
    client.interceptors.add(InterceptorsWrapper(
      onRequest: (request, handler) {
        if (request.method == 'GET') {
          expect(request.path, '/auth/account/deletion-check');
          if (checkUnavailable) {
            handler.reject(DioException(
              requestOptions: request,
              type: DioExceptionType.connectionError,
            ));
            return;
          }
          handler.resolve(Response<Map<String, Object>>(
            requestOptions: request,
            data: eligibility,
            statusCode: 200,
          ));
          return;
        }

        expect(request.method, 'DELETE');
        expect(request.path, '/auth/account');
        deleteCalls++;
        reason = (request.data as Map<String, dynamic>)['reason'];
        if (conflict) {
          handler.reject(DioException(
            requestOptions: request,
            type: DioExceptionType.badResponse,
            response: Response<Map<String, dynamic>>(
              requestOptions: request,
              data: const {
                'code': 'DELETION_BLOCKED',
                'blockers': [_blocker],
              },
              statusCode: 409,
            ),
          ));
          return;
        }
        handler.resolve(Response<Map<String, Object>>(
          requestOptions: request,
          data: const {'deleted': true},
          statusCode: 200,
        ));
      },
    ));
    return client;
  }
}

class _FakeAuthNotifier extends AuthNotifier {
  @override
  AuthState build() => const AuthAuthenticated(
        user: UserEntity(id: 'test-user', phone: '', role: 'CUSTOMER'),
      );
}

class _FakeStorage {
  bool cleared = false;

  Future<void> clear({required bool deleteFcmToken}) async {
    expect(deleteFcmToken, isTrue);
    cleared = true;
  }
}

Future<void> _pumpFlow(
  WidgetTester tester,
  _DeletionApi api,
  _FakeStorage storage,
) async {
  final client = api.createClient();
  addTearDown(() => client.close());
  final router = GoRouter(
    initialLocation: RouteNames.deleteAccount,
    routes: [
      GoRoute(
        path: RouteNames.deleteAccount,
        builder: (_, __) => const DeleteAccountScreen(),
      ),
      GoRoute(
        path: RouteNames.wallet,
        builder: (_, __) => const Scaffold(body: Text('Blocker destination')),
      ),
      GoRoute(
        path: RouteNames.phone,
        builder: (_, __) => const Scaffold(body: Text('Phone login')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      accountDeletionRepositoryProvider.overrideWithValue(
        AccountDeletionRepository(client),
      ),
      authNotifierProvider.overrideWith(_FakeAuthNotifier.new),
      localSessionCleanupProvider.overrideWithValue(storage.clear),
    ],
    child: MaterialApp.router(routerConfig: router),
  ));
  await tester.pumpAndSettle();
}

Future<void> _reveal(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    180,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

final _submit = find.widgetWithText(FilledButton, 'Permanently delete account');

void main() {
  testWidgets('allowed accounts see the deletion and retention details',
      (tester) async {
    await _pumpFlow(tester, _DeletionApi(), _FakeStorage());
    expect(find.text('What we delete'), findsOneWidget);
    expect(find.text('What we keep'), findsOneWidget);
    expect(find.text('Privacy Policy · Data deletion'), findsOneWidget);
  });

  testWidgets('blocked accounts can open the matching screen and recheck',
      (tester) async {
    final api = _DeletionApi()
      ..eligibility = {'can_delete': false, 'blockers': [_blocker]};
    await _pumpFlow(tester, api, _FakeStorage());

    expect(find.text('Use or withdraw your wallet balance first.'), findsOneWidget);
    expect(_submit, findsNothing);
    expect(api.deleteCalls, 0);

    final action = find.text('Open wallet');
    await _reveal(tester, action);
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(find.text('Blocker destination'), findsOneWidget);

    api.eligibility = _allowed;
    final context = tester.element(find.text('Blocker destination'));
    GoRouter.of(context).pop();
    await tester.pumpAndSettle();
    expect(find.text('What we delete'), findsOneWidget);
  });

  testWidgets('confirmation requires the exact word DELETE', (tester) async {
    final api = _DeletionApi();
    await _pumpFlow(tester, api, _FakeStorage());
    final field = find.byType(TextField);
    await _reveal(tester, field);
    await _reveal(tester, _submit);
    expect(tester.widget<FilledButton>(_submit).onPressed, isNull);

    await tester.enterText(field, 'delete');
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(_submit).onPressed, isNull);

    await tester.enterText(field, 'DELETE');
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(_submit).onPressed, isNotNull);
    expect(api.deleteCalls, 0);
  });

  testWidgets('success clears the local session and opens phone login',
      (tester) async {
    final api = _DeletionApi();
    final storage = _FakeStorage();
    await _pumpFlow(tester, api, storage);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DeleteAccountScreen)),
    );
    expect(container.read(authNotifierProvider), isA<AuthAuthenticated>());

    final reason = find.text('Privacy concerns');
    await _reveal(tester, reason);
    await tester.tap(reason);
    final field = find.byType(TextField);
    await _reveal(tester, field);
    await tester.enterText(field, 'DELETE');
    await _reveal(tester, _submit);
    await tester.tap(_submit);
    await tester.pumpAndSettle();

    expect(api.deleteCalls, 1);
    expect(api.reason, 'Privacy concerns');
    expect(storage.cleared, isTrue);
    expect(container.read(authNotifierProvider), isA<AuthUnauthenticated>());
    expect(find.text('Phone login'), findsOneWidget);
    expect(find.text('Your account has been deleted.'), findsOneWidget);
  });

  testWidgets('a 409 replaces confirmation with blockers and keeps the session',
      (tester) async {
    final api = _DeletionApi()..conflict = true;
    final storage = _FakeStorage();
    await _pumpFlow(tester, api, storage);

    final field = find.byType(TextField);
    await _reveal(tester, field);
    await tester.enterText(field, 'DELETE');
    await _reveal(tester, _submit);
    await tester.tap(_submit);
    await tester.pumpAndSettle();

    expect(api.deleteCalls, 1);
    expect(storage.cleared, isFalse);
    expect(find.text('Use or withdraw your wallet balance first.'), findsOneWidget);
    expect(find.text('Open wallet'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);

    await tester.tap(find.text('Check again'));
    await tester.pumpAndSettle();
    await _reveal(tester, _submit);
    expect(tester.widget<FilledButton>(_submit).onPressed, isNull);
  });

  testWidgets('a failed eligibility check can be retried', (tester) async {
    final api = _DeletionApi()..checkUnavailable = true;
    await _pumpFlow(tester, api, _FakeStorage());

    expect(find.text('We couldn’t check your account. Please try again.'),
        findsOneWidget);
    api.checkUnavailable = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('What we delete'), findsOneWidget);
  });
}
