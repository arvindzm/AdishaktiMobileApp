import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import '../admin_permissions_models/permissions_model.dart';
import '../core/storage/session_storage.dart';

/// Permission Module – LIVE backend APIs (admin token required).
///
///   Employees      : GET/POST /hr/employees , PUT/DELETE /hr/employees/:id (DELETE = soft deactivate)
///   User menu perm : GET  /admin/permissions/user-menu?userId=&menu=
///                    POST /admin/permissions/user-menu {userId, menu, permissions:[...]}
///   Matrix         : GET/POST /admin/permissions/matrix {matrix:[...]}
class PermissionsService {
  // ───────────────────────── HTTP setup ─────────────────────────
  static List<String> get _baseUrls => kIsWeb
      ? const ['http://192.168.1.15:5000/api', 'http://10.0.2.2:5000/api']
      : const ['http://10.0.2.2:5000/api', 'http://192.168.1.15:5000/api'];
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

  static Future<dynamic> _request(String method, String path,
      {Object? data, Map<String, dynamic>? query}) async {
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
    if (m != null && m.trim().isNotEmpty) return m;
    switch (code) {
      case 401:
        return 'Login expired. Please login again as Admin.';
      case 403:
        return 'Only Administrator can do this.';
      case 404:
        return 'Record / API not found (404).';
      case 409:
        return 'Duplicate record.';
      default:
        return 'Request failed ($code).';
    }
  }

  static List _list(dynamic res) {
    if (res is List) return res;
    if (res is Map) {
      for (final k in ['data', 'employees', 'items', 'results']) {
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

  /// "28/11/2026" or "28-11-2026" -> "2026-11-28" (API format). Other text is sent as is.
  static String toApiDate(String s) {
    final t = s.trim();
    final m = RegExp(r'^(\d{1,2})[/-](\d{1,2})[/-](\d{4})$').firstMatch(t);
    if (m == null) return t;
    return '${m[3]}-${m[2]!.padLeft(2, '0')}-${m[1]!.padLeft(2, '0')}';
  }

  // ───────────────────────── Employees ─────────────────────────

  /// GET /hr/employees
  static Future<List<UserDetailItem>> fetchUsers({String? query}) async {
    final res = await _request('GET', '/hr/employees');
    final all = _list(res)
        .whereType<Map>()
        .map((e) => UserDetailItem.fromApi(Map<String, dynamic>.from(e)))
        .toList();
    if (query == null || query.trim().isEmpty) return all;
    final q = query.trim().toLowerCase();
    return all
        .where((u) =>
    u.fullName.toLowerCase().contains(q) ||
        u.empCode.toLowerCase().contains(q) ||
        u.mobile.contains(q) ||
        u.userType.toLowerCase().contains(q))
        .toList();
  }

  /// POST /hr/employees -> returns the created user + one-time login credentials.
  static Future<EmployeeCreateResult> saveUser(UserDetailItem user) async {
    final res = await _request('POST', '/hr/employees', data: user.toApiJson());
    final map = res is Map ? Map<String, dynamic>.from(res) : <String, dynamic>{};
    final data = map['data'] is Map ? Map<String, dynamic>.from(map['data']) : <String, dynamic>{};
    final cred = map['credentials'] is Map ? Map<String, dynamic>.from(map['credentials']) : <String, dynamic>{};
    return EmployeeCreateResult(
      message: (map['message'] ?? 'Employee created successfully.').toString(),
      id: (data['id'] ?? data['_id'] ?? '').toString(),
      employeeCode: (data['employeeCode'] ?? user.empCode).toString(),
      loginId: (cred['loginId'] ?? '').toString(),
      initialPassword: (cred['initialPassword'] ?? '').toString(),
    );
  }

  /// PUT /hr/employees/:id
  static Future<void> updateUser(String id, Map<String, dynamic> updates) async {
    if (id.trim().isEmpty) throw Exception('Employee ID is required.');
    await _request('PUT', '/hr/employees/${Uri.encodeComponent(id)}', data: updates);
  }

  /// DELETE /hr/employees/:id  (soft deactivation – record is NOT deleted)
  static Future<String> deactivateUser(String id) async {
    if (id.trim().isEmpty) throw Exception('Employee ID is required.');
    final res = await _request('DELETE', '/hr/employees/${Uri.encodeComponent(id)}');
    return res is Map ? (res['message'] ?? 'Employee account deactivated.').toString() : 'Employee account deactivated.';
  }

  /// Re-activate = PUT status Active
  static Future<void> activateUser(String id) => updateUser(id, {'status': 'Active'});

  // ───────────────────────── Set Permission ─────────────────────────

  /// Main menus and their EXACT submenu names (as the backend expects).
  static const Map<String, List<String>> menuMaster = {
    'Masters': ['Project Master', 'Sector Master', 'Block Master', 'Plot Size Master', 'PLC Master', 'Plot Master', 'Add Bank', 'Add Account Head', 'Designation Master'],
    'Team': ['Tree', 'Direct', 'Downline'],
    'Associate': ['Level Registration', 'Level Associate List', 'Direct Registration', 'Direct Associate List'],
    'Customer': ['Registration', 'List'],
    'Plot': ['Booking', 'List', 'Pay Plot Amount', 'Pay EMI', 'Cancel Plot', 'Cancel Plot List', 'Hold Plot', 'Plot Hold List', 'Plot Registry', 'Plot Registry List', 'Print Receipt', 'Plot Status'],
    'Accounts': ['Approve Payment', 'Pay Payout', 'Trial Balance', 'Advance Payment', 'Advance Payment List', 'Day Book', 'Expense Entry', 'Credit Other Income', 'Balance Sheet'],
    'Reports': ['Level Payout Report', 'Direct Payout Report', 'Club Income', 'Collection Report', 'Due Installment Report', 'Cheque Bounce Report', 'Bank Transactions', 'Business Report', 'Plot Count Report'],
    'Permission': ['Add Users', 'User List', 'Set Permission'],
    'HR Management': ['Employee Salary', 'Employee Salary Slip', 'Apply Attendance', 'Attendance Report'],
    'Kisan Management': ['Registration', 'Kisan List', 'Kisan Ledger'],
    'Ledger': ['Associate Ledger', 'Employee Ledger', 'Customer Ledger'],
    'Investor': ['Investor Registration', 'Investor List', 'Investor Ledger'],
  };

  /// GET /admin/permissions/user-menu?userId=&menu=  -> saved submenu names ([] when not configured)
  static Future<List<String>> fetchUserMenuPermissions(String userId, String menu) async {
    final res = await _request('GET', '/admin/permissions/user-menu', query: {'userId': userId, 'menu': menu});
    final data = res is Map ? res['data'] : res;
    if (data is List) return data.map((e) => e.toString()).toList();
    return [];
  }

  /// POST /admin/permissions/user-menu
  static Future<List<String>> saveUserMenuPermissions(String userId, String menu, List<String> permissions) async {
    final res = await _request('POST', '/admin/permissions/user-menu',
        data: {'userId': userId, 'menu': menu, 'permissions': permissions});
    final data = res is Map ? res['data'] : null;
    return data is List ? data.map((e) => e.toString()).toList() : permissions;
  }

  /// Old screen API – kept so nothing else breaks. Builds the submenu list with saved ticks.
  static Future<List<SubmenuPermission>> fetchPermissions(String userId, String mainMenu) async {
    final saved = await fetchUserMenuPermissions(userId, mainMenu);
    return [
      for (final s in menuMaster[mainMenu] ?? const <String>[])
        SubmenuPermission(menuName: mainMenu, submenuName: s, canView: saved.contains(s), canAdd: false, canEdit: false, canDelete: false),
    ];
  }

  // ───────────────────────── Permission Matrix ─────────────────────────

  /// GET /admin/permissions/matrix
  static Future<List<ModulePermission>> fetchMatrix() async {
    final res = await _request('GET', '/admin/permissions/matrix');
    return _list(res).whereType<Map>().map((e) => ModulePermission.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  /// POST /admin/permissions/matrix  (always send the COMPLETE matrix)
  static Future<void> saveMatrix(List<ModulePermission> matrix) async {
    await _request('POST', '/admin/permissions/matrix', data: {'matrix': [for (final m in matrix) m.toJson()]});
  }
}