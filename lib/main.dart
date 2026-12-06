import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sportm8s/app/sportm8s_app.dart';
import 'package:sportm8s/core/logging/logger_config.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize logger before running the app
  LoggerConfig.initialize(
    isDevelopment: const bool.fromEnvironment('dart.vm.product') == false,
  );

  // Add error logging using the new logger
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    LoggerConfig.logger.e('Flutter Error', error: details.exception, stackTrace: details.stack);
  };

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    LoggerConfig.logger.i('Firebase initialized successfully');
  } catch (e, stackTrace) {
    LoggerConfig.logger.e('Firebase initialization error', error: e, stackTrace: stackTrace);
  }

  List<DeviceOrientation> orientations = [DeviceOrientation.portraitUp];
  await SystemChrome.setPreferredOrientations(orientations);

  runApp(const ProviderScope(child: SportM8sApp()));
}
