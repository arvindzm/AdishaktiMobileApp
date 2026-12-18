import 'dart:io';
import 'package:dio/dio.dart';
import '../../../../core/storage/session_storage.dart';
import '../models/associate_profile_model.dart';
import '../../../../admin_plot_services/booking_service.dart';

class AssociateProfileService {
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

  /// Fetches current Associate profile details from API or candidate endpoints.
  static String _norm(Object? v) => (v ?? '').toString().trim().toUpperCase();
  static const _idKeys = ['loginId', 'associateCode', 'associateId', 'memberId', 'code', 'userId', 'login_id'];

  /// True when this record belongs to associate [userId]
  static bool isMine(Map m, String userId) {
    final me = _norm(userId);
    if (me.isEmpty) return false;
    return _idKeys.any((k) => _norm(m[k]) == me);
  }

  static bool _hasAnyId(Map m) => _idKeys.any((k) => _norm(m[k]).isNotEmpty);

  /// Finds MY record in any API answer. Lists are searched by ID (never the first item).
  /// A single object is accepted only if its ID is mine, or (for /profile, /me) if it has no ID field.
  static Map<String, dynamic>? _pickMine(dynamic data, String userId, {required bool singleAllowed}) {
    if (data is List) {
      for (final e in data) {
        if (e is Map && isMine(e, userId)) return Map<String, dynamic>.from(e);
      }
      return null;
    }
    if (data is Map) {
      for (final k in ['data', 'profile', 'associate', 'associates', 'user', 'result', 'items', 'records']) {
        final inner = data[k];
        if (inner is List || inner is Map) {
          final found = _pickMine(inner, userId, singleAllowed: singleAllowed);
          if (found != null) return found;
        }
      }
      if (isMine(data, userId)) return Map<String, dynamic>.from(data);
      if (singleAllowed && !_hasAnyId(data) && (data['firstName'] ?? data['name'] ?? data['fullName']) != null) {
        return Map<String, dynamic>.from(data);
      }
    }
    return null;
  }

  /// One shared answer for 60 s: dashboard, drawer, ID card, reports all ask at once – only one request set goes out.
  static (String, DateTime, Future<AssociateProfileModel>)? _cache;

  static Future<AssociateProfileModel> fetchProfile() async {
    final id = ((await SessionStorage.getUserId()) ?? '').trim().toUpperCase();
    final c = _cache;
    if (c != null && c.$1 == id && DateTime.now().difference(c.$2).inSeconds < 60) return c.$3;
    final f = _fetchProfile();
    _cache = (id, DateTime.now(), f);
    f.catchError((_) {
      if (identical(_cache?.$3, f)) _cache = null; // don't keep a failure
      return AssociateProfileModel(loginId: id);
    }).ignore();
    return f;
  }

  static Future<AssociateProfileModel> _fetchProfile() async {
    final userId = await SessionStorage.getUserId();
    if (userId == null || userId.isEmpty) {
      throw Exception('User session missing: Unable to retrieve Associate Login ID.');
    }

    final options = await _getAuthOptions();

    // '/associates/profile' and '/associates/me' are not on the backend (404, checked 17 Dec)
    // Associate token: /associates?loginId= is 403 (admin route, seen 18 Dec) -> not asked.
    // Real associate summary first, then the level-associate record, then /auth/me (fewer fields).
    final associateLogin = ((await SessionStorage.getRole()) ?? '').toLowerCase().contains('associate');
    final candidateEndpoints = [
      if (associateLogin) '/associates/me/dashboard',
      if (!associateLogin) '/associates?loginId=$userId',
      '/level-associates?loginId=$userId',
      '/auth/me',
    ];

    for (final endpoint in candidateEndpoints) {
      try {
        final response = await _dio.get(endpoint, options: options);
        if (response.statusCode == 200) {
          // Only the logged-in associate's own record (never "first item" of a list)
          final mine = _pickMine(response.data, userId, singleAllowed: endpoint == '/auth/me');
          if (mine != null && mine.isNotEmpty) {
            return AssociateProfileModel.fromJson(mine);
          }
        }
      } on DioException catch (e) {
        if (e.response?.statusCode == 404) continue;
        // Proceed to next candidate if not fatal
      } catch (_) {}
    }

    // Fallback to default user model with session ID if endpoints fail
    return AssociateProfileModel(loginId: userId);
  }

  /// Updates Associate Profile details and uploads new avatar if provided.
  static Future<Map<String, dynamic>> updateProfile({
    required AssociateProfileModel profile,
    File? avatarFile,
  }) async {
    try {
      final options = await _getAuthOptions();
      final userId = await SessionStorage.getUserId() ?? profile.loginId;

      // Multipart body (the real route takes multipart). Built fresh per request: a FormData can be sent only once.
      Future<FormData> form([String fileField = 'profilePic']) async {
        final map = <String, dynamic>{
          for (final e in profile.toJson().entries)
            if (e.value != null) e.key: e.value is String || e.value is num || e.value is bool ? e.value : e.value.toString(),
        };
        if (avatarFile != null) {
          map[fileField] = await MultipartFile.fromFile(
            avatarFile.path,
            filename: avatarFile.path.split(RegExp(r'[\\/]')).last,
          );
        }
        return FormData.fromMap(map);
      }

      // 1) Real route PUT /associates/me/profile (multipart)  2) old PUT /associates/:loginId (JSON) if 1 is missing.
      final candidateEndpoints = [
        '/associates/me/profile',
        '/associates/$userId',
      ];

      DioException? lastDioError;
      for (final endpoint in candidateEndpoints) {
        try {
          Response<dynamic> response;
          try {
            response = await _dio.put(
              endpoint,
              data: endpoint == '/associates/me/profile' ? await form() : profile.toJson(),
              options: options,
            );
          } on DioException catch (e) {
            // Server's upload field may be named differently (multer "Unexpected field") -> try 'avatar'
            if (avatarFile == null || endpoint != '/associates/me/profile' || !'${e.response?.data}'.contains('Unexpected field')) rethrow;
            response = await _dio.put(endpoint, data: await form('avatar'), options: options);
          }

          if (response.statusCode == 200 || response.statusCode == 201 || response.statusCode == 204) {
            final resData = response.data;
            if (resData is Map && resData['success'] == false) {
              return {
                'success': false,
                'message': resData['message']?.toString() ?? 'Profile update failed.',
              };
            }
            final msg = resData is Map ? resData['message']?.toString() : null;
            _cache = null; // next read shows the saved data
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

      return {
        'success': false,
        'message': 'Profile could not be updated. Server did not accept the request, please try again later.',
      };
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }
}
