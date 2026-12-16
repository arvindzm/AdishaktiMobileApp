import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../../../core/constants/app_assets.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/storage/session_storage.dart';
import '../../../admin_plot_services/booking_service.dart';
import '../../admin/common/widgets/admin_drawer.dart' show AdminSidebarAccess;

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _userController = TextEditingController();
  final _passwordController = TextEditingController();

  String _role = 'User'; // 'User' = Associate/Customer (auto-detected), 'Admin' = Administrator
  bool _obscurePassword = true;
  bool _isLoading = false;

  // Backend API Configuration with candidate base URLs
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: 'http://10.0.2.2:5000/api',
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: {
        'Content-Type': 'application/json',
      },
    ),
  );

  // Same server as the rest of the app (BookingService.serverIp), emulator as fallback
  List<String> get _baseUrls => [
    'http://${BookingService.serverIp}:5000/api',
    'http://10.0.2.2:5000/api',
  ];

  /// Saves name / email / code from the login response (sidebar + app bar show them)
  Future<void> _saveProfileFrom(dynamic data) async {
    if (data is! Map) return;
    Map? u;
    for (final k in ['user', 'admin', 'employee', 'associate', 'customer', 'data']) {
      final v = data[k];
      if (v is Map) {
        u = v['user'] is Map ? v['user'] as Map : v;
        break;
      }
    }
    u ??= data;
    String pick(List<String> keys) {
      for (final k in keys) {
        final v = (u![k] ?? '').toString().trim();
        if (v.isNotEmpty && v != 'null') return v;
      }
      return '';
    }

    var name = pick(['fullName', 'name', 'displayName', 'adminName', 'userName', 'username']);
    if (name.isEmpty) name = '${pick(['firstName'])} ${pick(['lastName'])}'.trim();
    final email = pick(['email', 'emailId']);
    final code = pick(['employeeCode', 'adminCode', 'userCode', 'code']);
    if (name.isNotEmpty && !RegExp(r'^[0-9]+$').hasMatch(name)) await SessionStorage.saveUserName(name);
    if (email.isNotEmpty) await SessionStorage.saveUserEmail(email);
    if (code.isNotEmpty) await SessionStorage.saveUserCode(code);
  }

  @override
  void dispose() {
    _userController.dispose();
    _passwordController.dispose();
    _dio.close();
    super.dispose();
  }

  // ───────── Role check: the account returned by the server MUST match the selected role ─────────
  /// Reads the role from the JWT token payload (if the token has one).
  String _roleFromToken(String token) {
    try {
      final parts = token.split('.');
      if (parts.length < 2) return '';
      final payload = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))));
      if (payload is Map) {
        final r = payload['role'] ??
            payload['userType'] ??
            payload['type'] ??
            (payload['user'] is Map ? (payload['user']['role'] ?? payload['user']['userType']) : null);
        return (r ?? '').toString();
      }
    } catch (_) {}
    return '';
  }

  /// Returns 'admin', 'associate', 'customer' or '' (unknown) from the login response.
  String _serverRole(dynamic data, String token, String usedPath) {
    String norm(String r) {
      final x = r.toLowerCase();
      if (x.contains('employee') || x.contains('staff')) return 'employee';
      if (x.contains('admin')) return 'admin';
      if (x.contains('associate') || x.contains('agent') || x.contains('partner')) return 'associate';
      if (x.contains('customer') || x.contains('client')) return 'customer';
      return '';
    }

    if (data is Map) {
      final maps = <Map>[data];
      for (final k in ['user', 'data', 'associate', 'customer', 'admin']) {
        if (data[k] is Map) maps.add(data[k] as Map);
        if (data['data'] is Map && (data['data'] as Map)[k] is Map) maps.add((data['data'] as Map)[k] as Map);
      }
      for (final m in maps) {
        for (final k in ['role', 'userRole', 'userType', 'type', 'accountType']) {
          final v = m[k];
          if (v != null && norm(v.toString()).isNotEmpty) return norm(v.toString());
        }
      }
      // response keys tell the account type
      if (data['customer'] is Map || (data['data'] is Map && (data['data'] as Map)['customer'] is Map)) return 'customer';
      if (data['associate'] is Map || (data['data'] is Map && (data['data'] as Map)['associate'] is Map)) return 'associate';
      if (data['admin'] is Map) return 'admin';
    }
    final fromToken = norm(_roleFromToken(token));
    if (fromToken.isNotEmpty) return fromToken;
    // role-specific login APIs
    if (usedPath == '/associates/login') return 'associate';
    if (usedPath == '/customers/login') return 'customer';
    if (usedPath == '/users/login') return 'employee';
    return '';
  }

  /// true = this login is allowed for the selected role.
  bool _roleAllowed(String selected, String server, String username) {
    final want = selected.toLowerCase();
    if (server.isNotEmpty) return server == want;
    // Server gave no role at all -> decide from the ID format
    final u = username.toUpperCase();
    final looksAssociate = RegExp(r'^(DIR|LVL|AS|ASC)-').hasMatch(u);
    final looksCustomer = RegExp(r'^AJIC').hasMatch(u);
    if (want == 'admin') return !looksAssociate && !looksCustomer;
    if (want == 'associate') return looksAssociate;
    return !looksAssociate; // customer
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: const Color(0xFFB4232C)),
    );
  }

  /// Associate / Customer login with the ID & password generated by Admin.
  /// Associate account -> Associate dashboard, Customer account -> Customer dashboard.
  Future<void> _loginAuto(String username, String password) async {
    setState(() => _isLoading = true);

    final looksAssociate = RegExp(r'^(DIR|LVL|AS|ASC)-').hasMatch(username.toUpperCase());
    final base = <String, dynamic>{
      'identifier': username,
      'username': username,
      'loginId': username,
      'password': password,
    };
    // (path, body, account type this attempt is for)
    final asAssociate = <(String, Map<String, dynamic>, String)>[
      ('/auth/login', {...base, 'role': 'associate'}, 'associate'),
      ('/associates/login', base, 'associate'),
    ];
    // Customer ID (AJIC...) – backend may read customerCode OR customerId, on any of these login APIs
    final cust = <String, dynamic>{
      ...base,
      'customerCode': username,
      'customerId': username,
      'customerID': username,
      'code': username,
    };
    final asCustomer = <(String, Map<String, dynamic>, String)>[
      ('/customers/login', cust, 'customer'),
      ('/customer/login', cust, 'customer'),
      ('/auth/customer-login', cust, 'customer'),
      ('/auth/customer/login', cust, 'customer'),
      ('/customers/auth/login', cust, 'customer'),
      ('/auth/login', {...cust, 'role': 'customer', 'userType': 'customer'}, 'customer'),
    ];
    // Employee = user created in Admin → Permission → Add Users
    final asEmployee = <(String, Map<String, dynamic>, String)>[
      ('/users/login', {...base, 'employeeCode': username, 'email': username}, 'employee'),
      ('/auth/login', {...base, 'role': 'employee'}, 'employee'),
    ];
    final looksCustomer = RegExp(r'^AJIC').hasMatch(username.toUpperCase());
    final attempts = looksAssociate
        ? [...asAssociate, ...asCustomer, ...asEmployee]
        : looksCustomer
        ? asCustomer // Customer ID -> only customer login APIs
        : [...asCustomer, ...asAssociate, ...asEmployee];
    String? customerMessage; // message from a customer-specific API (shown first for AJIC IDs)

    String? serverMessage;
    bool reached = false;

    try {
      for (final a in attempts) {
        for (final baseUrl in _baseUrls) {
          _dio.options.baseUrl = baseUrl;
          try {
            final res = await _dio.post(a.$1, data: a.$2);
            debugPrint('[LOGIN] POST $baseUrl${a.$1} -> ${res.statusCode}');
            reached = true;
            if (res.statusCode != 200 && res.statusCode != 201) break;

            final data = res.data;
            final token =
                (data is Map ? (data['token'] ?? data['accessToken'] ?? (data['data'] is Map ? data['data']['token'] : null)) : null)?.toString() ??
                    '';

            // Which account is this really?
            var account = _serverRole(data, token, a.$1);
            if (account.isEmpty) account = looksAssociate ? 'associate' : a.$3;

            Map<String, dynamic>? user;
            if (data is Map) {
              for (final k in ['user', 'employee', 'customer', 'associate', 'data']) {
                if (data[k] is Map) {
                  user = Map<String, dynamic>.from(data[k]);
                  break;
                }
              }
            }

            // Blocked / inactive account
            final status = (user?['status'] ?? '').toString().toLowerCase();
            if (status == 'inactive' || status == 'suspended' || status == 'disabled' || status == 'blocked') {
              if (!mounted) return;
              _showError('Your account is inactive. Please contact Adi Shakti support.');
              return;
            }

            // ADMIN account on the normal Login button -> NOT allowed.
            // Admin dashboard opens ONLY from "Administrator Portal Login".
            if (account == 'admin') {
              await SessionStorage.clear();
              if (!mounted) return;
              _showError('This is an Administrator ID. Please use "Administrator Portal Login" to open the Admin dashboard.');
              return;
            }

            // An employee may only log in through an employee attempt
            if (account == 'employee' && a.$3 != 'employee') break; // try the employee login instead
            final role = switch (account) {
              'customer' => 'Customer',
              'employee' => 'Employee',
              _ => 'Associate',
            };
            final id = (account == 'customer'
                ? (user?['customerCode'] ?? user?['customerId'] ?? user?['loginId'])
                : account == 'employee'
                ? (user?['loginId'] ?? user?['employeeCode'] ?? user?['empCode'] ?? user?['email'])
                : (user?['loginId'] ?? user?['associateCode'] ?? user?['userId']))
                ?.toString() ??
                username;

            if (token.isNotEmpty) await SessionStorage.saveToken(token);
            await SessionStorage.saveSession(role, id.isNotEmpty ? id : username);
            await _saveProfileFrom(res.data);
            await SessionStorage.saveRole(role);
            if (role == 'Employee') await AdminSidebarAccess.saveLoginUser(user);

            if (!mounted) return;
            // Normal login never opens /admin
            context.go(switch (role) {
              'Customer' => '/customer',
              'Employee' => '/employee',
              _ => '/associate',
            });
            return;
          } on DioException catch (e) {
            if (e.response != null) {
              reached = true;
              final code = e.response!.statusCode ?? 0;
              final d = e.response!.data;
              debugPrint('[LOGIN] POST $baseUrl${a.$1} -> $code ${d is Map ? (d['message'] ?? d['error'] ?? d['msg']) : ''}');
              if (code != 404 && d is Map) {
                final m = (d['message'] ?? d['error'] ?? d['msg'])?.toString();
                if (m != null && m.trim().isNotEmpty) {
                  serverMessage ??= m;
                  if (a.$3 == 'customer' && a.$1 != '/auth/login') customerMessage ??= m;
                }
              }
              break; // server answered -> next attempt (no need to try the other server)
            }
            // no answer from this server -> try next base URL
          } catch (_) {}
        }
      }

      if (!mounted) return;
      await SessionStorage.clear();
      if (!mounted) return;
      _showError(
          !reached
              ? 'Server not reachable. Please check your internet / server and try again.'
              : (customerMessage ?? serverMessage ?? 'Invalid Login ID or Password.'));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Login Function
  Future<void> _login() async {
    if (_userController.text.trim().isEmpty || _passwordController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter Login ID and Password.'),
        ),
      );
      return;
    }

    final username = _userController.text.trim();
    final password = _passwordController.text.trim();

    // Never keep an old session (token / role) from a previous login
    await SessionStorage.clear();
    if (!mounted) return;

    // ONE login for Associate & Customer: the server account decides which dashboard opens
    if (_role != 'Admin') {
      await _loginAuto(username, password);
      return;
    }

    // 1. ADMIN & ASSOCIATE LOGIN - BACKEND API
    if (_role == 'Admin' || _role == 'Associate') {
      setState(() => _isLoading = true);

      try {
        Response? response;
        DioException? lastError;
        String usedPath = '/auth/login';

        for (final baseUrl in _baseUrls) {
          _dio.options.baseUrl = baseUrl;
          try {
            usedPath = '/auth/login';
            response = await _dio.post(
              '/auth/login',
              data: {
                'identifier': username,
                'username': username,
                'loginId': username,
                'password': password,
                'role': _role.toLowerCase(),
              },
            );
            if (response.statusCode == 200 || response.statusCode == 201) {
              break;
            }
          } on DioException catch (e1) {
            lastError = e1;
            if (e1.response?.statusCode == 404 && _role == 'Associate') {
              try {
                usedPath = '/associates/login';
                response = await _dio.post(
                  '/associates/login',
                  data: {
                    'identifier': username,
                    'username': username,
                    'loginId': username,
                    'password': password,
                  },
                );
                if (response.statusCode == 200 || response.statusCode == 201) {
                  break;
                }
              } on DioException catch (e2) {
                lastError = e2;
              }
            }
          } catch (_) {}
        }

        if (!mounted) return;

        if (response != null && (response.statusCode == 200 || response.statusCode == 201)) {
          final data = response.data;
          final token =
              (data is Map ? (data['token'] ?? data['accessToken'] ?? (data['data'] is Map ? data['data']['token'] : null)) : null)?.toString() ?? '';

          // ROLE CHECK: Admin ID -> only Admin dashboard, Associate ID -> only Associate dashboard
          final server = _serverRole(data, token, usedPath);
          if (!_roleAllowed(_role, server, username)) {
            await SessionStorage.clear();
            if (!mounted) return;
            _showError(_role == 'Admin' && server.isNotEmpty
                ? 'This is a ${server[0].toUpperCase()}${server.substring(1)} ID, not an Administrator ID. Please go "Back to User Login" and use the normal Login button.'
                : server.isNotEmpty
                ? 'This ID is a ${server[0].toUpperCase()}${server.substring(1)} account. Please login as ${server[0].toUpperCase()}${server.substring(1)}.'
                : 'Invalid $_role ID or password.');
            return;
          }

          if (token.isNotEmpty) {
            await SessionStorage.saveToken(token);
          }
          await SessionStorage.saveSession(_role, username);
          await SessionStorage.saveRole(_role);
          await _saveProfileFrom(data);

          if (!mounted) return;

          if (_role == 'Admin') {
            context.go('/admin');
          } else {
            context.go('/associate');
          }
        } else {
          String message = 'Invalid $_role credentials.';
          if (lastError?.response?.data is Map) {
            final errMap = lastError!.response!.data as Map;
            final msg = errMap['message']?.toString() ?? errMap['error']?.toString();
            if (msg != null && msg.isNotEmpty) {
              message = msg;
            }
          }

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(message), backgroundColor: const Color(0xFFB4232C)),
          );
        }
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Something went wrong. Please try again.'),
            backgroundColor: Color(0xFFB4232C),
          ),
        );
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }

      return;
    }

    // 2. CUSTOMER ROLE LOGIN - STRICT CUSTOMER ID & PASSWORD AUTHENTICATION
    if (_role == 'Customer') {
      // Reject email identifier for Customer
      if (username.contains('@')) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Customer login requires a valid Customer ID (e.g. AJIC49363). Email login is not permitted.'),
            backgroundColor: Color(0xFFB4232C),
          ),
        );
        return;
      }

      // Reject mobile number identifier for Customer
      final digitsOnly = username.replaceAll(RegExp(r'\D'), '');
      if (digitsOnly.length == 10 && RegExp(r'^\d{10}$').hasMatch(username)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Customer login requires a valid Customer ID (e.g. AJIC49363). Mobile number login is not permitted.'),
            backgroundColor: Color(0xFFB4232C),
          ),
        );
        return;
      }

      // Reject Associate or Admin ID for Customer
      final upperUser = username.toUpperCase();
      if (upperUser.startsWith('AS-') || upperUser.startsWith('DIR-') || upperUser.startsWith('AD-')) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Invalid Customer ID. Please enter your generated Customer ID (e.g. AJIC49363).'),
            backgroundColor: Color(0xFFB4232C),
          ),
        );
        return;
      }

      // Perform Backend Authentication via POST /auth/login
      setState(() => _isLoading = true);

      Response? response;
      DioException? lastError;
      String usedPath = '/auth/login';

      for (final baseUrl in _baseUrls) {
        _dio.options.baseUrl = baseUrl;
        try {
          usedPath = '/auth/login';
          response = await _dio.post(
            '/auth/login',
            data: {
              'identifier': username,
              'username': username,
              'loginId': username,
              'customerCode': username,
              'password': password,
              'role': 'customer',
            },
          );
          if (response.statusCode == 200 || response.statusCode == 201) {
            break;
          }
        } on DioException catch (e1) {
          lastError = e1;
          if (e1.response?.statusCode == 404) {
            try {
              usedPath = '/customers/login';
              response = await _dio.post(
                '/customers/login',
                data: {
                  'identifier': username,
                  'customerCode': username,
                  'loginId': username,
                  'password': password,
                },
              );
              if (response.statusCode == 200 || response.statusCode == 201) {
                break;
              }
            } on DioException catch (e2) {
              lastError = e2;
            }
          }
        } catch (_) {}
      }

      if (!mounted) return;
      setState(() => _isLoading = false);

      if (response != null && (response.statusCode == 200 || response.statusCode == 201)) {
        final data = response.data;
        Map<String, dynamic>? userData;

        if (data is Map) {
          if (data['user'] is Map) {
            userData = Map<String, dynamic>.from(data['user']);
          } else if (data['customer'] is Map) {
            userData = Map<String, dynamic>.from(data['customer']);
          } else if (data['data'] is Map) {
            userData = Map<String, dynamic>.from(data['data']);
          }
        }

        // Verify inactive customer account status
        if (userData != null) {
          final status = (userData['status'] ?? '').toString().toLowerCase();
          if (status == 'inactive' || status == 'suspended' || status == 'disabled') {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Your customer account is currently inactive. Please contact support.'),
                backgroundColor: Color(0xFFB4232C),
              ),
            );
            return;
          }
        }

        // Save JWT Token & Session Details
        final token =
            (data is Map ? (data['token'] ?? data['accessToken'] ?? (data['data'] is Map ? data['data']['token'] : null)) : null)?.toString() ?? '';

        // ROLE CHECK: only a real Customer account may open the Customer dashboard
        final server = _serverRole(data, token, usedPath);
        if (!_roleAllowed('Customer', server, username)) {
          await SessionStorage.clear();
          if (!mounted) return;
          _showError(server.isNotEmpty
              ? 'This ID is a ${server[0].toUpperCase()}${server.substring(1)} account. Please login as ${server[0].toUpperCase()}${server.substring(1)}.'
              : 'Invalid Customer ID or password.');
          return;
        }
        if (token.isNotEmpty) {
          await SessionStorage.saveToken(token);
        }

        final returnedId = (userData != null ? (userData['customerCode'] ?? userData['loginId'] ?? userData['id']) : null)?.toString() ?? username;

        await SessionStorage.saveSession('Customer', returnedId);
        await SessionStorage.saveRole('Customer');

        if (!mounted) return;
        context.go('/customer');
      } else {
        String errorMsg = 'Invalid Customer ID or password. Please verify your credentials.';
        if (lastError?.response?.data is Map) {
          final errMap = lastError!.response!.data as Map;
          final msg = errMap['message']?.toString() ?? errMap['error']?.toString();
          if (msg != null && msg.isNotEmpty) {
            errorMsg = msg;
          }
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errorMsg), backgroundColor: const Color(0xFFB4232C)),
        );
      }
    }
  }

  // ═══════════════════════ UI ═══════════════════════
  static const _gold = Color(0xFFC9A24A);
  static const _maroon = AppColors.maroon;

  InputDecoration _fieldDeco(String hint, IconData icon, {Widget? suffix}) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: Color(0xFFB8ABA5), fontWeight: FontWeight.w600),
    filled: true,
    fillColor: const Color(0xFFF6F0E8),
    contentPadding: const EdgeInsets.symmetric(vertical: 13, horizontal: 10),
    prefixIcon: Padding(
      padding: const EdgeInsets.all(8),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(color: _maroon.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, color: _maroon, size: 17),
      ),
    ),
    prefixIconConstraints: const BoxConstraints(minWidth: 48, minHeight: 46),
    suffixIcon: suffix,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFECE3D8), width: 1.5)),
    enabledBorder:
    OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFECE3D8), width: 1.5)),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _gold, width: 1.6)),
  );

  Widget _stars() => LayoutBuilder(builder: (context, c) {
    final dots = <Widget>[];
    for (var i = 0; i < 46; i++) {
      final x = ((i * 73) % 100) / 100.0;
      final y = ((i * 37 + 11) % 100) / 100.0;
      final sz = 1.5 + (i % 3);
      dots.add(Positioned(
        left: x * c.maxWidth,
        top: y * c.maxHeight * 0.85,
        child: Container(
          width: sz,
          height: sz,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _gold.withValues(alpha: 0.25 + (i % 4) * 0.12),
            boxShadow: [BoxShadow(color: _gold.withValues(alpha: 0.3), blurRadius: 4)],
          ),
        ),
      ));
    }
    return Stack(children: dots);
  });

  Widget _house(double w, double h) => SizedBox(
    width: w,
    height: h + w * 0.45,
    child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
      CustomPaint(size: Size(w, w * 0.45), painter: _RoofPainter()),
      Container(
        width: w * 0.86,
        height: h,
        color: const Color(0xFF2A060A),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          for (var i = 0; i < 2; i++) Container(width: w * 0.14, height: w * 0.14, color: const Color(0xFFE9C98A).withValues(alpha: 0.85)),
        ]),
      ),
    ]),
  );

  Widget _skyline() => Positioned(
    left: 0,
    right: 0,
    bottom: 0,
    child: SizedBox(
      height: 120,
      child: Stack(children: [
        Positioned(left: -10, bottom: 18, child: _house(54, 36)),
        Positioned(left: 130, bottom: 22, child: _house(46, 30)),
        Positioned(right: 140, bottom: 20, child: _house(50, 34)),
        Positioned(right: 8, bottom: 16, child: _house(58, 40)),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: CustomPaint(size: const Size(double.infinity, 40), painter: _HillPainter()),
        ),
      ]),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final admin = _role == 'Admin';
    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF2A060A), Color(0xFF3A0A0A), Color(0xFF4A1010), Color(0xFF2A060A)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          Positioned.fill(child: _stars()),
          _skyline(),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 370),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: _gold.withValues(alpha: 0.55), width: 1.3),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 30, offset: const Offset(0, 14)),
                          BoxShadow(color: _gold.withValues(alpha: 0.18), blurRadius: 20, spreadRadius: -4),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        // gold glow line on top
                        Container(
                          height: 3,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(colors: [Colors.transparent, _gold.withValues(alpha: 0.9), Colors.transparent]),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                            Center(
                              child: Image.asset(
                                AppAssets.logo,
                                height: 74,
                                fit: BoxFit.contain,
                                errorBuilder: (context, error, stackTrace) => const Icon(Icons.home_work_rounded, size: 60, color: _maroon),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                              Container(width: 46, height: 1.2, color: _gold.withValues(alpha: 0.7)),
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 8),
                                child: Icon(Icons.auto_awesome_rounded, size: 13, color: _gold),
                              ),
                              Container(width: 46, height: 1.2, color: _gold.withValues(alpha: 0.7)),
                            ]),
                            const SizedBox(height: 8),
                            Text(
                              admin ? 'Administrator Login' : 'Welcome Back',
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: _maroon, letterSpacing: 0.2),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              admin ? 'Sign in with your administrator credentials' : 'Sign in to continue to your Adi Shakti account',
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 12, color: Color(0xFF7D6E6A), fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 16),
                            TextField(
                              controller: _userController,
                              textInputAction: TextInputAction.next,
                              style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: Color(0xFF2B1D1F)),
                              decoration: _fieldDeco(
                                  admin ? 'Admin User ID' : 'Login ID', admin ? Icons.admin_panel_settings_outlined : Icons.person_outline_rounded),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              onSubmitted: (_) => _isLoading ? null : _login(),
                              style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: Color(0xFF2B1D1F)),
                              decoration: _fieldDeco(
                                'Password',
                                Icons.lock_outline_rounded,
                                suffix: IconButton(
                                  icon: Icon(_obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                      color: const Color(0xFF7D6E6A), size: 21),
                                  onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                                ),
                              ),
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                style: TextButton.styleFrom(
                                    visualDensity: VisualDensity.compact, padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2)),
                                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Please contact Adi Shakti Support to reset your password.')),
                                ),
                                child: const Text('Forgot Password?', style: TextStyle(color: _maroon, fontWeight: FontWeight.w700, fontSize: 12)),
                              ),
                            ),
                            Container(
                              height: 48,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                gradient: const LinearGradient(
                                    colors: [Color(0xFF8B1E2B), Color(0xFF3A0A0A)], begin: Alignment.centerLeft, end: Alignment.centerRight),
                                border: Border.all(color: _gold.withValues(alpha: 0.45)),
                                boxShadow: [BoxShadow(color: _maroon.withValues(alpha: 0.28), blurRadius: 10, offset: const Offset(0, 4))],
                              ),
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                  shadowColor: Colors.transparent,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                ),
                                onPressed: _isLoading ? null : _login,
                                icon: _isLoading
                                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                    : const Icon(Icons.lock_open_rounded, color: Color(0xFFC9A24A), size: 21),
                                label: Text(admin ? 'Login as Admin' : 'Login',
                                    style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, letterSpacing: 0.3)),
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Row(children: [
                              Expanded(child: Divider(color: Color(0xFFECE3D8), thickness: 1)),
                              Padding(
                                padding: EdgeInsets.symmetric(horizontal: 12),
                                child: Text('OR',
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF7D6E6A), letterSpacing: 1)),
                              ),
                              Expanded(child: Divider(color: Color(0xFFECE3D8), thickness: 1)),
                            ]),
                            const SizedBox(height: 12),
                            SizedBox(
                              height: 46,
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(color: _gold.withValues(alpha: 0.9), width: 1.3),
                                  backgroundColor: const Color(0xFFFDFAF5),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                ),
                                onPressed: () {
                                  setState(() => _role = admin ? 'User' : 'Admin');
                                  if (!admin) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text('Admin Portal selected. Log in with Administrator credentials.'), backgroundColor: _maroon),
                                    );
                                  }
                                },
                                icon: Icon(admin ? Icons.arrow_back_rounded : Icons.admin_panel_settings_outlined, color: _maroon, size: 20),
                                label: Text(
                                  admin ? 'Back to User Login' : 'Administrator Portal Login',
                                  style: const TextStyle(color: _maroon, fontWeight: FontWeight.w700, fontSize: 13.5),
                                ),
                              ),
                            ),
                          ]),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 18),
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.lock_outline_rounded, size: 14, color: Colors.white.withValues(alpha: 0.75)),
                      const SizedBox(width: 6),
                      Text('Secure login • 256-bit encrypted',
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 12.5, fontWeight: FontWeight.w700)),
                    ]),
                    const SizedBox(height: 6),
                    Text('© 2026 Ādi Shakti Coloniser & Homebuilders.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12.5, fontWeight: FontWeight.w500)),
                  ]),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoofPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Path()
      ..moveTo(0, size.height)
      ..lineTo(size.width / 2, 0)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(p, Paint()..color = const Color(0xFF2A060A));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _HillPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Path()
      ..moveTo(0, size.height * 0.55)
      ..quadraticBezierTo(size.width / 2, -size.height * 0.2, size.width, size.height * 0.55)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(p, Paint()..color = const Color(0xFF2A060A));
    final line = Path()
      ..moveTo(0, size.height * 0.55)
      ..quadraticBezierTo(size.width / 2, -size.height * 0.2, size.width, size.height * 0.55);
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = const Color(0xFFC9A24A).withValues(alpha: 0.6),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
