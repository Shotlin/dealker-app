import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pinput/pinput.dart';

import 'package:dealker_app/core/theme/app_theme.dart';
import 'package:dealker_app/features/auth/presentation/providers/auth_notifier.dart';
import 'package:dealker_app/features/auth/presentation/providers/auth_state.dart';
import 'package:dealker_app/features/auth/presentation/screens/otp_verify_screen.dart';
import 'package:dealker_app/features/auth/presentation/screens/phone_entry_screen.dart';
import 'package:dealker_app/features/auth/presentation/widgets/web_auth_frame.dart';

const _phone = '9876543210';

class _FakeAuth extends AuthNotifier {
  _FakeAuth({this.initialState = const AuthUnauthenticated()});

  final AuthState initialState;
  final sentTo = <String>[];
  final verifications = <({String phone, String code})>[];

  @override
  AuthState build() => initialState;

  @override
  Future<void> sendOtp(String phone) async {
    sentTo.add(phone);
    state = const AuthLoading();
  }

  @override
  Future<void> verifyOtp({required String phone, required String otp}) async {
    verifications.add((phone: phone, code: otp));
    state = const AuthLoading();
  }

  void finishLoading() => state = const AuthUnauthenticated();
}

Future<void> _show(
  WidgetTester tester,
  Widget screen, {
  required double width,
  required _FakeAuth auth,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 844);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [authNotifierProvider.overrideWith(() => auth)],
      child: ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, __) =>
            MaterialApp(theme: AppTheme.lightTheme, home: screen),
      ),
    ),
  );
  await tester.pump();
}

Finder _image(String asset) => find.byWidgetPredicate(
      (widget) =>
          widget is Image &&
          widget.image is AssetImage &&
          (widget.image as AssetImage).assetName == asset,
    );

bool _hasFieldFocus(WidgetTester tester) =>
    tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus;

void main() {
  const phoneScreen = PhoneEntryScreen(isWeb: true);
  const otpScreen = OtpVerifyScreen(phone: _phone, isWeb: true);

  testWidgets('1280px shows the brand panel beside an autofocused phone form',
      (tester) async {
    await _show(tester, phoneScreen, width: 1280, auth: _FakeAuth());

    final welcome = find.text('Welcome to Dealkr');
    final phone = find.byType(TextFormField);
    expect(find.text('Dealkr'), findsOneWidget);
    expect(welcome, findsOneWidget);
    expect(find.text('Genuine products'), findsOneWidget);
    expect(find.text('Secure payments'), findsOneWidget);
    expect(find.text('Easy returns'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
    expect(tester.getCenter(welcome).dx, lessThan(640));
    expect(tester.getCenter(phone).dx, greaterThan(704));
    expect(tester.getSize(phone), const Size(440, 56));
    expect(_hasFieldFocus(tester), isTrue);
  });

  testWidgets('800px shows a centered 480px card and logo', (tester) async {
    await _show(tester, phoneScreen, width: 800, auth: _FakeAuth());

    final card = find.ancestor(
      of: find.byType(TextFormField),
      matching: find.byWidgetPredicate(
        (widget) => widget is Container && widget.constraints?.maxWidth == 480,
      ),
    );
    expect(card, findsOneWidget);
    expect(tester.getSize(card).width, 480);
    expect(tester.getCenter(card).dx, closeTo(400, 0.01));
    expect(tester.getCenter(card).dy, closeTo(422, 0.01));
    expect(_image('assets/branding/dealkr-mark.png'), findsOneWidget);
    expect(find.text('Welcome to Dealkr'), findsOneWidget);
    expect(find.text('Genuine products'), findsNothing);
    expect(find.text('Continue'), findsOneWidget);
  });

  testWidgets('390px keeps the phone hero, copy and controls', (tester) async {
    await _show(tester, phoneScreen, width: 390, auth: _FakeAuth());
    await tester.pumpAndSettle();

    final hero = _image('assets/images/dealker-login-hero-illustration.png');
    expect(tester.getSize(hero).width, 390);
    expect(tester.widget<Image>(hero).fit, BoxFit.cover);
    expect(find.byType(WebAuthFrame), findsNothing);
    expect(find.text('Welcome to Dealkr', findRichText: true), findsOneWidget);
    expect(find.text('Genuine products'), findsNothing);
    expect(find.text('Continue'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
    expect(_hasFieldFocus(tester), isFalse);

    await _show(tester, otpScreen, width: 390, auth: _FakeAuth());
    expect(find.byType(WebAuthFrame), findsNothing);
    expect(find.text('Enter 6-digit code'), findsOneWidget);
    expect(_image('assets/images/dealker-otp-background-illustration.png'),
        findsOneWidget);
    expect(_hasFieldFocus(tester), isFalse);
  });

  testWidgets('Enter submits the formatted phone number', (tester) async {
    final auth = _FakeAuth();
    await _show(tester, phoneScreen, width: 1280, auth: auth);

    await tester.enterText(find.byType(TextFormField), '98765 43210x9');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    expect(auth.sentTo, [_phone]);
    expect(find.text('Sending OTP'), findsOneWidget);
  });

  testWidgets('pasting an OTP fills all six boxes and verifies once',
      (tester) async {
    final auth = _FakeAuth();
    await _show(tester, otpScreen, width: 1280, auth: auth);

    expect(find.text('Genuine products'), findsOneWidget);
    expect(find.text('Verify your number'), findsOneWidget);
    expect(find.text('Enter the 6-digit code sent to +91 ••••••3210'),
        findsOneWidget);
    expect(find.text('· You can resend the code in 01:00'), findsOneWidget);

    final input = tester.state<EditableTextState>(find.byType(EditableText));
    expect(_hasFieldFocus(tester), isTrue);
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.getData') return {'text': '123456'};
      if (call.method == 'Clipboard.hasStrings') return {'value': true};
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );

    await input.pasteText(SelectionChangedCause.keyboard);
    await tester.pump(const Duration(milliseconds: 200));

    final pin = find.byType(Pinput);
    for (final digit in '123456'.split('')) {
      expect(
          find.descendant(of: pin, matching: find.text(digit)), findsOneWidget);
    }
    expect(auth.verifications, [(phone: _phone, code: '123456')]);
  });

  testWidgets('Enter submits a complete OTP already in the field',
      (tester) async {
    final auth = _FakeAuth(initialState: const AuthLoading());
    await _show(tester, otpScreen, width: 800, auth: auth);

    // Completion is guarded while a request is loading. Enter can submit the
    // existing code once the form is available again.
    await tester.enterText(find.byType(EditableText), '123456');
    expect(auth.verifications, isEmpty);
    auth.finishLoading();
    await tester.pump();

    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(auth.verifications, [(phone: _phone, code: '123456')]);
  });

  testWidgets('the resend action uses the live countdown', (tester) async {
    final auth = _FakeAuth();
    await _show(tester, otpScreen, width: 1000, auth: auth);
    final resend = find.widgetWithText(TextButton, 'Resend code');
    expect(tester.widget<TextButton>(resend).onPressed, isNull);

    await tester.pump(const Duration(seconds: 2));
    expect(find.text('· You can resend the code in 00:58'), findsOneWidget);
    expect(tester.widget<TextButton>(resend).onPressed, isNull);

    await tester.pump(const Duration(seconds: 58));
    expect(tester.widget<TextButton>(resend).onPressed, isNotNull);
    await tester.tap(resend);
    await tester.pump();

    expect(auth.sentTo, [_phone]);
    expect(tester.widget<TextButton>(resend).onPressed, isNull);
  });
}
