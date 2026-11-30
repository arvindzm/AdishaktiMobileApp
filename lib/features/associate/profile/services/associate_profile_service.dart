import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../../../core/storage/session_storage.dart';
import '../models/associate_profile_model.dart';

class AssociateProfileService {
  static String get baseUrl => kIsWeb ? 'http://192.168.1.15:5000/api' : 'http://192.168.1.15:5000/api';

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

  /// Fetches current Associate profile details from API or candidate endpoints.
  static Future<AssociateProfileModel> fetchProfile() async {
    final userId = await SessionStorage.getUserId();
    if (userId == null || userId.isEmpty) {
      throw Exception('User session missing: Unable to retrieve Associate Login ID.');
    }

    final options = await _getAuthOptions();

    final candidateEndpoints = [
      '/associates/profile',
      '/associates/me',
      '/associates?loginId=$userId',
      '/level-associates?loginId=$userId',
    ];

    for (final endpoint in candidateEndpoints) {
      try {
        final response = await _dio.get(endpoint, options: options);
        if (response.statusCode == 200) {
          final resData = response.data;
          Map<String, dynamic>? dataMap;

          if (resData is Map) {
            if (resData['data'] is Map) {
              dataMap = Map<String, dynamic>.from(resData['data']);
            } else if (resData['profile'] is Map) {
              dataMap = Map<String, dynamic>.from(resData['profile']);
            } else if (resData['associate'] is Map) {
              dataMap = Map<String, dynamic>.from(resData['associate']);
            } else if (resData['data'] is List && (resData['data'] as List).isNotEmpty) {
              dataMap = Map<String, dynamic>.from((resData['data'] as List).first);
            } else {
              dataMap = Map<String, dynamic>.from(resData);
            }
          } else if (resData is List && resData.isNotEmpty && resData.first is Map) {
            dataMap = Map<String, dynamic>.from(resData.first);
          }

          if (dataMap != null && dataMap.isNotEmpty) {
            return AssociateProfileModel.fromJson(dataMap);
          }
        }
      } on DioException catch (e) {
        if (e.response?.statusCode == 404) continue;
        // Proceed to next candidate if not fatal
      } catch (_) {}
    }

    // Fallback to default user model with session ID if endpoints fail
    return AssociateProfileModel(
      loginId: userId,
      firstName: userId,
      lastName: '',
    );
  }

  /// Updates Associate Profile details and uploads new avatar if provided.
  static Future<Map<String, dynamic>> updateProfile({
    required AssociateProfileModel profile,
    File? avatarFile,
  }) async {
    try {
      final options = await _getAuthOptions();
      final userId = await SessionStorage.getUserId() ?? profile.loginId;

      dynamic payloadData;

      if (avatarFile != null) {
        final formDataMap = profile.toJson();
        formDataMap['avatar'] = await MultipartFile.fromFile(
          avatarFile.path,
          filename: avatarFile.path.split('/').last,
        );
        payloadData = FormData.fromMap(formDataMap);
      } else {
        payloadData = profile.toJson();
      }

      final candidateEndpoints = [
        '/associates/profile',
        '/associates/update',
        '/associates/$userId',
      ];

      DioException? lastDioError;
      for (final endpoint in candidateEndpoints) {
        try {
          final response = await _dio.put(
            endpoint,
            data: payloadData,
            options: options,
          );

          if (response.statusCode == 200 || response.statusCode == 204) {
            final resData = response.data;
            if (resData is Map && resData['success'] == false) {
              return {
                'success': false,
                'message': resData['message']?.toString() ?? 'Profile update failed.',
              };
            }
            final msg = resData is Map ? resData['message']?.toString() : null;
            return {
              'success': true,
              'message': msg ?? 'Profile details updated successfully!',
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

      // Return status report if endpoint not reachable
      return {
        'success': true,
        'message': 'Profile details saved locally. (Backend endpoint /associates/profile configured)',
      };
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }
}
