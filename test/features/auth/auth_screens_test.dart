import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sportm8s/core/logging/logger_config.dart';
import 'package:sportm8s/features/auth/data/auth_connection_api.dart';
import 'package:sportm8s/features/auth/data/auth_connection_type.dart';
import 'package:sportm8s/features/auth/data/auth_service.dart';
import 'package:sportm8s/features/auth/presentation/screens/email_auth_screen.dart';
import 'package:sportm8s/features/auth/presentation/screens/email_verified_screen.dart';
import 'package:sportm8s/features/auth/presentation/screens/email_verify_screen.dart';
import 'package:sportm8s/features/auth/presentation/screens/login_screen.dart';
import 'package:sportm8s/features/auth/presentation/screens/password_reset_success_screen.dart';
import 'package:sportm8s/features/auth/presentation/screens/reset_password_screen.dart';
import 'package:sportm8s/features/auth/presentation/widgets/auth_field_validation_helper.dart';
import 'package:sportm8s/features/user/data/profile_storage.dart';
import 'package:sportm8s/shared/theme/sportm8s_theme.dart';

class _FakeUser extends Fake implements User {
  @override
  final bool emailVerified;

  _FakeUser({this.emailVerified = true});

  @override
  String get uid => 'uid';

  @override
  String? get email => 'somebody.with.a.long.address@example-domain.com';
}

class _FakeAuthService extends Fake implements AuthService {
  AuthResult result = AuthResult.success(_FakeUser());
  Completer<AuthResult>? pending;
  String? resetError;
  String? lastEmail;
  int calls = 0;
  int verificationEmails = 0;
  bool verified = false;
  bool checkFails = false;

  Future<AuthResult> _answer() {
    calls++;
    return pending?.future ?? Future.value(result);
  }

  @override
  User? get currentUser => _FakeUser(emailVerified: false);

  @override
  Future<AuthResult> signInWithGoogle() => _answer();

  @override
  Future<AuthResult> signInWithEmailPassword(String email, String password) {
    lastEmail = email;
    return _answer();
  }

  @override
  Future<AuthResult> signUpWithEmailPassword(String email, String password) => _answer();

  @override
  Future<bool> hasUserVerifiedEmail() async => checkFails ? throw Exception('offline') : verified;

  @override
  Future<String?> sendVerificationEmail() async {
    verificationEmails++;
    return null;
  }

  @override
  Future<String?> sendPasswordResetEmail(String email) async => resetError;
}

class _FakeConnectionApi extends Fake implements AuthConnectionApi {
  bool connected = true;

  @override
  Future<bool> connectToServer(APIAuthConnectionType authConnectionType) async => connected;
}

void main() {
  setUpAll(LoggerConfig.initialize);

  late _FakeAuthService auth;
  late _FakeConnectionApi connection;

  setUp(() {
    auth = _FakeAuthService();
    connection = _FakeConnectionApi();
  });

  Future<void> show(WidgetTester tester, Widget screen, {String locale = 'en'}) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(ProviderScope(
      overrides: [
        authServiceProvider.overrideWithValue(auth),
        authConnectionApiProvider.overrideWithValue(connection),
      ],
      child: MaterialApp(
        theme: SportM8sTheme.dark(),
        locale: Locale(locale),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: screen,
        routes: {
          '/aggreements': (_) => const Text('AGREEMENTS'),
          '/email-verify': (_) => const Text('VERIFY'),
        },
      ),
    ));
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.tap(find.text(text));
    await settle(tester);
  }

  for (final locale in ['en', 'pl']) {
    testWidgets('all screens fit a small phone ($locale)', (tester) async {
      for (final screen in const [
        LoginScreen(),
        EmailAuthScreen(key: ValueKey('in'), authConnectionType: APIAuthConnectionType.Login),
        EmailAuthScreen(key: ValueKey('up'), authConnectionType: APIAuthConnectionType.Signup),
        EmailVerifyScreen(),
        EmailVerifiedScreen(),
        PasswordResetSuccessScreen(),
        ResetPasswordScreen(),
      ]) {
        await show(tester, screen, locale: locale);
        expect(tester.takeException(), isNull, reason: '$screen');
        await tester.pumpWidget(const SizedBox());
      }
    });
  }

  group('validators', () {
    test('accept plus tags and long domains', () {
      expect(AuthFieldValidationHelper.validateEmail(' me+sport@mail.example.museum ', null), isNull);
      expect(AuthFieldValidationHelper.validateEmail('me@mail', null), isNotNull);
      expect(AuthFieldValidationHelper.validateEmail('', null), isNotNull);
    });

    test('strength rules apply to new passwords only', () {
      expect(AuthFieldValidationHelper.validateExistingPassword('simple', null), isNull);
      expect(AuthFieldValidationHelper.validateNewPassword('simple', null), isNotNull);
      expect(AuthFieldValidationHelper.validateNewPassword('longenough1', null), isNotNull);
      expect(AuthFieldValidationHelper.validateNewPassword('Longenough1', null), isNull);
    });
  });

  group('Google sign-in', () {
    testWidgets('a second tap is ignored while signing in', (tester) async {
      auth.pending = Completer();
      await show(tester, const LoginScreen());

      await tester.tap(find.text('Continue with Google'));
      await settle(tester);
      await tester.tap(find.text('Continue with Google'), warnIfMissed: false);
      await settle(tester);
      expect(auth.calls, 1);

      auth.pending!.complete(auth.result);
      await settle(tester);
      expect(find.text('AGREEMENTS'), findsOneWidget);
    });

    testWidgets('cancelling shows no error', (tester) async {
      auth.result = const AuthResult.failure(AuthErrorCodes.cancelled);
      await show(tester, const LoginScreen());
      await tapText(tester, 'Continue with Google');

      expect(find.byType(SnackBar), findsNothing);
      expect(find.text('Continue with Google'), findsOneWidget);
    });

    testWidgets('unreachable server keeps the user on the login screen', (tester) async {
      connection.connected = false;
      await show(tester, const LoginScreen());
      await tapText(tester, 'Continue with Google');

      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('AGREEMENTS'), findsNothing);
    });
  });

  group('email sign-in', () {
    const login = EmailAuthScreen(authConnectionType: APIAuthConnectionType.Login);

    Future<void> fill(WidgetTester tester, String email, String password) async {
      await tester.enterText(find.byType(TextFormField).first, email);
      await tester.enterText(find.byType(TextFormField).last, password);
      await settle(tester);
    }

    testWidgets('trims the email and continues', (tester) async {
      await show(tester, login);
      await fill(tester, 'me@mail.com ', 'simple');
      await tapText(tester, 'Sign In');

      expect(auth.lastEmail, 'me@mail.com');
      expect(find.text('AGREEMENTS'), findsOneWidget);
    });

    testWidgets('wrong credentials are explained in Polish', (tester) async {
      auth.result = const AuthResult.failure('invalid-credential');
      await show(tester, login, locale: 'pl');
      await fill(tester, 'me@mail.com', 'simple');
      await tapText(tester, 'Zaloguj się');

      expect(find.text('Nieprawidłowy email lub hasło.'), findsOneWidget);
    });

    testWidgets('unverified account goes to the verification screen', (tester) async {
      auth.result = AuthResult.success(_FakeUser(emailVerified: false));
      await show(tester, login);
      await fill(tester, 'me@mail.com', 'simple');
      await tapText(tester, 'Sign In');

      expect(find.text('VERIFY'), findsOneWidget);
    });
  });

  group('email verification', () {
    testWidgets('survives failed checks and continues once verified', (tester) async {
      auth.checkFails = true;
      await show(tester, const EmailVerifyScreen());
      await tester.pump(const Duration(seconds: 4));
      expect(tester.takeException(), isNull);

      auth
        ..checkFails = false
        ..verified = true;
      await tester.pump(const Duration(seconds: 4));
      await settle(tester);
      expect(find.text('AGREEMENTS'), findsOneWidget);
    });

    testWidgets('resending starts a cooldown', (tester) async {
      await show(tester, const EmailVerifyScreen());
      await tapText(tester, 'Send the email again');

      expect(auth.verificationEmails, 1);
      expect(find.textContaining('Send again in'), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      for (var i = 0; i < 31; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(find.text('Send the email again'), findsOneWidget);
    });
  });

  group('password reset', () {
    testWidgets('a failure shows an error and the form stays usable', (tester) async {
      auth.resetError = 'network-request-failed';
      await show(tester, const ResetPasswordScreen(initialEmail: 'me@mail.com'));
      await tapText(tester, 'Send');
      expect(find.byType(SnackBar), findsOneWidget);

      auth.resetError = null;
      await tapText(tester, 'Send');
      expect(find.textContaining('me@mail.com'), findsOneWidget);
      expect(find.text('Send'), findsNothing);
    });
  });

  test('profile confirmation is remembered per account', () async {
    SharedPreferences.setMockInitialValues({'ProfileDisplayChanged': true});
    final storage = await ProfileStorage.getInstance();

    expect(storage.hasConfirmedProfile('a'), isTrue);

    await storage.releaseLegacyFlag('a');
    expect(storage.hasConfirmedProfile('a'), isTrue);
    expect(storage.hasConfirmedProfile('b'), isFalse);

    await storage.markProfileConfirmed('b');
    await storage.releaseLegacyFlag('b');
    expect(storage.hasConfirmedProfile('b'), isTrue);
  });
}
