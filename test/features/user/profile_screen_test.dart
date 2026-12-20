import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sportm8s/core/logging/logger_config.dart';
import 'package:sportm8s/core/network/api_error.dart';
import 'package:sportm8s/core/network/api_result.dart';
import 'package:sportm8s/features/auth/data/auth_service.dart';
import 'package:sportm8s/features/user/data/profile_storage.dart';
import 'package:sportm8s/features/user/data/user_api.dart';
import 'package:sportm8s/features/user/domain/profile_display_property_type.dart';
import 'package:sportm8s/features/user/presentation/change_display_profile_screen.dart';
import 'package:sportm8s/shared/theme/sportm8s_theme.dart';

class _FakeUser extends Fake implements User {
  @override
  String get uid => 'uid';

  @override
  String? get email => 'somebody.with.a.long.address@example-domain.com';
}

class _FakeAuthService extends Fake implements AuthService {
  @override
  User? get currentUser => _FakeUser();
}

class _FakeUserApi extends Fake implements UserApi {
  final Map<ProfileDisplayPropertyType, String> values = {
    ProfileDisplayPropertyType.Name: 'Jan',
    ProfileDisplayPropertyType.Surname: 'Kowalski',
    ProfileDisplayPropertyType.DisplayName: 'janek',
  };
  final List<ProfileDisplayPropertyType> saved = [];
  final Set<ProfileDisplayPropertyType> failing = {};
  bool loadFails = false;
  int loads = 0;

  ErrorResult<T> _error<T>() =>
      ErrorResult(error: ApiError(errorCode: ApiErrorCodes.unknown, errorMessage: 'boom'), statusCode: 500);

  @override
  Future<ApiResult<String>> getProfileDisplayParam(ProfileDisplayPropertyType type) async {
    loads++;
    return loadFails ? _error() : OkResult(data: values[type]!, statusCode: 200);
  }

  @override
  Future<String> getUserProfileURL() async => '';

  @override
  Future<ApiResult<bool>> setProfileDisplayParam(String value, ProfileDisplayPropertyType type) async {
    if (failing.contains(type)) return _error();
    saved.add(type);
    values[type] = value;
    return const OkResult(data: true, statusCode: 200);
  }
}

void main() {
  setUpAll(() {
    LoggerConfig.initialize();
    SharedPreferences.setMockInitialValues({});
  });

  late _FakeUserApi api;
  setUp(() => api = _FakeUserApi());

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  Future<void> show(WidgetTester tester, {bool embedded = true, String locale = 'en'}) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(ProviderScope(
      overrides: [
        authServiceProvider.overrideWithValue(_FakeAuthService()),
        authStateProvider.overrideWith((ref) => Stream.value(_FakeUser())),
        userApiProvider.overrideWithValue(api),
      ],
      child: MaterialApp(
        theme: SportM8sTheme.dark(),
        locale: Locale(locale),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ChangeDisplayProfileScreen(embedded: embedded),
        routes: {'/map-root-screen': (_) => const Text('HOME')},
      ),
    ));
    await settle(tester);
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  bool saveEnabled(WidgetTester tester) => tester
      .widget<ButtonStyleButton>(
        find.ancestor(of: find.text('Save'), matching: find.bySubtype<FilledButton>()),
      )
      .enabled;

  Future<void> tapButton(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.tap(find.text(label));
    await settle(tester);
  }

  for (final locale in ['en', 'pl']) {
    testWidgets('fits a small phone ($locale)', (tester) async {
      await show(tester, locale: locale);
      expect(tester.takeException(), isNull);
      expect(find.text('Kowalski'), findsOneWidget);
    });
  }

  testWidgets('saves only the changed field and loads once', (tester) async {
    await show(tester);
    expect(saveEnabled(tester), isFalse);

    await tester.enterText(field('Name'), 'Adam');
    await settle(tester);
    expect(saveEnabled(tester), isTrue);

    await tapButton(tester, 'Save');
    expect(api.saved, [ProfileDisplayPropertyType.Name]);
    expect(find.text('Profile saved'), findsOneWidget);
    expect(saveEnabled(tester), isFalse);
    expect(api.loads, 3);
  });

  testWidgets('a failed save shows an error and keeps the typed text', (tester) async {
    api.failing.add(ProfileDisplayPropertyType.Surname);
    await show(tester);
    await tester.enterText(field('Name'), 'Adam');
    await tester.enterText(field('Surname'), 'Nowak');
    await settle(tester);
    await tapButton(tester, 'Save');

    expect(find.text('Profile saved'), findsNothing);
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('Nowak'), findsOneWidget);
    expect(saveEnabled(tester), isTrue);

    // Only the field that failed is sent again.
    api.failing.clear();
    api.saved.clear();
    tester.state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger)).clearSnackBars();
    await settle(tester);
    await tapButton(tester, 'Save');
    expect(api.saved, [ProfileDisplayPropertyType.Surname]);
  });

  testWidgets('an empty field blocks saving', (tester) async {
    await show(tester);
    await tester.enterText(field('Name'), ' ');
    await settle(tester);
    await tapButton(tester, 'Save');
    expect(api.saved, isEmpty);
    expect(find.text('Name cannot be empty'), findsOneWidget);
  });

  testWidgets('a failed load offers a retry', (tester) async {
    api.loadFails = true;
    await show(tester);
    expect(find.text('Could not load your profile'), findsOneWidget);

    api.loadFails = false;
    await tapButton(tester, 'Retry');
    expect(find.text('Kowalski'), findsOneWidget);
  });

  testWidgets('confirming after sign-in sends everything, remembers it and goes home', (tester) async {
    await show(tester, embedded: false);
    await tapButton(tester, 'Continue');

    expect(api.saved, hasLength(3));
    expect(find.text('HOME'), findsOneWidget);
    expect((await ProfileStorage.getInstance()).hasConfirmedProfile('uid'), isTrue);
  });
}
