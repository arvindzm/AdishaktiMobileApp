import 'package:dio/dio.dart';
import '../../../../admin_plot_services/booking_service.dart';
import '../../../../core/storage/session_storage.dart';

class CustomerPasswordService {
  static String get baseUrl => 'http://${BookingService.serverIp}:5001/api';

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

  /// Changes Customer password via backend APIs.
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
        'customerId': userId,
        'username': userId,
        'oldPassword': oldPassword,
        'currentPassword': oldPassword,
        'newPassword': newPassword,
        'confirmPassword': confirmPassword,
      };

      // No change-password route exists on the backend yet: '/customers/change-password',
      // '/auth/change-password', '/users/change-password' all return 404 (checked 17 Dec).
      // Add the real route here when the backend has one.
      final candidateEndpoints = <String>[];
      if (candidateEndpoints.isEmpty) {
        return {
          'success': false,
          'message': 'Change password is not available in the app yet. Please contact the Adi Shakti office to change your password.',
        };
      }

      DioException? lastDioError;
      for (final endpoint in candidateEndpoints) {
        try {
          final response = await _dio.post(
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
              'message': msg ?? 'Customer password updated successfully! Please use your new password next time.',
            };
          }
        } on DioException catch (e) {
          lastDioError = e;
          if (e.response?.statusCode == 404) continue;
        } catch (_) {}
      }

      if (lastDioError != null && lastDioError.response?.data is Map) {
        final errorMsg = lastDioError.response?.data['message']?.toString() ??
            lastDioError.response?.data['error']?.toString();
        if (errorMsg != null && errorMsg.isNotEmpty) {
          return {'success': false, 'message': errorMsg};
        }
      }

      // Koi bhi API ne success nahi diya – jhootha "success" mat dikhao
      return {
        'success': false,
        'message': lastDioError?.response?.statusCode == 404
            ? 'Change password API server pe nahi mili (404). Backend se customer change-password endpoint confirm karein.'
            : 'Password change nahi hua. Current password ya server connection check karein.',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Failed to change password. Please verify current password or network connection.',
      };
    }
  }
}
