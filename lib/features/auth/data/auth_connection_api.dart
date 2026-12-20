import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/io_client.dart';
import 'package:sportm8s/core/config/app_environment.dart';
import 'package:sportm8s/core/logging/logger_service.dart';
import 'package:sportm8s/features/auth/data/auth_connection_type.dart';
import 'package:sportm8s/features/user/data/user_api.dart';

final authConnectionApiProvider = Provider((ref) {
  return AuthConnectionApi(ref.read(userApiProvider));
});

/// Registers the signed-in Firebase user with the backend (`/api/auth/connect`)
/// after a login or sign-up, and pushes the profile of a new user.
class AuthConnectionApi {
  final LoggerService _logger = LoggerService();
  final UserApi _userApi;

  AuthConnectionApi(this._userApi);

  Future<bool> connectToServer(APIAuthConnectionType authConnectionType) async {
    final httpClient = HttpClient()
      ..badCertificateCallback = ((X509Certificate cert, String host, int port) => AppEnvironment.isRunningLocally);
    final client = IOClient(httpClient);
    final baseUrl = AppEnvironment.baseUrl;

    try {
      _logger.info('=== Starting server connection attempt ===');
      _logger.info('Platform: ${defaultTargetPlatform.toString()}');
      _logger.info('Using URL: $baseUrl');

      // Get the current Firebase user
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        _logger.warning('No Firebase user found');
        return false;
      }

      // Get the ID token
      final token = await user.getIdToken();
      if (token == null) {
        _logger.warning('Firebase returned a null ID token');
        return false;
      }

      final uri = Uri.parse('$baseUrl/api/auth/connect');
      _logger.info('Making request to: ${uri.toString()}');

      // Send initial request
      final response = await client.post(
        uri,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(
            {'authConnectionType': AuthConnectionTypeMapper.authConnectionTypeToString(authConnectionType)}
        ),
      ).timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          _logger.error('Request timed out after 10 seconds!');
          throw TimeoutException('Connection timed out');
        },
      );

      _logger.info('Response received!');
      _logger.info('Response status code: ${response.statusCode}');
      _logger.debug('Response headers: ${response.headers}');

      if (response.statusCode == 200) {
        try {
          final responseData = jsonDecode(response.body);
          final isNewUser = responseData['isNewUser'] ?? false;

          if (isNewUser) {
            _logger.info('New user detected, updating user data...');
            final user = FirebaseAuth.instance.currentUser;
            if (user != null) {
              await _userApi.updateUserData(user, client, token);
            }
          }
        } catch (e) {
          _logger.error('Error parsing server response: $e');
          _logger.debug('Response body: ${response.body}');
          return false;
        }
      }

      // Add handling for 500 Internal Server Error
      if (response.statusCode == 500) {
        _logger.error('=== Server Error (500) Details ===');
        _logger.error('Server returned an internal error');
        _logger.error('Response body: ${response.body}');
        _logger.error('Request URL: ${uri.toString()}');
        _logger.debug('Request headers: ${response.request?.headers}');
        return false;
      }

      // Handle redirect manually
      if (response.statusCode == 307) {
        final redirectUrl = response.headers['location'];
        _logger.debug('Response headers for 307: ${response.headers}');

        if (redirectUrl == null) {
          _logger.warning('Received 307 status but no location header was present');
          return response.statusCode == 200;
        }

        _logger.info('Following redirect to: $redirectUrl');
        final redirectResponse = await client.post(
          Uri.parse(redirectUrl),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
        ).timeout(const Duration(seconds: 10));

        _logger.info('Redirect response status: ${redirectResponse.statusCode}');
        _logger.debug('Redirect response headers: ${redirectResponse.headers}');
        _logger.debug('Redirect response body: ${redirectResponse.body}');

        return redirectResponse.statusCode == 200;
      }

      return response.statusCode == 200;
    } catch (e, stackTrace) {
      _logger.error('=== Error Details ===');
      _logger.error('Error connecting to server: $e');
      _logger.error('Stack trace: $stackTrace');
      return false;
    } finally {
      client.close();
    }
  }
}
