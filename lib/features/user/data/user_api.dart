import 'dart:async';
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/io_client.dart';
import 'package:sportm8s/core/config/app_environment.dart';
import 'package:sportm8s/features/user/domain/profile_display_property_type.dart';
import 'package:sportm8s/core/logging/logger_service.dart';
import 'package:sportm8s/core/network/api_result.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sportm8s/core/network/api_client.dart';

final userApiProvider = Provider((ref) {
  final serverService = ref.read(apiClientProvider);
  return UserApi(serverService);
});

class UserApi {
  final LoggerService _logger = LoggerService();
  final ApiClient _serverService;

  UserApi(this._serverService);

  Future<void> updateUserData(User user, IOClient client, String token) async {
    try {
      final userData = {
        'email': user.email,
        'displayName': user.displayName,
        'photoURL': user.photoURL,
        'lastUpdated': DateTime.now().toIso8601String(),
      };

      //TODO replace client with _serverService method for constistency
      //it need to be changed because the api endpoint prefix is confusing with other similar methods
      final response = await client.post(
        Uri.parse('${AppEnvironment.baseUrl}/api/user/update'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(userData),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) {
        _logger.error('Failed to update user data. Status: ${response.statusCode}');
        _logger.error('Response body: ${response.body}');
      } else {
        _logger.info('User data successfully updated');
      }
    } catch (e) {
      _logger.error('Error updating user data: $e');
    }
  }

  Future<ApiResult<bool>> updateAgreement({
    required String agreementName,
    required DateTime acceptedAt,
  }) async {
    final result = await _serverService.request(
      HttpMethod.patch,
      'User/agreements',
      body: {
        'agreementName': agreementName,
        'acceptedAt': acceptedAt.toIso8601String(),
      },
    );
    return result.mapData((_) => true);
  }

  Future<void> resetAllAgreements() async{
    try {
      await _serverService.post(
        'User/agreementsReset',
      );
    } catch (e) {
      rethrow;
    }
  }

  /// Whether the signed-in user accepted the agreement. A failed request is an
  /// [ErrorResult], not "not accepted".
  Future<ApiResult<bool>> checkAgreementStatus(String agreementName) async {
    final result = await _serverService.request(HttpMethod.get, 'user/agreement/$agreementName');
    return result.mapData((payload) {
      final data = payload.data;
      return data is Map && data['isAccepted'] == true;
    });
  }

  /// The signed-in user's photo URL, or an empty string when there is none or
  /// it can't be loaded (the avatar then shows a letter or an icon).
  Future<String> getUserProfileURL() => _getPictureURL("User/profileUrl");

  /// Same as [getUserProfileURL], for another user.
  Future<String> getOtherUserProfileURL(String userID) => _getPictureURL("User/userAvatarUrl/$userID");

  Future<String> _getPictureURL(String endpoint) async {
    final result = await _serverService.request(HttpMethod.get, endpoint);
    return switch (result.mapData((payload) => _firstStringOrEmpty(payload.data))) {
      OkResult<String>(:final data) || OkResultPaginated<String>(:final data) => data,
      // Already logged by the client.
      ErrorResult<String>() => "",
    };
  }

  /// One text field of the signed-in user's profile; empty when not set yet.
  Future<ApiResult<String>> getProfileDisplayParam(ProfileDisplayPropertyType type) async {
    final endpoint = switch (type) {
      ProfileDisplayPropertyType.Name => "User/profileName",
      ProfileDisplayPropertyType.Surname => "User/profileSurname",
      ProfileDisplayPropertyType.DisplayName => "User/profileDisplayName",
    };
    final result = await _serverService.request(HttpMethod.get, endpoint);
    return result.mapData((payload) {
      final value = _firstStringOrEmpty(payload.data);
      return _legacyPlaceholders.contains(value) ? "" : value;
    });
  }

  /// Older app versions put these texts into the profile fields when a value
  /// was missing, and could save them to the server.
  static const Set<String> _legacyPlaceholders = {"Profile Name is null", "Error while loading data", "Error"};

  /// The profile endpoints answer with a flat object whose first value is the
  /// requested field (e.g. `{"profileName": "Jan"}`).
  static String _firstStringOrEmpty(dynamic data) {
    final value = data is Map ? data.values.firstOrNull : data;
    if (value == null) return "";
    if (value is String) return value;
    throw FormatException("Expected a text value, got: $data");
  }

  /// The backend (Cosmos) ID of the signed-in user. Use `currentUserProvider`
  /// instead of calling this directly: it caches the ID per signed-in account.
  ///
  /// Never returns a placeholder string. An empty or unexpected payload is an
  /// [ErrorResult] with `ApiErrorCodes.invalidResponse`.
  Future<ApiResult<String>> getUserID() async {
    final result = await _serverService.request(HttpMethod.get, "User/getUserID");
    final userID = result.mapData((payload) => _parseUserID(payload.data));
    if (userID is ErrorResult<String>) {
      _logger.error("Could not load the user ID | status: ${userID.statusCode} | ${userID.error.errorMessage}");
    }
    return userID;
  }

  /// The endpoint answers with a flat object whose first value is the ID
  /// (e.g. `{"userID": "..."}`). A bare string is accepted too.
  static String _parseUserID(dynamic data) {
    final value = (data is Map && data.isNotEmpty) ? data.values.first : data;
    if (value is String && value.isNotEmpty) {
      return value;
    }
    throw FormatException("No user ID in response: $data");
  }

  Future<ApiResult<bool>> setProfileDisplayParam(String value, ProfileDisplayPropertyType type) async {
    final typeString = type.name;
    final result = await _serverService.request(
      HttpMethod.patch,
      "User/setProfileDisplayParam/$typeString",
      body: {
        'Value': value,
        'Type': typeString,
      },
    );
    return result.mapData((_) => true);
  }
} 