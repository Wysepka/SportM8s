import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sportm8s/features/auth/data/auth_connection_type.dart';
import 'package:sportm8s/core/logging/logger_service.dart';
import 'package:sportm8s/features/auth/data/auth_service.dart';
import 'package:sportm8s/features/aggreements/presentation/screens/aggreements_screen.dart';
import 'package:sportm8s/features/auth/presentation/screens/login_screen.dart';
import 'package:sportm8s/features/auth/presentation/sign_out_flow.dart';
import 'package:sportm8s/features/auth/presentation/widgets/auth_scaffold.dart';
import 'package:sportm8s/features/auth/data/auth_connection_api.dart';
import 'package:sportm8s/shared/animations/pulse.dart';
import 'package:sportm8s/shared/widgets/brand_title.dart';

enum _GateStatus { checking, signedOut, connectFailed }

/// The app's start screen (B11 / TODO #56).
///
/// It decides **once**, on app start, from the persisted Firebase session:
/// - no user, or an email user who has not verified the address → [LoginScreen];
/// - a verified user → connects to the backend (same call as a fresh login),
///   then continues to the agreements check and the map, skipping the login.
///
/// It deliberately does not react to later auth changes. The login screens
/// navigate on their own after a sign-in, and sign-out goes through
/// [signOutAndReturnToLogin], which resets the navigation stack.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final LoggerService _logger = LoggerService();
  _GateStatus _status = _GateStatus.checking;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  Future<void> _resolve() async {
    if (_status != _GateStatus.checking) {
      setState(() => _status = _GateStatus.checking);
    }

    final container = ProviderScope.containerOf(context, listen: false);

    User? user;
    try {
      // First value of the auth stream = the session restored from disk.
      user = await container.read(authStateProvider.future);
    } catch (error, stackTrace) {
      _logger.error('Could not read the persisted auth state, showing login', error, stackTrace);
    }
    if (!mounted) return;

    if (user == null) {
      _logger.info('No persisted session, showing login');
      setState(() => _status = _GateStatus.signedOut);
      return;
    }

    if (!await _isVerified(container.read(authServiceProvider), user)) {
      if (!mounted) return;
      _logger.info('Persisted session has an unverified email, showing login');
      setState(() => _status = _GateStatus.signedOut);
      return;
    }

    final connected = await container.read(authConnectionApiProvider).connectToServer(APIAuthConnectionType.Login);
    if (!mounted) return;

    if (!connected) {
      _logger.error('Resuming session: could not connect to the server');
      setState(() => _status = _GateStatus.connectFailed);
      return;
    }

    _logger.info('Resumed session, skipping login');
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      settings: const RouteSettings(name: '/aggreements'),
      builder: (_) => const AggreementsScreen(),
    ));
  }

  /// Google (federated) accounts are verified by their provider. Email/password
  /// accounts need `emailVerified`; the cached flag can be stale (the link may
  /// have been opened while the app was closed), so it is refreshed if false.
  Future<bool> _isVerified(AuthService authService, User user) async {
    final usesPassword = user.providerData.any((info) => info.providerId == 'password');
    if (!usesPassword || user.emailVerified) {
      return true;
    }

    try {
      return await authService.hasUserVerifiedEmail();
    } catch (error, stackTrace) {
      _logger.error('Could not refresh email verification, treating as unverified', error, stackTrace);
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    switch (_status) {
      case _GateStatus.signedOut:
        return const LoginScreen();
      case _GateStatus.checking:
        return const AuthScaffold(
          header: Column(
            children: [
              Pulse(child: AuthBrandMark(size: 104)),
              SizedBox(height: 20),
              BrandWordmark(fontSize: 36),
            ],
          ),
          children: [Center(child: CircularProgressIndicator())],
        );
      case _GateStatus.connectFailed:
        return _buildConnectFailed(context);
    }
  }

  Widget _buildConnectFailed(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return AuthScaffold(
      header: const AuthStatusIcon(icon: Icons.cloud_off_rounded),
      message: l10n?.auth_ResumeConnectFailed ??
          'Could not connect to the server. Check your connection and try again.',
      children: [
        AuthPrimaryButton(
          icon: Icons.refresh_rounded,
          label: l10n?.common_Retry ?? 'Retry',
          onPressed: _resolve,
        ),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: () => signOutAndReturnToLogin(context, confirm: false),
          icon: const Icon(Icons.logout_rounded),
          label: Text(l10n?.auth_SignOut ?? 'Sign out'),
        ),
      ],
    );
  }
}
