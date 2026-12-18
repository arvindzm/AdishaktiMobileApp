import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../../../core/storage/session_storage.dart';

class AssociatePasswordService {
  static String get baseUrl => kIsWeb ? 'http://192.168.1.4:5001/api' : 'http://192.168.1.4:5001/api';

  static final Dio _dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  );

  static Future<Options> _getAuthOptions() async {
    final token = await SessionStorage.getToken();
    if (token == null || token.trim().isEmpty) {
      throw Exception('Unauthorized [401]: JWT session token is missing. Please log in again.');
    }
    return Options(headers: {'Authorization': 'Bearer $token'});
  }

  /// Changes Associate password via backend APIs without logging sensitive credentials.
  static Future<Map<String, dynamic>> changePassword({
    required String oldPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    if (oldPassword.isEmpty) {
      return {'success': false, 'message': 'Please enter your current old password.'};
    }
    if (newPassword.length < 6) {
      return {'success': false, 'message': 'New password must be at least 6 characters long.'};
    }
    if (newPassword != confirmPassword) {
      return {'success': false, 'message': 'New password and confirm password do not match.'};
    }
    if (oldPassword == newPassword) {
      return {'success': false, 'message': 'New password cannot be identical to current password.'};
    }

    try {
      final options = await _getAuthOptions();
      final userId = await SessionStorage.getUserId() ?? '';

      final payload = {
        'currentPassword': oldPassword,
        'oldPassword': oldPassword,
        'newPassword': newPassword,
        'confirmPassword': confirmPassword,
        if (userId.isNotEmpty) 'loginId': userId,
      };

      // Real route (associate API spec): PUT /associates/me/password
      final candidateEndpoints = <String>['/associates/me/password'];

      DioException? lastDioError;
      for (final endpoint in candidateEndpoints) {
        try {
          final response = await _dio.put(
            endpoint,
            data: payload,
            options: options,
          );

          if (response.statusCode == 200 || response.statusCode == 201) {
            final resData = response.data;
            if (resData is Map && resData['success'] == false) {
              final msg = resData['message']?.toString() ?? resData['error']?.toString();
              return {
                'success': false,
                'message': msg ?? 'Password change failed. Please verify your current password.',
              };
            }
            final msg = resData is Map ? resData['message']?.toString() : null;
            return {
              'success': true,
              'message': msg ?? 'Password updated successfully! Please use your new password next time.',
            };
          }
        } on DioException catch (e) {
          lastDioError = e;
          if (e.response?.statusCode == 404) continue;
        } catch (_) {}
      }

      if (lastDioError?.response?.statusCode == 404) {
        return {'success': false, 'message': 'Change password is not available on the server yet. Please contact the Adi Shakti office.'};
      }
      if (lastDioError != null && lastDioError.response == null) {
        return {'success': false, 'message': 'Unable to connect to the server. Please check your network and try again.'};
      }
      if (lastDioError != null && lastDioError.response?.data is Map) {
        final errorMsg = lastDioError.response?.data['message']?.toString() ??
            lastDioError.response?.data['error']?.toString();
        if (errorMsg != null && errorMsg.isNotEmpty) {
          return {'success': false, 'message': errorMsg};
        }
      }

      return {
        'success': false,
        'message': 'Password could not be changed. Server did not accept the request, please try again later.',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Failed to change password. Please verify network connection or current password.',
      };
    }
  }
}
