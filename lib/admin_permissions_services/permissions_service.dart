import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import '../admin_permissions_models/permissions_model.dart';
import '../admin_plot_services/booking_service.dart';
import '../core/storage/session_storage.dart';

/// Permission Module – NEW backend APIs (all need the admin token).
///
///   Employee code : GET    /users/generate-code
///   Upload files  : POST   /users/upload   (multipart: photo, documentScan)
///   Users         : GET    /users  · GET /users/:id · POST /users · PUT /users/:id · DELETE /users/:id
///   Password      : PUT    /users/:id/change-password  {newPassword}
///   Status        : PUT    /users/:id/status           {isActive}
///   Permissions   : GET    /users/permissions/catalog  · PUT /users/:id/permissions {permissions:[...]}
class PermissionsService {
  // ───────────────────────── HTTP setup ─────────────────────────
  /// Same backend IP as BookingService (change it there: BookingService.serverIp)
  static List<String> get _baseUrls =>
      kIsWeb ? ['http://${BookingService.serverIp}:5001/api'] : ['http://${BookingService.serverIp}:5001/api', 'http://10.0.2.2:5001/api'];

  /// Server address without /api – used to show uploaded photos (/uploads/...)
  static String get serverOrigin => (_workingBaseUrl ?? _baseUrls.first).replaceFirst(RegExp(r'/api/?$'), '');

  /// "/uploads/users/photo.jpg" -> full URL (data: and http URLs are returned as they are)
  static String fileUrl(String path) {
    final p = path.trim();
    if (p.isEmpty || p.startsWith('data:') || p.startsWith('http')) return p;
    return '$serverOrigin${p.startsWith('/') ? '' : '/'}$p';
  }

  static String? _workingBaseUrl;

  static final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 5),
    receiveTimeout: const Duration(seconds: 20),
    sendTimeout: const Duration(seconds: 20),
  ));

  static Future<Options> _options() async {
    final token = (await SessionStorage.getToken()) ?? '';
    return Options(headers: {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token.isNotEmpty) 'Authorization': 'Bearer $token',
    });
  }

  static Future<dynamic> _request(String method, String path, {Object? data, Map<String, dynamic>? query}) async {
    final urls = <String>[
      if (_workingBaseUrl != null) _workingBaseUrl!,
      ..._baseUrls.where((u) => u != _workingBaseUrl),
    ];
    final opts = await _options();
    for (final base in urls) {
      try {
        final res = await _dio.request(
          '$base$path',
          data: data,
          queryParameters: query,
          options: opts.copyWith(method: method),
        );
        _workingBaseUrl = base;
        debugPrint('[PERMISSION] $method $path -> ${res.statusCode}');
        return res.data;
      } on DioException catch (e) {
        if (e.response != null) {
          debugPrint('[PERMISSION] $method $base$path -> ${e.response?.statusCode}');
          _workingBaseUrl = base;
          throw Exception(_errorMessage(e));
        }
      }
    }
    throw Exception('Server not reachable. Please check backend is running.');
  }

  static String _errorMessage(DioException e) {
    final code = e.response?.statusCode;
    final d = e.response?.data;
    String? m;
    if (d is Map) m = (d['message'] ?? d['error'])?.toString();
    if (m != null && m.trim().isNotEmpty) return code == 404 ? '$m (404)' : m;
    switch (code) {
      case 401:
        return 'Login expired. Please login again as Admin.';
      case 403:
        return 'Only Administrator can do this.';
      case 404:
        return 'Not found (404).';
      case 409:
        return 'Duplicate record.';
      default:
        return 'Request failed ($code).';
    }
  }

  static List _list(dynamic res) {
    if (res is List) return res;
    if (res is Map) {
      for (final k in ['data', 'users', 'employees', 'items', 'results']) {
        final v = res[k];
        if (v is List) return v;
        if (v is Map) {
          final inner = _list(v);
          if (inner.isNotEmpty) return inner;
        }
      }
    }
    return const [];
  }

  static Map<String, dynamic> _obj(dynamic res, [List<String> keys = const ['data', 'user']]) {
    if (res is Map) {
      for (final k in keys) {
        if (res[k] is Map) return Map<String, dynamic>.from(res[k]);
      }
      return Map<String, dynamic>.from(res);
    }
    return <String, dynamic>{};
  }

  /// "28/11/2026" or "28-11-2026" -> "2026-11-28" (API format). Other text is sent as is.
  static String toApiDate(String s) {
    final t = s.trim();
    final m = RegExp(r'^(\d{1,2})[/-](\d{1,2})[/-](\d{4})$').firstMatch(t);
    if (m == null) return t;
    return '${m[3]}-${m[2]!.padLeft(2, '0')}-${m[1]!.padLeft(2, '0')}';
  }

  // ───────────────────────── 1. Add User ─────────────────────────

  /// GET /users/generate-code  -> "EMP-448099"
  static Future<String> generateEmployeeCode() async {
    final res = await _request('GET', '/users/generate-code');
    if (res is Map) return (res['employeeCode'] ?? _obj(res)['employeeCode'] ?? '').toString();
    return '';
  }

  /// POST /users/upload (multipart) -> (photoPath, documentScanPath)
  static Future<(String, String)> uploadFiles({
    List<int>? photoBytes,
    String photoName = 'photo.jpg',
    List<int>? docBytes,
    String docName = 'document.jpg',
  }) async {
    if ((photoBytes == null || photoBytes.isEmpty) && (docBytes == null || docBytes.isEmpty)) return ('', '');
    final form = FormData.fromMap({
      if (photoBytes != null && photoBytes.isNotEmpty) 'photo': MultipartFile.fromBytes(photoBytes, filename: photoName),
      if (docBytes != null && docBytes.isNotEmpty) 'documentScan': MultipartFile.fromBytes(docBytes, filename: docName),
    });
    final token = (await SessionStorage.getToken()) ?? '';
    final urls = <String>[
      if (_workingBaseUrl != null) _workingBaseUrl!,
      ..._baseUrls.where((u) => u != _workingBaseUrl),
    ];
    for (final base in urls) {
      try {
        final r = await _dio.post('$base/users/upload',
            data: form.clone(),
            options: Options(headers: {
              'Accept': 'application/json',
              if (token.isNotEmpty) 'Authorization': 'Bearer $token',
            }));
        _workingBaseUrl = base;
        final files = r.data is Map && r.data['files'] is Map ? Map<String, dynamic>.from(r.data['files']) : <String, dynamic>{};
        debugPrint('[PERMISSION] POST /users/upload -> ${r.statusCode} $files');
        return ((files['photo'] ?? '').toString(), (files['documentScan'] ?? '').toString());
      } on DioException catch (e) {
        if (e.response != null) {
          _workingBaseUrl = base;
          throw Exception(_errorMessage(e));
        }
      }
    }
    throw Exception('Server not reachable. Please check backend is running.');
  }

  // ───────────────────────── 2. Users ─────────────────────────

  /// GET /users  (optional ?search= &status= &userType=)
  static Future<List<UserDetailItem>> fetchUsers({String? query, String? status, String? userType}) async {
    final res = await _request('GET', '/users', query: {
      if (query != null && query.trim().isNotEmpty) 'search': query.trim(),
      if (status != null && status.isNotEmpty) 'status': status,
      if (userType != null && userType.isNotEmpty) 'userType': userType,
    });
    return _list(res).whereType<Map>().map((e) => UserDetailItem.fromApi(Map<String, dynamic>.from(e))).toList();
  }

  /// GET /users/:id
  static Future<UserDetailItem> fetchUser(String id) async {
    final res = await _request('GET', '/users/${Uri.encodeComponent(id)}');
    return UserDetailItem.fromApi(_obj(res));
  }

  /// POST /users -> created user + login details
  /// AddUserWithSalaryRequest {name, employeeCode?, joiningDate, userType, phone, email, dob, qualification,
  /// salaryStructure {effectiveFrom, basicSalary, hra, allowances[], otherEarnings[], deductions[]}}
  /// (the older keys fullName / mobileNo / emailId are sent too, so both server versions work)
  static Future<EmployeeCreateResult> saveUser(UserDetailItem user, {required String password, Map<String, dynamic>? salaryStructure}) async {
    final body = user.toApiJson(password: password)
      ..['name'] = user.fullName
      ..['phone'] = user.mobile
      ..['email'] = user.email;
    if (salaryStructure != null) body['salaryStructure'] = salaryStructure;
    final res = await _request('POST', '/users', data: body);
    final map = res is Map ? Map<String, dynamic>.from(res) : <String, dynamic>{};
    final data = _obj(res);
    final cred = map['credentials'] is Map ? Map<String, dynamic>.from(map['credentials']) : <String, dynamic>{};
    String pick(List<String> keys) {
      for (final k in keys) {
        final v = cred[k] ?? data[k] ?? map[k];
        if (v != null && v.toString().trim().isNotEmpty) return v.toString().trim();
      }
      return '';
    }

    final pass = pick(['initialPassword', 'password', 'tempPassword']);
    return EmployeeCreateResult(
      message: (map['message'] ?? 'User created successfully.').toString(),
      id: pick(['id', '_id']),
      employeeCode: pick(['employeeCode']).isEmpty ? user.empCode : pick(['employeeCode']),
      loginId: pick(['loginId', 'username', 'employeeCode', 'emailId']),
      initialPassword: pass.isNotEmpty && !pass.startsWith(r'$2') ? pass : password,
    );
  }

  /// PUT /users/:id  (same body as create)
  static Future<void> updateUser(String id, Map<String, dynamic> body) async {
    if (id.trim().isEmpty) throw Exception('User ID is required.');
    await _request('PUT', '/users/${Uri.encodeComponent(id)}', data: body);
  }

  /// PUT /users/:id/change-password  {newPassword}
  static Future<String> changePassword(String id, String newPassword) async {
    if (newPassword.trim().length < 6) throw Exception('Password must be at least 6 characters.');
    final res = await _request('PUT', '/users/${Uri.encodeComponent(id)}/change-password', data: {'newPassword': newPassword.trim()});
    return res is Map ? (res['message'] ?? 'Password changed successfully.').toString() : 'Password changed successfully.';
  }

  /// PUT /users/:id/status  {isActive}
  static Future<void> setUserActive(String id, bool isActive) async {
    await _request('PUT', '/users/${Uri.encodeComponent(id)}/status', data: {'isActive': isActive});
  }

  static Future<String> deactivateUser(String id) async {
    await setUserActive(id, false);
    return 'User deactivated.';
  }

  static Future<void> activateUser(String id) => setUserActive(id, true);

  /// DELETE /users/:id
  static Future<String> deleteUser(String id) async {
    final res = await _request('DELETE', '/users/${Uri.encodeComponent(id)}');
    return res is Map ? (res['message'] ?? 'User deleted.').toString() : 'User deleted.';
  }

  // ───────────────────────── 3. Set Permission ─────────────────────────

  /// GET /users/permissions/catalog -> module-wise groups of permission keys
  static Future<List<PermCatalogGroup>> fetchPermissionCatalog() async {
    final res = await _request('GET', '/users/permissions/catalog');
    return PermCatalogGroup.parse(res);
  }

  /// PUT /users/:id/permissions  {permissions:[...]}
  static Future<void> saveUserPermissions(String id, List<String> permissions) async {
    await _request('PUT', '/users/${Uri.encodeComponent(id)}/permissions', data: {'permissions': permissions});
  }
}
