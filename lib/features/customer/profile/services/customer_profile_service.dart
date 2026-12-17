import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../../../admin_customer_services/customer_service.dart';
import '../../../../admin_plot_services/booking_service.dart';
import '../../../../core/storage/session_storage.dart';
import '../models/customer_profile_model.dart';

class CustomerProfileService {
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

  static String _norm(Object? v) => (v ?? '').toString().trim().toUpperCase();

  /// True when this record belongs to the logged-in customer [userId].
  static bool _isMine(Map m, String userId) {
    final me = _norm(userId);
    for (final k in ['customerId', 'customerCode', 'loginId', 'login_id', 'customer_id', 'code', 'id', '_id', 'userId']) {
      if (_norm(m[k]) == me && me.isNotEmpty) return true;
    }
    return false;
  }

  static bool _hasAnyId(Map m) =>
      ['customerId', 'customerCode', 'loginId', 'login_id', 'customer_id', 'code'].any((k) => _norm(m[k]).isNotEmpty);

  /// Finds the logged-in customer's own record inside any API answer.
  /// A list is searched for the matching ID (never "first item").
  static Map<String, dynamic>? _pickMine(dynamic data, String userId, {required bool singleAllowed}) {
    if (data is List) {
      for (final e in data) {
        if (e is Map && _isMine(e, userId)) return Map<String, dynamic>.from(e);
      }
      return null;
    }
    if (data is Map) {
      for (final k in ['data', 'profile', 'customer', 'customers', 'user', 'result', 'items', 'records']) {
        final inner = data[k];
        if (inner is List || inner is Map) {
          final found = _pickMine(inner, userId, singleAllowed: singleAllowed);
          if (found != null) return found;
        }
      }
      // A single object: accept it only if it is really this customer
      // (or, for /profile and /me, if it carries no customer ID at all).
      if (_isMine(data, userId)) return Map<String, dynamic>.from(data);
      if (singleAllowed && !_hasAnyId(data) &&
          (data['firstName'] ?? data['name'] ?? data['fullName']) != null) {
        return Map<String, dynamic>.from(data);
      }
    }
    return null;
  }

  static CustomerProfileModel _withId(CustomerProfileModel p, String userId) => CustomerProfileModel(
    customerId: userId,
    firstName: p.firstName,
    lastName: p.lastName,
    mobile: p.mobile,
    email: p.email,
    accountNumber: p.accountNumber,
    bankName: p.bankName,
    bankBranch: p.bankBranch,
    ifsc: p.ifsc,
    profilePictureUrl: p.profilePictureUrl,
    address: p.address,
  );

  static Future<CustomerProfileModel> _remember(CustomerProfileModel p) async {
    final name = p.fullName.trim();
    if (name.isNotEmpty) await SessionStorage.saveUserName(name);
    if (p.email.trim().isNotEmpty) await SessionStorage.saveUserEmail(p.email.trim());
    return p;
  }

  /// Fetches the LOGGED-IN customer's own profile.
  /// Never shows another customer's data and never shows dummy data.
  static Future<CustomerProfileModel> fetchProfile() async {
    final userId = (await SessionStorage.getUserId() ?? '').trim().toUpperCase();
    if (userId.isEmpty) {
      throw Exception('User session missing: Unable to retrieve Customer ID.');
    }

    final options = await _getAuthOptions();

    // 1) Profile endpoints (only the record that matches this customer ID is used)
    // '/customers/profile' and '/customers/me' are not on the backend (404, checked 17 Dec)
    final candidateEndpoints = <String, bool>{
      '/customers/$userId': false,
      '/customers?id=$userId': false,
      '/customers?customerId=$userId': false,
    };

    for (final e in candidateEndpoints.entries) {
      try {
        final response = await _dio.get(e.key, options: options);
        if (response.statusCode == 200) {
          final mine = _pickMine(response.data, userId, singleAllowed: e.value);
          if (mine != null) {
            final p = CustomerProfileModel.fromJson(mine);
            if (p.fullName.isNotEmpty) {
              debugPrint('[CustomerProfile] own profile from ${e.key}');
              return await _remember(_withId(p, userId));
            }
          }
        }
      } catch (_) {}
    }

    // 2) Customer list -> exact ID match
    try {
      final list = await CustomerService.fetchCustomers(forceRefresh: true);
      for (final c in list) {
        if (_norm(c.customerId) == userId || _norm(c.customerCode) == userId || _norm(c.id) == userId) {
          debugPrint('[CustomerProfile] own profile from customer list');
          return await _remember(CustomerProfileModel(
            customerId: userId,
            firstName: c.firstName,
            lastName: c.lastName,
            mobile: c.mobile,
            email: c.email,
            address: c.address,
          ));
        }
      }
    } catch (_) {}

    // 3) Name saved at login (no fake / dummy data)
    final savedName = (await SessionStorage.getUserName() ?? '').trim();
    final savedEmail = (await SessionStorage.getUserEmail() ?? '').trim();
    final parts = savedName.split(RegExp(r'\s+'));
    return CustomerProfileModel(
      customerId: userId,
      firstName: savedName.isEmpty ? '' : parts.first,
      lastName: parts.length > 1 ? parts.sublist(1).join(' ') : '',
      email: savedEmail,
    );
  }

  /// Updates Customer Profile details and uploads new avatar if provided.
  static Future<Map<String, dynamic>> updateProfile({
    required CustomerProfileModel profile,
    File? avatarFile,
  }) async {
    try {
      final options = await _getAuthOptions();
      final userId = await SessionStorage.getUserId() ?? profile.customerId;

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

      // PUT '/customers/profile' and '/customers/update' only hit the generic '/customers/:id' route
      // (with "profile"/"update" as id), so they were removed (checked 17 Dec).
      final candidateEndpoints = [
        '/customers/$userId',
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
              'message': msg ?? 'Customer profile details updated successfully!',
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

      // Koi bhi update API ne success nahi diya – jhootha "success" mat dikhao
      return {
        'success': false,
        'message': lastDioError?.response?.statusCode == 404
            ? 'Profile update API server pe nahi mili (404). Backend se customer profile update endpoint confirm karein.'
            : 'Profile update nahi hua. Server connection check karein.',
      };
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }
}