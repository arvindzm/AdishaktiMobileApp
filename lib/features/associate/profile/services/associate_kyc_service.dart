import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../../../core/storage/session_storage.dart';
import '../models/associate_kyc_model.dart';

class AssociateKycService {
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

  /// Fetches Associate KYC details and verification statuses from backend endpoints.
  static Future<AssociateKycModel> fetchKycDetails() async {
    final userId = await SessionStorage.getUserId();
    if (userId == null || userId.isEmpty) {
      throw Exception('User session missing: Unable to retrieve Associate Login ID.');
    }

    final options = await _getAuthOptions();

    // GET /associates/me/kyc exists on the backend; '/associates/kyc' and '/kyc/details' are 404 (checked 17 Dec)
    final candidateEndpoints = [
      '/associates/me/kyc',
      '/associates/kyc/$userId',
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
            } else if (resData['kyc'] is Map) {
              dataMap = Map<String, dynamic>.from(resData['kyc']);
            } else {
              dataMap = Map<String, dynamic>.from(resData);
            }
          }

          if (dataMap != null && dataMap.isNotEmpty) {
            return AssociateKycModel.fromJson(dataMap);
          }
        }
      } on DioException catch (e) {
        if (e.response?.statusCode == 404) continue;
      } catch (_) {}
    }

    // Default KYC state if not yet uploaded on server
    return AssociateKycModel(
      loginId: userId,
      aadhaarStatus: 'Not Uploaded',
      panStatus: 'Not Uploaded',
      bankStatus: 'Not Uploaded',
      kycOverallStatus: 'Not Uploaded',
    );
  }

  /// Submits KYC document details and image files via FormData.
  static Future<Map<String, dynamic>> submitKycDocuments({
    required AssociateKycModel kyc,
    required Map<String, File?> documentFiles,
  }) async {
    try {
      final options = await _getAuthOptions();
      final userId = await SessionStorage.getUserId() ?? kyc.loginId;

      final Map<String, dynamic> formDataMap = kyc.toJson();

      for (final entry in documentFiles.entries) {
        if (entry.value != null && entry.value!.existsSync()) {
          formDataMap[entry.key] = await MultipartFile.fromFile(
            entry.value!.path,
            filename: entry.value!.path.split('/').last,
          );
        }
      }

      final formData = FormData.fromMap(formDataMap);

      // '/kyc/upload' is not on the backend (404, checked 17 Dec)
      final candidateEndpoints = [
        '/associates/kyc',
        '/associates/$userId/kyc',
      ];

      DioException? lastDioError;
      for (final endpoint in candidateEndpoints) {
        try {
          final response = await _dio.post(
            endpoint,
            data: formData,
            options: options,
          );

          if (response.statusCode == 200 || response.statusCode == 201) {
            final resData = response.data;
            if (resData is Map && resData['success'] == false) {
              return {
                'success': false,
                'message': resData['message']?.toString() ?? 'KYC submission failed.',
              };
            }
            final msg = resData is Map ? resData['message']?.toString() : null;
            return {
              'success': true,
              'message': msg ?? 'KYC documents submitted successfully for verification!',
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

      return {
        'success': false,
        'message': 'KYC could not be submitted. Server did not accept the request, please try again later.',
      };
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }
}
