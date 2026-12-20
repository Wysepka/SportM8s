import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sportm8s/core/logging/logger_config.dart';
import 'package:sportm8s/core/network/api_error.dart';
import 'package:sportm8s/core/network/api_result.dart';
import 'package:sportm8s/features/aggreements/data/aggreement_storage.dart';
import 'package:sportm8s/features/aggreements/domain/aggreement_type.dart';
import 'package:sportm8s/features/aggreements/presentation/screens/aggreements_screen.dart';
import 'package:sportm8s/features/auth/data/auth_service.dart';
import 'package:sportm8s/features/user/data/profile_storage.dart';
import 'package:sportm8s/features/user/data/user_api.dart';
import 'package:sportm8s/shared/theme/sportm8s_theme.dart';

class _FakeUser extends Fake implements User {
  @override
  final String uid;

  _FakeUser(this.uid);
}

class _FakeAuthService extends Fake implements AuthService {
  final String uid;

  _FakeAuthService(this.uid);

  @override
  User? get currentUser => _FakeUser(uid);
}

class _FakeUserApi extends Fake implements UserApi {
  final Set<String> accepted = {};
  bool checkFails = false;
  bool saveFails = false;

  ErrorResult<bool> get _error =>
      ErrorResult(error: ApiError(errorCode: ApiErrorCodes.unknown, errorMessage: 'boom'), statusCode: 500);

  @override
  Future<ApiResult<bool>> checkAgreementStatus(String agreementName) async =>
      checkFails ? _error : OkResult(data: accepted.contains(agreementName), statusCode: 200);

  @override
  Future<ApiResult<bool>> updateAgreement({required String agreementName, required DateTime acceptedAt}) async {
    if (saveFails) return _error;
    accepted.add(agreementName);
    return const OkResult(data: true, statusCode: 200);
  }
}

void main() {
  setUpAll(() {
    LoggerConfig.initialize();
    SharedPreferences.setMockInitialValues({});
  });

  late _FakeUserApi api;
  setUp(() {
    api = _FakeUserApi();
    // A document cached by an earlier test never completes in the next one.
    rootBundle.clear();
  });

  Future<void> settle(WidgetTester tester) async {
    // Reading the document from the asset bundle needs real time.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  Future<void> show(WidgetTester tester, {required String uid, String locale = 'en', Size? size}) async {
    tester.view.physicalSize = size ?? const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(ProviderScope(
      overrides: [
        authServiceProvider.overrideWithValue(_FakeAuthService(uid)),
        authStateProvider.overrideWith((ref) => Stream.value(_FakeUser(uid))),
        userApiProvider.overrideWithValue(api),
      ],
      child: MaterialApp(
        theme: SportM8sTheme.dark(),
        locale: Locale(locale),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const AggreementsScreen(),
        routes: {
          '/map-root-screen': (_) => const Text('HOME'),
          '/change-profile-screen': (_) => const Text('PROFILE'),
        },
      ),
    ));
    await settle(tester);
    await settle(tester);
  }

  bool checkboxEnabled(WidgetTester tester) =>
      tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).onChanged != null;

  Future<void> scrollToEnd(WidgetTester tester) async {
    final view = find.byType(SingleChildScrollView);
    final position = tester.state<ScrollableState>(
      find.descendant(of: view, matching: find.byType(Scrollable)).first,
    ).position;
    position.jumpTo(position.maxScrollExtent);
    await settle(tester);
  }

  Future<void> acceptDocument(WidgetTester tester) async {
    await scrollToEnd(tester);
    await tester.tap(find.byType(CheckboxListTile));
    await settle(tester);
    await tester.tap(find.byIcon(Icons.check_rounded));
    await settle(tester);
    await settle(tester);
  }

  for (final (locale, first, second) in [
    ('en', 'Document 1 of 2', 'Document 2 of 2'),
    ('pl', 'Dokument 1 z 2', 'Dokument 2 z 2'),
  ]) {
    testWidgets('both documents are read and accepted in order ($locale)', (tester) async {
      await show(tester, uid: 'flow-$locale', locale: locale);
      expect(tester.takeException(), isNull);
      expect(find.text(first), findsOneWidget);
      expect(checkboxEnabled(tester), isFalse);

      await acceptDocument(tester);
      expect(api.accepted, {AggreementType.PrivacyPolicy.storageKey});
      expect(find.text(second), findsOneWidget);
      // The second document has to be read too.
      expect(checkboxEnabled(tester), isFalse);

      await acceptDocument(tester);
      expect(api.accepted, hasLength(2));
      expect(find.text('PROFILE'), findsOneWidget);
    });
  }

  testWidgets('a document that needs no scrolling can be accepted', (tester) async {
    await show(tester, uid: 'tall', size: const Size(800, 20000));
    expect(checkboxEnabled(tester), isTrue);
  });

  testWidgets('a consent the server did not save is not treated as given', (tester) async {
    api.saveFails = true;
    await show(tester, uid: 'save-fails');
    await acceptDocument(tester);

    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('Document 1 of 2'), findsOneWidget);
    final storage = await AggreementStorage.getInstance();
    expect(storage.isAccepted('save-fails', AggreementType.PrivacyPolicy), isFalse);
  });

  testWidgets('accepted earlier: continues without asking', (tester) async {
    api.accepted.addAll(AggreementType.required.map((type) => type.storageKey));
    await (await ProfileStorage.getInstance()).markProfileConfirmed('known');
    await show(tester, uid: 'known');
    expect(find.text('HOME'), findsOneWidget);
  });

  testWidgets('server down: only the account that accepted here gets through', (tester) async {
    final storage = await AggreementStorage.getInstance();
    for (final type in AggreementType.required) {
      await storage.setAccepted('offline', type, true);
    }
    api.checkFails = true;

    await show(tester, uid: 'offline');
    expect(find.text('PROFILE'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await show(tester, uid: 'somebody-else');
    expect(find.text('PROFILE'), findsNothing);
    expect(find.text('Could not check your agreements'), findsOneWidget);

    api.checkFails = false;
    await tester.tap(find.text('Retry'));
    await settle(tester);
    await settle(tester);
    expect(find.text('Document 1 of 2'), findsOneWidget);
  });
}
