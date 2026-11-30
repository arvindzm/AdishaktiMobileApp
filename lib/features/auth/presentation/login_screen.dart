import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/storage/session_storage.dart';

// Colors used across the login screen and painters
const Color _maroon = Color(0xFF6B0F1A);
const Color _deepMaroon = Color(0xFF380808);
const Color _darkest = Color(0xFF240404);
const Color _gold = Color(0xFFD4AF37);
const Color _goldL = Color(0xFFFFE08A);
const Color _ink = Color(0xFF1E293B);
const Color _slate = Color(0xFF64748B);

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with TickerProviderStateMixin {
  final _userController = TextEditingController();
  final _passwordController = TextEditingController();

  String _role = 'User'; // 'User' = Associate/Customer (auto-detected), 'Admin' = Administrator
  bool _obscurePassword = true;
  bool _isLoading = false;

  // Animation Controllers
  late final AnimationController _bgAnimCtrl;       // 20s background loop (sparkles)
  late final AnimationController _entryAnimCtrl;    // 600ms entrance fade + slide up
  late final AnimationController _buttonPressCtrl; // 160ms button press scale
  late final AnimationController _shineAnimCtrl;   // 4s button shine sweep

  // Focus Nodes for glowing input fields
  final FocusNode _userFocusNode = FocusNode();
  final FocusNode _passwordFocusNode = FocusNode();
  bool _isUserFocused = false;
  bool _isPasswordFocused = false;

  // Backend API Configuration with candidate base URLs
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: kIsWeb ? 'http://192.168.1.15:5000/api' : 'http://10.0.2.2:5000/api',
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: {
        'Content-Type': 'application/json',
      },
    ),
  );

  final List<String> _baseUrls = const [
    'http://192.168.1.15:5000/api',
    'http://10.0.2.2:5000/api',
  ];

  @override
  void initState() {
    super.initState();

    _bgAnimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();

    _entryAnimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();

    _buttonPressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 160),
    );

    _shineAnimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();

    _userFocusNode.addListener(() {
      setState(() => _isUserFocused = _userFocusNode.hasFocus);
    });
    _passwordFocusNode.addListener(() {
      setState(() => _isPasswordFocused = _passwordFocusNode.hasFocus);
    });
  }

  @override
  void dispose() {
    _bgAnimCtrl.dispose();
    _entryAnimCtrl.dispose();
    _buttonPressCtrl.dispose();
    _shineAnimCtrl.dispose();

    _userFocusNode.dispose();
    _passwordFocusNode.dispose();

    _userController.dispose();
    _passwordController.dispose();
    _dio.close();
    super.dispose();
  }

  /// Reads the role from the JWT token payload (if the token has one).
  String _roleFromToken(String token) {
    try {
      final parts = token.split('.');
      if (parts.length < 2) return '';
      final payload = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))));
      if (payload is Map) {
        final r = payload['role'] ?? payload['userType'] ?? payload['type'] ??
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
      if (x.contains('admin')) return 'admin';
      if (x.contains('associate') || x.contains('agent') || x.contains('partner')) return 'associate';
      if (x.contains('customer') || x.contains('client')) return 'customer';
      return '';
    }
    if (data is Map) {
      final maps = <Map>[data];
      for (final k in ['user', 'data', 'customer', 'admin']) {
        if (data[k] is Map) maps.add(data[k] as Map);
        if (data['data'] is Map && (data['data'] as Map)[k] is Map) maps.add((data['data'] as Map)[k] as Map);
      }
      for (final m in maps) {
        for (final k in ['role', 'userRole', 'userType', 'accountType']) {
          final v = m[k];
          if (v != null && norm(v.toString()).isNotEmpty) return norm(v.toString());
        }
      }
      if (data['customer'] is Map || (data['data'] is Map && (data['data'] as Map)['customer'] is Map)) return 'customer';
    }
    final t = norm(_roleFromToken(token));
    if (t.isNotEmpty) return t;
    if (usedPath == '/associates/login') return 'associate';
    if (usedPath == '/customers/login') return 'customer';
    return '';
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
  }

  Future<void> _loginAuto(String username, String password) async {
    setState(() => _isLoading = true);
    final looksAssociate = RegExp(r'^(DIR|LVL|AS|ASC)-').hasMatch(username.toUpperCase());
    final base = <String, dynamic>{
      'identifier': username,
      'username': username,
      'loginId': username,
      'password': password,
    };
    final asAssociate = <(String, Map<String, dynamic>, String)>[
      ('/auth/login', {...base, 'role': 'associate'}, 'associate'),
      ('/associates/login', base, 'associate'),
    ];
    final asCustomer = <(String, Map<String, dynamic>, String)>[
      ('/auth/login', {...base, 'customerCode': username, 'role': 'customer'}, 'customer'),
      ('/customers/login', {...base, 'customerCode': username}, 'customer'),
    ];
    final attempts = looksAssociate ? [...asAssociate, ...asCustomer] : [...asCustomer, ...asAssociate];
    String? serverMessage;
    bool reached = false;
    try {
      for (final a in attempts) {
        for (final baseUrl in _baseUrls) {
          _dio.options.baseUrl = baseUrl;
          try {
            final res = await _dio.post(a.$1, data: a.$2);
            reached = true;
            if (res.statusCode != 200 && res.statusCode != 201) break;
            final data = res.data;
            final token = (data is Map
                        ? (data['token'] ?? data['accessToken'] ?? (data['data'] is Map ? data['data']['token'] : null))
                        : null)
                    ?.toString() ??
                '';
            var account = _serverRole(data, token, a.$1);
            if (account.isEmpty) account = looksAssociate ? 'associate' : a.$3;
            // Admin must use the "Administrator Portal Login" button
            if (account == 'admin') {
              await SessionStorage.clear();
              if (!mounted) return;
              _showError('Admin please use "Administrator Portal Login" to sign in.');
              return;
            }
            Map<String, dynamic>? user;
            if (data is Map) {
              for (final k in ['user', 'customer', 'associate', 'data']) {
                if (data[k] is Map) {
                  user = Map<String, dynamic>.from(data[k]);
                  break;
                }
              }
            }
            final status = (user?['status'] ?? '').toString().toLowerCase();
            if (status == 'inactive' || status == 'suspended' || status == 'disabled' || status == 'blocked') {
              if (!mounted) return;
              _showError('Your account is inactive. Please contact Adi Shakti support.');
              return;
            }
            final role = account == 'admin' ? 'Admin' : (account == 'customer' ? 'Customer' : 'Associate');
            final id = (account == 'customer'
                        ? (user?['customerCode'] ?? user?['customerId'] ?? user?['loginId'])
                        : (user?['loginId'] ?? user?['associateCode'] ?? user?['userId']))
                    ?.toString() ??
                username;
            final cleanId = (id.isNotEmpty ? id : username).trim().toUpperCase();
            // registered name from the login response (if the server sends it)
            final first = (user?['firstName'] ?? '').toString().trim();
            final last = (user?['lastName'] ?? '').toString().trim();
            final regName = ((user?['fullName'] ?? user?['name'] ?? user?['customerName'] ?? '').toString().trim().isNotEmpty
                    ? (user?['fullName'] ?? user?['name'] ?? user?['customerName']).toString().trim()
                    : '$first $last'.trim());

            if (token.isNotEmpty) await SessionStorage.saveToken(token);
            await SessionStorage.saveSession(role, cleanId);
            await SessionStorage.saveRole(role);
            await SessionStorage.saveUserCode(cleanId);
            if (regName.isNotEmpty && regName.toUpperCase() != cleanId) {
              await SessionStorage.saveUserName(regName);
            }

            if (!mounted) return;
            context.go(role == 'Admin' ? '/admin' : (role == 'Customer' ? '/customer' : '/associate'));
            return;
          } on DioException catch (e) {
            if (e.response != null) {
              reached = true;
              final code = e.response!.statusCode ?? 0;
              final d = e.response!.data;
              if (code != 404 && d is Map) {
                final m = (d['message'] ?? d['error'] ?? d['msg'])?.toString();
                if (m != null && m.trim().isNotEmpty) serverMessage ??= m;
              }
              break;
            }
          } catch (_) {}
        }
      }
      if (!mounted) return;
      await SessionStorage.clear();
      if (!mounted) return;
      _showError(!reached
          ? 'Server not reachable. Please check your internet / server and try again.'
          : (serverMessage ?? 'Invalid Login ID or Password.'));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Login Function
  Future<void> _login() async {
    if (_userController.text.trim().isEmpty ||
        _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter Login ID and Password.'),
        ),
      );
      return;
    }

    final username = _userController.text.trim();
    final password = _passwordController.text;

    // Never keep an old session (token / role) from a previous login
    await SessionStorage.clear();
    if (!mounted) return;

    // ONE login for Associate & Customer: the server account decides which dashboard opens
    if (_role != 'Admin') {
      await _loginAuto(username, password);
      return;
    }

    // 1. ADMIN LOGIN - BACKEND API
    if (_role == 'Admin') {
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
            if (e1.response != null) {
              lastError = e1;
              break;
            } else {
              lastError ??= e1;
            }
          } catch (_) {}
        }

        if (!mounted) return;

        if (response != null && (response.statusCode == 200 || response.statusCode == 201)) {
          final data = response.data;
          if (data is Map) {
            debugPrint('DEBUG [LoginScreen] Login Response Keys: ${data.keys.toList()}');
          }

          Map<String, dynamic>? userObj;
          if (data is Map) {
            if (data['user'] is Map) {
              userObj = Map<String, dynamic>.from(data['user']);
            } else if (data['admin'] is Map) {
              userObj = Map<String, dynamic>.from(data['admin']);
            } else if (data['data'] is Map && data['data']['user'] is Map) {
              userObj = Map<String, dynamic>.from(data['data']['user']);
            } else if (data['data'] is Map) {
              userObj = Map<String, dynamic>.from(data['data']);
            } else {
              userObj = Map<String, dynamic>.from(data);
            }
          }

          String extractedName = '';
          String extractedEmail = '';
          String extractedCode = '';

          if (userObj != null) {
            final fName = (userObj['firstName'] ?? userObj['first_name'] ?? '').toString().trim();
            final lName = (userObj['lastName'] ?? userObj['last_name'] ?? '').toString().trim();
            final combined = '$fName $lName'.trim();

            extractedName = (userObj['name'] ??
                    userObj['fullName'] ??
                    userObj['full_name'] ??
                    userObj['username'] ??
                    (combined.isNotEmpty ? combined : null) ??
                    '')
                .toString()
                .trim();

            extractedEmail = (userObj['email'] ?? userObj['emailId'] ?? '').toString().trim();

            extractedCode = (userObj['associateCode'] ??
                    userObj['adminCode'] ??
                    userObj['code'] ??
                    userObj['userCode'] ??
                    userObj['employeeId'] ??
                    userObj['loginId'] ??
                    userObj['_id'] ??
                    userObj['id'] ??
                    '')
                .toString()
                .trim();
          }

          final token = (data is Map
                  ? (data['token'] ??
                      data['accessToken'] ??
                      data['jwt'] ??
                      data['access_token'] ??
                      (data['data'] is Map ? (data['data']['token'] ?? data['data']['accessToken']) : null))
                  : null)
              ?.toString() ??
              '';

          // ROLE CHECK: Admin ID -> only Admin dashboard
          final server = _serverRole(data, token, usedPath);
          if (server.isNotEmpty && server != 'admin') {
            await SessionStorage.clear();
            if (!mounted) return;
            _showError('This ID is a ${server[0].toUpperCase()}${server.substring(1)} account. Please login using the User form.');
            return;
          }

          if (token.isNotEmpty) {
            await SessionStorage.saveToken(token);
          } else {
            await SessionStorage.saveToken('token_${DateTime.now().millisecondsSinceEpoch}_$username');
          }
          await SessionStorage.saveSession(_role, username);
          await SessionStorage.saveRole(_role);

          if (extractedName.isNotEmpty) {
            await SessionStorage.saveUserName(extractedName);
          }
          if (extractedEmail.isNotEmpty) {
            await SessionStorage.saveUserEmail(extractedEmail);
          }
          if (extractedCode.isNotEmpty) {
            await SessionStorage.saveUserCode(extractedCode);
          }

          if (!mounted) return;
          context.go('/admin');
        } else {
          String message = 'Invalid $_role credentials.';
          if (lastError != null && lastError.response == null) {
            message = 'Server not reachable. Please start the backend / check Wi-Fi and try again.';
          } else if (lastError?.response?.data is Map) {
            final errMap = lastError!.response!.data as Map;
            final msg = errMap['message']?.toString() ?? errMap['error']?.toString();
            if (msg != null && msg.isNotEmpty) message = msg;
          }

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(message), backgroundColor: Colors.red),
          );
        }
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Something went wrong. Please try again.'),
            backgroundColor: Colors.red,
          ),
        );
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
  }



  Widget _buildDecoratedInputField({
    required Widget child,
    required bool isFocused,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: 50,
      decoration: BoxDecoration(
        color: const Color(0xFFF4F5F7),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isFocused ? _maroon : const Color(0xFFE5E1E0),
          width: isFocused ? 1.6 : 1.2,
        ),
        boxShadow: isFocused
            ? [
                BoxShadow(
                  color: _maroon.withValues(alpha: 0.18),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ]
            : const [
                BoxShadow(
                  color: Color(0x06000000),
                  blurRadius: 4,
                  offset: Offset(0, 2),
                ),
              ],
      ),
      child: child,
    );
  }

  Widget _prefixIconTile(IconData icon) {
    return Container(
      width: 32,
      height: 32,
      margin: const EdgeInsets.only(left: 8, right: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(9),
        gradient: LinearGradient(
          colors: [
            _maroon.withValues(alpha: 0.12),
            _gold.withValues(alpha: 0.12),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Icon(icon, color: _maroon, size: 17),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _darkest,
      body: AnimatedBuilder(
        animation: Listenable.merge([_bgAnimCtrl, _entryAnimCtrl, _shineAnimCtrl]),
        builder: (context, _) {
          final t = _bgAnimCtrl.value;
          final entry = Curves.easeOutCubic.transform(_entryAnimCtrl.value);

          return Stack(
            children: [
              // 1. LinearGradient Background
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF5A1218), _deepMaroon, _darkest],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
              ),

              // 2. Softer RadialGradient Gold Glow
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0, -0.45),
                      radius: 0.8,
                      colors: [
                        _gold.withValues(alpha: 0.16),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),

              // 3. CustomPaint(_SparklesPainter)
              Positioned.fill(
                child: CustomPaint(
                  painter: _SparklesPainter(t: t),
                ),
              ),

              // 4. Bottom Skyline Silhouette (170px height)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 170,
                child: CustomPaint(
                  painter: _SkylinePainter(),
                ),
              ),

              // Main Responsive Content (Fade in + Slide Up 20px, NO tilt)
              SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 400),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Opacity(
                            opacity: entry.clamp(0.0, 1.0),
                            child: Transform.translate(
                              offset: Offset(0, (1 - entry) * 20),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(color: _gold.withValues(alpha: 0.45), width: 1),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.45),
                                      blurRadius: 34,
                                      offset: const Offset(0, 16),
                                    ),
                                    BoxShadow(
                                      color: _gold.withValues(alpha: 0.18),
                                      blurRadius: 34,
                                      offset: const Offset(0, 0),
                                    ),
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(24),
                                  child: Stack(
                                    children: [
                                      // 3px Gold Gradient Hairline at Top
                                      Positioned(
                                        left: 0,
                                        right: 0,
                                        top: 0,
                                        height: 3,
                                        child: DecoratedBox(
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: [
                                                Colors.transparent,
                                                _gold.withValues(alpha: 0.8),
                                                Colors.transparent,
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),

                                      // Card Content Padding
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment: CrossAxisAlignment.stretch,
                                          children: [
                                            // Direct Logo (No circle, no background, height 96, centered)
                                            Center(
                                              child: Image.asset(
                                                AppAssets.logo,
                                                height: 96,
                                                fit: BoxFit.contain,
                                                errorBuilder: (context, error, stackTrace) => const Icon(
                                                  Icons.home_work_rounded,
                                                  size: 60,
                                                  color: _maroon,
                                                ),
                                              ),
                                            ),
                                            // ── Welcome text under logo ──
                                            const SizedBox(height: 14),
                                            Row(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              children: [
                                                Container(
                                                  width: 28,
                                                  height: 1.2,
                                                  decoration: BoxDecoration(
                                                    gradient: LinearGradient(colors: [
                                                      const Color(0xFFD4AF37).withValues(alpha: 0),
                                                      const Color(0xFFD4AF37),
                                                    ]),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                const Icon(Icons.auto_awesome_rounded, size: 12, color: Color(0xFFD4AF37)),
                                                const SizedBox(width: 8),
                                                Container(
                                                  width: 28,
                                                  height: 1.2,
                                                  decoration: BoxDecoration(
                                                    gradient: LinearGradient(colors: [
                                                      const Color(0xFFD4AF37),
                                                      const Color(0xFFD4AF37).withValues(alpha: 0),
                                                    ]),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 10),
                                            const Text(
                                              'Welcome Back',
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                fontSize: 22,
                                                fontWeight: FontWeight.w900,
                                                color: Color(0xFF6B0F1A),
                                                letterSpacing: 0.2,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            const Text(
                                              'Sign in to continue to your Adi Shakti account',
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w600,
                                                color: Color(0xFF64748B),
                                              ),
                                            ),
                                            const SizedBox(height: 18),

                                            // Form Fields with Animated Switcher
                                            AnimatedSwitcher(
                                              duration: const Duration(milliseconds: 300),
                                              switchInCurve: Curves.easeInOut,
                                              switchOutCurve: Curves.easeInOut,
                                              transitionBuilder: (child, animation) {
                                                return FadeTransition(
                                                  opacity: animation,
                                                  child: SlideTransition(
                                                    position: Tween<Offset>(
                                                      begin: const Offset(0, 0.04),
                                                      end: Offset.zero,
                                                    ).animate(animation),
                                                    child: child,
                                                  ),
                                                );
                                              },
                                              child: Column(
                                                key: ValueKey<String>(_role),
                                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                                children: [
                                                  if (_role == 'Admin')
                                                    Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                                      margin: const EdgeInsets.only(bottom: 10),
                                                      decoration: BoxDecoration(
                                                        color: const Color(0xFFFFF2F2),
                                                        borderRadius: BorderRadius.circular(10),
                                                        border: Border.all(color: _gold),
                                                      ),
                                                      child: const Row(
                                                        children: [
                                                          Icon(
                                                            Icons.admin_panel_settings_outlined,
                                                            size: 16,
                                                            color: _maroon,
                                                          ),
                                                          SizedBox(width: 8),
                                                          Expanded(
                                                            child: Text(
                                                              'Administrator Portal Login',
                                                              style: TextStyle(
                                                                color: _maroon,
                                                                fontSize: 12,
                                                                fontWeight: FontWeight.bold,
                                                              ),
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),

                                                  // ID Field
                                                  _buildDecoratedInputField(
                                                    isFocused: _isUserFocused,
                                                    child: TextField(
                                                      controller: _userController,
                                                      focusNode: _userFocusNode,
                                                      style: const TextStyle(fontSize: 14, color: _ink, fontWeight: FontWeight.w600),
                                                      decoration: InputDecoration(
                                                        floatingLabelBehavior: FloatingLabelBehavior.never,
                                                        hintText: _role == 'Admin' ? 'Enter Admin ID' : 'Enter your Login ID',
                                                        hintStyle: const TextStyle(color: _slate, fontSize: 13),
                                                        prefixIcon: _prefixIconTile(
                                                          _role == 'Admin' ? Icons.admin_panel_settings_outlined : Icons.person_outline_rounded,
                                                        ),
                                                        prefixIconConstraints: const BoxConstraints(minWidth: 48, minHeight: 32),
                                                        border: InputBorder.none,
                                                        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(height: 10),

                                                  // Password Field with Toggle (NO FLOATING LABEL)
                                                  _buildDecoratedInputField(
                                                    isFocused: _isPasswordFocused,
                                                    child: TextField(
                                                      controller: _passwordController,
                                                      focusNode: _passwordFocusNode,
                                                      obscureText: _obscurePassword,
                                                      style: const TextStyle(fontSize: 14, color: _ink, fontWeight: FontWeight.w600),
                                                      decoration: InputDecoration(
                                                        floatingLabelBehavior: FloatingLabelBehavior.never,
                                                        hintText: 'Enter Password',
                                                        hintStyle: const TextStyle(color: _slate, fontSize: 13),
                                                        prefixIcon: _prefixIconTile(Icons.lock_outline_rounded),
                                                        prefixIconConstraints: const BoxConstraints(minWidth: 48, minHeight: 32),
                                                        suffixIcon: IconButton(
                                                          icon: Icon(
                                                            _obscurePassword
                                                                ? Icons.visibility_off_outlined
                                                                : Icons.visibility_outlined,
                                                            color: _slate,
                                                            size: 19,
                                                          ),
                                                          onPressed: () {
                                                            setState(() {
                                                              _obscurePassword = !_obscurePassword;
                                                            });
                                                          },
                                                        ),
                                                        border: InputBorder.none,
                                                        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
                                                      ),
                                                    ),
                                                  ),

                                                  // Forgot Password Link
                                                  Row(
                                                    mainAxisAlignment: MainAxisAlignment.end,
                                                    children: [
                                                      Padding(
                                                        padding: const EdgeInsets.only(top: 6, bottom: 12),
                                                        child: GestureDetector(
                                                          onTap: () {
                                                            ScaffoldMessenger.of(context).showSnackBar(
                                                              const SnackBar(
                                                                content: Text('Please contact Adi Shakti Support to reset your password.'),
                                                              ),
                                                            );
                                                          },
                                                          child: const Text(
                                                            'Forgot Password?',
                                                            style: TextStyle(
                                                              color: _maroon,
                                                              fontWeight: FontWeight.w700,
                                                              fontSize: 12,
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),

                                                  // Primary Login Button
                                                  GestureDetector(
                                                    onTapDown: (_) => _buttonPressCtrl.forward(),
                                                    onTapUp: (_) => _buttonPressCtrl.reverse(),
                                                    onTapCancel: () => _buttonPressCtrl.reverse(),
                                                    child: AnimatedBuilder(
                                                      animation: Listenable.merge([_buttonPressCtrl, _shineAnimCtrl]),
                                                      builder: (context, _) {
                                                        final btnScale = 1.0 - 0.03 * _buttonPressCtrl.value;
                                                        final shineVal = _shineAnimCtrl.value;

                                                        return Transform.scale(
                                                          scale: btnScale,
                                                          child: Container(
                                                            height: 50,
                                                            decoration: BoxDecoration(
                                                              borderRadius: BorderRadius.circular(14),
                                                              gradient: const LinearGradient(
                                                                colors: [Color(0xFF8B1A24), _maroon, _deepMaroon],
                                                                begin: Alignment.topLeft,
                                                                end: Alignment.bottomRight,
                                                              ),
                                                              border: Border.all(color: _gold.withValues(alpha: 0.5)),
                                                              boxShadow: [
                                                                BoxShadow(
                                                                  color: _maroon.withValues(alpha: 0.40),
                                                                  blurRadius: 14,
                                                                  offset: const Offset(0, 6),
                                                                ),
                                                              ],
                                                            ),
                                                            child: ClipRRect(
                                                              borderRadius: BorderRadius.circular(14),
                                                              child: Stack(
                                                                children: [
                                                                  if (_shineAnimCtrl.isAnimating)
                                                                    Positioned.fill(
                                                                      child: FractionalTranslation(
                                                                        translation: Offset(-1.5 + shineVal * 3.0, 0),
                                                                        child: Transform.rotate(
                                                                          angle: 0.35,
                                                                          child: Container(
                                                                            width: 50,
                                                                            decoration: BoxDecoration(
                                                                              gradient: LinearGradient(
                                                                                colors: [
                                                                                  Colors.white.withValues(alpha: 0),
                                                                                  Colors.white.withValues(alpha: 0.25),
                                                                                  Colors.white.withValues(alpha: 0),
                                                                                ],
                                                                              ),
                                                                            ),
                                                                          ),
                                                                        ),
                                                                      ),
                                                                    ),
                                                                  ElevatedButton(
                                                                    style: ElevatedButton.styleFrom(
                                                                      backgroundColor: Colors.transparent,
                                                                      shadowColor: Colors.transparent,
                                                                      foregroundColor: Colors.white,
                                                                      minimumSize: const Size(double.infinity, 50),
                                                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                                                    ),
                                                                    onPressed: _isLoading
                                                                        ? null
                                                                        : () {
                                                                            HapticFeedback.lightImpact();
                                                                            _login();
                                                                          },
                                                                    child: _isLoading
                                                                        ? const Row(
                                                                            mainAxisAlignment: MainAxisAlignment.center,
                                                                            children: [
                                                                              SizedBox(
                                                                                height: 18,
                                                                                width: 18,
                                                                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                                                              ),
                                                                              SizedBox(width: 8),
                                                                              Text(
                                                                                'Signing in...',
                                                                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
                                                                              ),
                                                                            ],
                                                                          )
                                                                        : Row(
                                                                            mainAxisAlignment: MainAxisAlignment.center,
                                                                            children: [
                                                                              const Icon(Icons.lock_open_rounded, color: _goldL, size: 19),
                                                                              const SizedBox(width: 8),
                                                                              Text(
                                                                                _role == 'Admin'
                                                                                    ? 'Login as Admin'
                                                                                    : 'Login',
                                                                                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: 0.3),
                                                                              ),
                                                                            ],
                                                                          ),
                                                                  ),
                                                                ],
                                                              ),
                                                            ),
                                                          ),
                                                        );
                                                      },
                                                    ),
                                                  ),

                                                  // OR Divider
                                                  const Padding(
                                                    padding: EdgeInsets.symmetric(vertical: 10),
                                                    child: Row(
                                                      children: [
                                                        Expanded(child: Divider(color: Color(0xFFE8DEDB), height: 1)),
                                                        Padding(
                                                          padding: EdgeInsets.symmetric(horizontal: 10),
                                                          child: Text('OR', style: TextStyle(fontSize: 10.5, color: _slate, fontWeight: FontWeight.bold)),
                                                        ),
                                                        Expanded(child: Divider(color: Color(0xFFE8DEDB), height: 1)),
                                                      ],
                                                    ),
                                                  ),

                                                  // Administrator Portal Switch Button
                                                  if (_role != 'Admin')
                                                    Container(
                                                      height: 44,
                                                      decoration: BoxDecoration(
                                                        color: Colors.white,
                                                        borderRadius: BorderRadius.circular(14),
                                                        border: Border.all(color: _gold.withValues(alpha: 0.7), width: 1.2),
                                                        boxShadow: const [
                                                          BoxShadow(color: Color(0x06000000), blurRadius: 4, offset: Offset(0, 2)),
                                                        ],
                                                      ),
                                                      child: OutlinedButton.icon(
                                                        style: OutlinedButton.styleFrom(
                                                          backgroundColor: Colors.transparent,
                                                          side: BorderSide.none,
                                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                                        ),
                                                        onPressed: () {
                                                          HapticFeedback.selectionClick();
                                                          setState(() => _role = 'Admin');
                                                          ScaffoldMessenger.of(context).showSnackBar(
                                                            const SnackBar(
                                                              content: Text('Admin Portal selected. Log in with Administrator credentials.'),
                                                              backgroundColor: _maroon,
                                                            ),
                                                          );
                                                        },
                                                        icon: const Icon(Icons.admin_panel_settings_outlined, color: _maroon, size: 18),
                                                        label: const Text(
                                                          'Administrator Portal Login',
                                                          style: TextStyle(color: _maroon, fontWeight: FontWeight.w800, fontSize: 13.5),
                                                        ),
                                                      ),
                                                    )
                                                  else
                                                    Container(
                                                      height: 44,
                                                      decoration: BoxDecoration(
                                                        color: Colors.white,
                                                        borderRadius: BorderRadius.circular(14),
                                                        border: Border.all(color: _maroon.withValues(alpha: 0.5), width: 1.2),
                                                      ),
                                                      child: OutlinedButton.icon(
                                                        style: OutlinedButton.styleFrom(
                                                          backgroundColor: Colors.transparent,
                                                          side: BorderSide.none,
                                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                                        ),
                                                        onPressed: () {
                                                          HapticFeedback.selectionClick();
                                                          setState(() => _role = 'User');
                                                        },
                                                        icon: const Icon(Icons.arrow_back_rounded, color: _maroon, size: 18),
                                                        label: const Text(
                                                          'Switch to Associate / Customer Login',
                                                          style: TextStyle(color: _maroon, fontWeight: FontWeight.w800, fontSize: 13.5),
                                                        ),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Security Badge
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.lock_outline_rounded, size: 12, color: Colors.white.withValues(alpha: 0.7)),
                              const SizedBox(width: 5),
                              Text(
                                'Secure login • 256-bit encrypted',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.7),
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),

                          // Footer Copyright Text
                          Text(
                            '© ${DateTime.now().year} Ādi Shakti Coloniser & Homebuilders.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.75),
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}



// ════════════════════════════════════════════════════════════════════
//  BACKGROUND PAINTERS AT END OF FILE
// ════════════════════════════════════════════════════════════════════

/// City / township skyline silhouette at the bottom with lit gold windows.
class _SkylinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(7);
    final base = size.height;
    _layer(canvas, size, rnd, base, 0.30, const Color(0xFF2E0606), 0.10);
    _houses(canvas, size, base);
  }

  void _layer(Canvas canvas, Size size, math.Random rnd, double base, double hFrac, Color color, double winA) {
    var x = -10.0;
    final paint = Paint()..color = color;
    final win = Paint()..color = _gold.withValues(alpha: 0.35);
    while (x < size.width) {
      final w = 26 + rnd.nextDouble() * 34;
      final h = size.height * (0.10 + rnd.nextDouble() * hFrac);
      final rect = Rect.fromLTWH(x, base - h, w, h);
      canvas.drawRect(rect, paint);
      for (var wy = rect.top + 8; wy < base - 14; wy += 12) {
        for (var wx = rect.left + 5; wx < rect.right - 6; wx += 9) {
          if (rnd.nextDouble() < 0.28) {
            canvas.drawRect(Rect.fromLTWH(wx, wy, 3.5, 5), win);
          }
        }
      }
      x += w + 2;
    }
  }

  void _houses(Canvas canvas, Size size, double base) {
    final paint = Paint()..color = const Color(0xFF1C0303);
    final win = Paint()..color = _goldL.withValues(alpha: 0.55);
    final hill = Path()
      ..moveTo(0, base - 26)
      ..quadraticBezierTo(size.width * 0.5, base - 60, size.width, base - 26)
      ..lineTo(size.width, base)
      ..lineTo(0, base)
      ..close();
    canvas.drawPath(hill, paint);
    final positions = [0.08, 0.27, 0.62, 0.84];
    for (final p in positions) {
      final cx = size.width * p;
      final y = base - 26 - 30 * math.sin(math.pi * p);
      final body = Rect.fromLTWH(cx - 18, y - 22, 36, 24);
      canvas.drawRect(body, paint);
      final roof = Path()
        ..moveTo(cx - 24, y - 20)
        ..lineTo(cx, y - 40)
        ..lineTo(cx + 24, y - 20)
        ..close();
      canvas.drawPath(roof, paint);
      canvas.drawRect(Rect.fromLTWH(cx - 10, y - 14, 6, 6), win);
      canvas.drawRect(Rect.fromLTWH(cx + 4, y - 14, 6, 6), win);
    }
    canvas.drawPath(
      Path()
        ..moveTo(0, base - 26)
        ..quadraticBezierTo(size.width * 0.5, base - 60, size.width, base - 26),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = LinearGradient(colors: [_gold.withValues(alpha: 0), _gold.withValues(alpha: 0.6), _gold.withValues(alpha: 0)])
            .createShader(Rect.fromLTWH(0, base - 70, size.width, 70)),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Floating gold sparkles.
class _SparklesPainter extends CustomPainter {
  final double t;
  _SparklesPainter({this.t = 0});
  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(3);
    for (var i = 0; i < 40; i++) {
      final phase = rnd.nextDouble() * 2 * math.pi;
      final dy = math.sin(t * 2 * math.pi + phase) * 8;
      final p = Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height * 0.75 + dy);
      final r = 0.6 + rnd.nextDouble() * 1.8;
      canvas.drawCircle(p, r * 2.5, Paint()..color = _gold.withValues(alpha: 0.06));
      canvas.drawCircle(p, r, Paint()..color = _goldL.withValues(alpha: 0.25 + rnd.nextDouble() * 0.45));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
