import 'package:flutter/material.dart';
import 'package:sportm8s/features/auth/data/auth_connection_type.dart';
import 'package:sportm8s/features/aggreements/presentation/screens/aggreements_screen.dart';
import 'package:sportm8s/features/auth/presentation/screens/email_auth_screen.dart';
import 'package:sportm8s/features/auth/presentation/screens/email_verified_screen.dart';
import 'package:sportm8s/features/auth/presentation/screens/email_verify_screen.dart';
import 'package:sportm8s/features/auth/presentation/screens/login_screen.dart';
import 'package:sportm8s/features/auth/presentation/screens/password_reset_success_screen.dart';
import 'package:sportm8s/features/credits/presentation/credits_screen.dart';
import 'package:sportm8s/features/home/presentation/home_screen.dart';
import 'package:sportm8s/features/user/presentation/change_display_profile_screen.dart';

/// Named routes of the app. The start screen is [AuthGate], set as `home`.
final Map<String, WidgetBuilder> appRoutes = {
  '/login': (context) => const LoginScreen(),
  '/email-signin': (context) => const EmailAuthScreen(authConnectionType: APIAuthConnectionType.Login),
  '/email-signup': (context) => const EmailAuthScreen(authConnectionType: APIAuthConnectionType.Signup,),
  '/aggreements': (context) => const AggreementsScreen(),
  '/change-profile-screen': (context) => const ChangeDisplayProfileScreen(),
  '/map-root-screen': (context) => const HomeScreen(),
  '/email-verify': (context) => const EmailVerifyScreen(),
  '/email-verified': (context) => const EmailVerifiedScreen(),
  '/password-reset': (context) => const PasswordResetSuccessScreen(),
  '/credits': (context) => const CreditsScreen(),
};
