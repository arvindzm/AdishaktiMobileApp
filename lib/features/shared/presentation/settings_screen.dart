import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/storage/session_storage.dart';
import '../../employee/live_camera_dialog.dart';
import '../../admin/common/widgets/admin_drawer.dart' show showPremiumLogoutDialog;

// ─────────────── Brand colours ───────────────
const _maroon = Color(0xFF6B0F1A);
const _deep = Color(0xFF3A0A10);
const _gold = Color(0xFFC9A24A);
const _goldDark = Color(0xFF9C7A2E);
const _goldLight = Color(0xFFF3E3B5);
const _ink = Color(0xFF2B1D1F);
const _slate = Color(0xFF7D6E6A);
const _line = Color(0xFFE8E1DA);
const _cream = Color(0xFFFAF6F0);
const _green = Color(0xFF2F7D52);
const _red = Color(0xFFB4232C);

/// Account APIs for the logged-in user (Admin / Associate / Customer).
/// Tries the known routes one by one and NEVER reports a fake success.
class _AccountApi {
  static List<String> get _bases => kIsWeb
      ? const ['http://192.168.1.4:5001/api', 'http://10.0.2.2:5001/api']
      : const ['http://10.0.2.2:5001/api', 'http://192.168.1.4:5001/api'];
  static String? _base;

  static final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 5),
    receiveTimeout: const Duration(seconds: 20),
    sendTimeout: const Duration(seconds: 30),
  ));

  static String _msgOf(DioException e) {
    final d = e.response?.data;
    if (d is Map) {
      final m = (d['message'] ?? d['error'])?.toString();
      if (m != null && m.trim().isNotEmpty) return m;
    }
    final c = e.response?.statusCode;
    if (c == 401) return 'Session expired. Please login again.';
    if (c == 403) return 'You are not allowed to do this.';
    return 'Request failed ($c).';
  }

  /// Sends [data] to the first route that exists. 404/405 -> next route.
  /// Returns the server message. Throws with the server's own error message.
  static Future<String> _send(List<String> routes, Map<String, dynamic> data, {List<String> methods = const ['POST', 'PUT', 'PATCH']}) async {
    routes = routes.where((r) => !_missing.contains(r)).toList();
    if (routes.isEmpty) throw const _RouteMissing(); // no network call for routes the backend doesn't have
    final token = (await SessionStorage.getToken()) ?? '';
    final opts = Options(headers: {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token.isNotEmpty) 'Authorization': 'Bearer $token',
    });
    final bases = [if (_base != null) _base!, ..._bases.where((b) => b != _base)];
    var reached = false;
    for (final base in bases) {
      for (final r in routes) {
        for (final m in methods) {
          try {
            final res = await _dio.request('$base$r', data: data, options: opts.copyWith(method: m));
            _base = base;
            final d = res.data;
            if (d is Map && d['success'] == false) {
              throw Exception((d['message'] ?? 'Request failed').toString());
            }
            debugPrint('[ACCOUNT] $m $r OK');
            return d is Map ? (d['message'] ?? '').toString() : '';
          } on DioException catch (e) {
            if (e.response == null) break; // server not reachable on this base -> next base
            reached = true;
            _base = base;
            final c = e.response!.statusCode;
            if (c == 404 || c == 405) continue; // route / method not here -> try next
            throw Exception(_msgOf(e));
          }
        }
      }
      if (reached) break;
    }
    if (!reached) throw Exception('Server not reachable. Please check backend is running.');
    throw const _RouteMissing();
  }

  /// Routes checked on 17 Dec: the backend answers 404 (route not there), so they are skipped.
  static const _missing = {
    '/associates/change-password',
    '/customers/change-password',
    '/auth/change-password',
    '/users/change-password',
    '/auth/password',
    '/associates/profile/change-password',
    '/customers/profile/change-password',
    '/associates/profile-photo',
    '/customers/profile-photo',
    '/auth/profile-photo',
    '/users/profile-photo',
    '/auth/profile/photo',
  };

  static String _plural(String role) => role == 'customer' ? 'customers' : role == 'associate' ? 'associates' : 'admin';

  static Future<String> changePassword(String role, String userId, String oldP, String newP) => _send(
    [
      if (role == 'associate') '/associates/me/password', // real associate route (PUT), 18 Dec
      '/${_plural(role)}/change-password',
      '/auth/change-password',
      '/users/change-password',
      '/auth/password',
      '/${_plural(role)}/profile/change-password',
    ],
    {
      'loginId': userId,
      'userId': userId,
      'oldPassword': oldP,
      'currentPassword': oldP,
      'newPassword': newP,
      'confirmPassword': newP,
    },
    methods: const ['PUT', 'POST', 'PATCH'],
  );

  static Future<String> updatePhoto(String role, String userId, String photo) => _send(
    [
      '/${_plural(role)}/profile-photo',
      '/auth/profile-photo',
      '/users/profile-photo',
      '/${_plural(role)}/photo',
      '/auth/profile/photo',
    ],
    {'userId': userId, 'loginId': userId, 'photo': photo, 'profilePhoto': photo, 'profilePicture': photo},
  );
}

class _RouteMissing implements Exception {
  const _RouteMissing();
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  bool _hideCurrent = true;
  bool _hideNew = true;
  bool _hideConfirm = true;
  bool _savingPassword = false;
  bool _savingPhoto = false;

  String _tab = 'All'; // All / Photo / Password

  Map<String, String> _me = const {};
  String _photo = ''; // saved photo
  String? _pending; // picked but not saved yet

  @override
  void initState() {
    super.initState();
    _loadIdentity();
  }

  Future<void> _loadIdentity() async {
    final r = await Future.wait([
      SessionStorage.getUserName(),
      SessionStorage.getUserEmail(),
      SessionStorage.getUserCode(),
      SessionStorage.getUserId(),
      SessionStorage.getRole(),
      SessionStorage.getUserPhoto(),
    ]);
    if (!mounted) return;
    String v(int i) => (r[i] ?? '').trim();
    setState(() {
      _me = {'name': v(0), 'email': v(1), 'code': v(2), 'userId': v(3), 'role': v(4).toLowerCase()};
      _photo = v(5);
    });
  }

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  // ───────────────────────── helpers ─────────────────────────
  String get _role => _me['role'] ?? '';
  String get _userId => _me['userId'] ?? '';
  String get _name {
    final n = _me['name'] ?? '';
    if (n.isNotEmpty) return n;
    return _userId.isNotEmpty ? _userId : 'Account User';
  }

  String get _roleLabel => _role == 'admin'
      ? 'ADMINISTRATOR'
      : _role.isEmpty
      ? 'USER'
      : _role.toUpperCase();

  void _toast(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: error ? _red : const Color(0xFF2F7D52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ));
  }

  String _err(Object e) => e.toString().replaceFirst('Exception: ', '');

  Future<void> _back() async {
    if (context.canPop()) {
      context.pop();
      return;
    }
    final role = (await SessionStorage.getRole() ?? '').trim().toLowerCase();
    if (!mounted) return;
    context.go(role == 'customer'
        ? '/customer'
        : role == 'associate'
        ? '/associate'
        : '/admin');
  }

  // ───────────────────────── photo ─────────────────────────
  Future<void> _pick(ImageSource source) async {
    try {
      // Camera → LIVE camera (web: live preview in app, phone: camera app)
      final XFile? x = source == ImageSource.camera
          ? await takeLivePhotoXFile(context, front: true, title: 'Take Profile Photo', maxWidth: 500, imageQuality: 70)
          : await ImagePicker().pickImage(source: source, maxWidth: 500, maxHeight: 500, imageQuality: 70);
      if (x == null) return;
      final bytes = await x.readAsBytes();
      if (bytes.length > 2 * 1024 * 1024) {
        return _toast('Photo is too large. Please choose a smaller photo.', error: true);
      }
      final mime = x.name.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg';
      setState(() => _pending = 'data:$mime;base64,${base64Encode(bytes)}');
    } catch (e) {
      _toast('Could not open photo: ${_err(e)}', error: true);
    }
  }

  void _choosePhoto() {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 42, height: 4, decoration: BoxDecoration(color: _line, borderRadius: BorderRadius.circular(4))),
            const SizedBox(height: 14),
            const Text('Update Profile Photo', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: _ink)),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(child: _sourceTile(Icons.photo_library_rounded, 'Gallery', () {
                Navigator.pop(ctx);
                _pick(ImageSource.gallery);
              })),
              const SizedBox(width: 12),
              Expanded(child: _sourceTile(Icons.photo_camera_rounded, 'Live Camera', () {
                Navigator.pop(ctx);
                _pick(ImageSource.camera);
              })),
              if (_photo.isNotEmpty) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: _sourceTile(Icons.delete_outline_rounded, 'Remove', () {
                    Navigator.pop(ctx);
                    _removePhoto();
                  }, color: _red),
                ),
              ],
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _sourceTile(IconData icon, String label, VoidCallback onTap, {Color color = _maroon}) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(18),
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: color == _maroon ? const LinearGradient(colors: [_maroon, _deep]) : null,
            color: color == _maroon ? null : color.withValues(alpha: 0.12),
          ),
          child: Icon(icon, color: color == _maroon ? _goldLight : color, size: 22),
        ),
        const SizedBox(height: 8),
        Text(label, style: TextStyle(fontWeight: FontWeight.w800, color: color, fontSize: 13)),
      ]),
    ),
  );

  Future<void> _savePhoto() async {
    final p = _pending;
    if (p == null || _savingPhoto) return;
    setState(() => _savingPhoto = true);
    try {
      // Always kept on this device (shown in Settings)
      await SessionStorage.saveUserPhoto(p);
      String msg;
      try {
        final m = await _AccountApi.updatePhoto(_role, _userId, p);
        msg = m.isNotEmpty ? m : 'Profile photo updated successfully!';
      } on _RouteMissing {
        msg = 'Photo saved on this device. (Photo API not found on server yet)';
      }
      if (!mounted) return;
      setState(() {
        _photo = p;
        _pending = null;
      });
      _toast(msg);
    } catch (e) {
      _toast(_err(e), error: true);
    } finally {
      if (mounted) setState(() => _savingPhoto = false);
    }
  }

  Future<void> _removePhoto() async {
    await SessionStorage.saveUserPhoto('');
    if (!mounted) return;
    setState(() {
      _photo = '';
      _pending = null;
    });
    _toast('Profile photo removed');
  }

  // ───────────────────────── password ─────────────────────────
  int get _strength {
    final p = _newCtrl.text;
    var s = 0;
    if (p.length >= 8) s++;
    if (RegExp(r'[A-Z]').hasMatch(p) && RegExp(r'[a-z]').hasMatch(p)) s++;
    if (RegExp(r'\d').hasMatch(p)) s++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(p)) s++;
    return s;
  }

  Future<void> _changePassword() async {
    if (_savingPassword) return;
    final oldP = _currentCtrl.text;
    final newP = _newCtrl.text;
    final conf = _confirmCtrl.text;
    String? err;
    if (oldP.isEmpty) err = 'Please enter your current password';
    if (newP.length < 8) err ??= 'New password must be at least 8 characters';
    if (newP != conf) err ??= 'New password and confirm password do not match';
    if (oldP.isNotEmpty && oldP == newP) err ??= 'New password must be different from the current password';
    if (err != null) return _toast(err, error: true);

    setState(() => _savingPassword = true);
    try {
      final m = await _AccountApi.changePassword(_role, _userId, oldP, newP);
      _currentCtrl.clear();
      _newCtrl.clear();
      _confirmCtrl.clear();
      if (!mounted) return;
      setState(() {});
      await _passwordDoneDialog(m.isNotEmpty ? m : 'Password changed successfully!');
    } on _RouteMissing {
      _toast('Change Password API not found on the server. Please contact admin.', error: true);
    } catch (e) {
      _toast(_err(e), error: true);
    } finally {
      if (mounted) setState(() => _savingPassword = false);
    }
  }

  Future<void> _passwordDoneDialog(String msg) => showDialog<void>(
    context: context,
    builder: (d) => AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      contentPadding: const EdgeInsets.fromLTRB(24, 26, 24, 8),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(shape: BoxShape.circle, color: _green.withValues(alpha: 0.12)),
          child: const Icon(Icons.verified_user_rounded, color: _green, size: 32),
        ),
        const SizedBox(height: 14),
        const Text('Password Updated', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: _ink)),
        const SizedBox(height: 6),
        Text('$msg\nUse your new password next time you login.',
            textAlign: TextAlign.center, style: const TextStyle(color: _slate, fontSize: 13, height: 1.4)),
      ]),
      actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      actions: [
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: _maroon,
            minimumSize: const Size.fromHeight(46),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          onPressed: () => Navigator.pop(d),
          child: const Text('Done', style: TextStyle(fontWeight: FontWeight.w800)),
        ),
      ],
    ),
  );

  Future<void> _logout() async {
    final ok = await showPremiumLogoutDialog(context);
    if (!ok || !mounted) return;
    final router = GoRouter.of(context);
    await SessionStorage.clear();
    router.go('/');
  }

  // ═════════════════════════ UI ═════════════════════════
  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop) await _back();
      },
      child: Scaffold(
        backgroundColor: _cream,
        appBar: AppBar(
          backgroundColor: _cream,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          titleSpacing: 4,
          leading: Padding(
            padding: const EdgeInsets.only(left: 12, top: 8, bottom: 8),
            child: Material(
              color: Colors.white,
              shape: CircleBorder(side: BorderSide(color: _gold.withValues(alpha: 0.4))),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: _back,
                child: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: _maroon),
              ),
            ),
          ),
          title: const Row(children: [
            Icon(Icons.manage_accounts_rounded, color: _goldDark, size: 22),
            SizedBox(width: 8),
            Text('Account Settings', style: TextStyle(color: _ink, fontWeight: FontWeight.w900, fontSize: 19)),
          ]),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
            children: [
              _header(),
              const SizedBox(height: 16),
              _tabs(),
              const SizedBox(height: 16),
              if (_tab != 'Password') ...[_photoCard(), const SizedBox(height: 16)],
              if (_tab != 'Photo') ...[_passwordCard(), const SizedBox(height: 16)],
              if (_tab == 'All') _securityCard(),
            ],
          ),
        ),
      ),
    );
  }

  // ── avatar ──
  Widget _avatarImage(String photo, double size) {
    if (photo.startsWith('data:image')) {
      try {
        return Image.memory(base64Decode(photo.split(',').last),
            width: size, height: size, fit: BoxFit.cover, gaplessPlayback: true);
      } catch (_) {}
    } else if (photo.startsWith('http')) {
      return Image.network(photo, width: size, height: size, fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _initials(size));
    }
    return _initials(size);
  }

  Widget _initials(double size) {
    final t = _name
        .split(RegExp(r'[\s@._]+'))
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFFF7EBC8), _gold, _goldDark])),
      child: Text(t.isEmpty ? '?' : t, style: TextStyle(color: _deep, fontWeight: FontWeight.w900, fontSize: size * 0.34)),
    );
  }

  Widget _ringAvatar(String photo, double size, {bool camera = false}) => Stack(clipBehavior: Clip.none, children: [
    Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const SweepGradient(colors: [_gold, _goldLight, _gold, Color(0xFF9C7A2E), _gold]),
        boxShadow: [BoxShadow(color: _gold.withValues(alpha: 0.45), blurRadius: 16)],
      ),
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
        child: ClipOval(child: _avatarImage(photo, size)),
      ),
    ),
    if (camera)
      Positioned(
        right: -2,
        bottom: -2,
        child: GestureDetector(
          onTap: () => _pick(ImageSource.camera),
          child: Container(
            width: size * 0.32,
            height: size * 0.32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(colors: [_maroon, _deep]),
              border: Border.all(color: Colors.white, width: 2.5),
              boxShadow: [BoxShadow(color: _maroon.withValues(alpha: 0.4), blurRadius: 8)],
            ),
            child: Icon(Icons.photo_camera_rounded, color: _goldLight, size: size * 0.15),
          ),
        ),
      ),
  ]);

  // ── header ──
  Widget _header() {
    final email = _me['email'] ?? '';
    final code = (_me['code'] ?? '').isNotEmpty ? _me['code']! : _userId;
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF8B1A2B), _maroon, _deep],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: _gold.withValues(alpha: 0.4)),
        boxShadow: [BoxShadow(color: _maroon.withValues(alpha: 0.3), blurRadius: 22, offset: const Offset(0, 10))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(children: [
        Positioned(right: -40, top: -50, child: _ring(160, 0.18)),
        Positioned(right: 40, bottom: -70, child: _ring(120, 0.10)),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
          child: Column(children: [
            Row(children: [
              _ringAvatar(_photo, 66, camera: true),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900)),
                  if (email.isNotEmpty && email != _name) ...[
                    const SizedBox(height: 3),
                    Row(children: [
                      Icon(Icons.alternate_email_rounded, size: 13, color: Colors.white.withValues(alpha: 0.7)),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12.5, fontWeight: FontWeight.w600)),
                      ),
                    ]),
                  ],
                  const SizedBox(height: 8),
                  Wrap(spacing: 6, runSpacing: 6, children: [
                    _chip(Icons.verified_rounded, _roleLabel, gold: true),
                    if (code.isNotEmpty) _chip(Icons.badge_outlined, 'ID: $code'),
                  ]),
                ]),
              ),
            ]),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
              ),
              child: Row(children: [
                const Icon(Icons.shield_moon_outlined, color: _goldLight, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('Keep your photo & password up to date',
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 12, fontWeight: FontWeight.w600)),
                ),
                const Icon(Icons.lock_rounded, color: _goldLight, size: 16),
              ]),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _ring(double size, double alpha) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _gold.withValues(alpha: alpha), width: 1.4)),
  );

  Widget _chip(IconData icon, String text, {bool gold = false}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    decoration: BoxDecoration(
      gradient: gold ? const LinearGradient(colors: [_goldLight, _gold]) : null,
      color: gold ? null : Colors.white.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(20),
      border: gold ? null : Border.all(color: Colors.white.withValues(alpha: 0.2)),
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 12, color: gold ? _deep : Colors.white),
      const SizedBox(width: 4),
      Text(text,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w900,
            color: gold ? _deep : Colors.white,
            letterSpacing: 0.4,
          )),
    ]),
  );

  // ── tabs ──
  Widget _tabs() {
    const tabs = [
      ('All', Icons.tune_rounded, 'All'),
      ('Photo', Icons.add_a_photo_outlined, 'Photo'),
      ('Password', Icons.lock_reset_rounded, 'Password'),
    ];
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _gold.withValues(alpha: 0.3)),
        boxShadow: [BoxShadow(color: _deep.withValues(alpha: 0.05), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Row(children: [
        for (final t in tabs)
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _tab = t.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: const EdgeInsets.symmetric(vertical: 11),
                decoration: BoxDecoration(
                  gradient: _tab == t.$1 ? const LinearGradient(colors: [_maroon, _deep]) : null,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: _tab == t.$1
                      ? [BoxShadow(color: _maroon.withValues(alpha: 0.35), blurRadius: 10, offset: const Offset(0, 4))]
                      : null,
                ),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(t.$2, size: 17, color: _tab == t.$1 ? _goldLight : _maroon),
                  const SizedBox(width: 6),
                  Text(t.$3,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        color: _tab == t.$1 ? Colors.white : _ink,
                      )),
                ]),
              ),
            ),
          ),
      ]),
    );
  }

  // ── card shell ──
  Widget _card({required IconData icon, required String title, required String subtitle, required List<Widget> children}) =>
      Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: _gold.withValues(alpha: 0.25)),
          boxShadow: [BoxShadow(color: _deep.withValues(alpha: 0.05), blurRadius: 16, offset: const Offset(0, 6))],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [Color(0xFFFBEFEF), Colors.white]),
              border: Border(bottom: BorderSide(color: Color(0xFFF3ECE6))),
            ),
            child: Row(children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [_maroon, _deep]),
                  borderRadius: BorderRadius.circular(13),
                  boxShadow: [BoxShadow(color: _maroon.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 3))],
                ),
                child: Icon(icon, color: _goldLight, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900, color: _ink)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: const TextStyle(fontSize: 12, color: _slate, fontWeight: FontWeight.w600)),
                ]),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
          ),
        ]),
      );

  Widget _gradientButton(String label, IconData icon, VoidCallback? onTap, {bool busy = false}) => SizedBox(
    height: 52,
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: onTap == null ? [const Color(0xFFB9A7A9), const Color(0xFF9C8B8D)] : [_maroon, _deep]),
        borderRadius: BorderRadius.circular(16),
        boxShadow: onTap == null
            ? null
            : [BoxShadow(color: _maroon.withValues(alpha: 0.35), blurRadius: 14, offset: const Offset(0, 6))],
      ),
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        onPressed: busy ? null : onTap,
        icon: busy
            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
            : Icon(icon, color: _goldLight, size: 20),
        label: Text(busy ? 'Please wait...' : label,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15)),
      ),
    ),
  );

  // ── photo card ──
  Widget _photoCard() {
    final showing = _pending ?? _photo;
    return _card(
      icon: Icons.add_a_photo_rounded,
      title: 'Profile Photo',
      subtitle: 'JPG / PNG • square photo looks best',
      children: [
        Center(
          child: GestureDetector(
            onTap: _choosePhoto,
            child: _ringAvatar(showing, 120, camera: true),
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: _pending != null
                ? _statusPill(Icons.fiber_new_rounded, 'New photo selected – tap Save', _goldDark)
                : _photo.isNotEmpty
                ? _statusPill(Icons.check_circle_rounded, 'Photo is set', _green)
                : _statusPill(Icons.info_outline_rounded, 'No photo yet – showing initials', _slate),
          ),
        ),
        const SizedBox(height: 16),
        if (_pending == null)
          Row(children: [
            Expanded(child: _gradientButton('Take Photo', Icons.photo_camera_rounded, () => _pick(ImageSource.camera))),
            const SizedBox(width: 10),
            Expanded(
              child: SizedBox(
                height: 52,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _maroon,
                    side: BorderSide(color: _maroon.withValues(alpha: 0.4)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: () => _pick(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_rounded),
                  label: const Text('Gallery', style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
            ),
            if (_photo.isNotEmpty) ...[
              const SizedBox(width: 10),
              SizedBox(
                height: 52,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _red,
                    side: BorderSide(color: _red.withValues(alpha: 0.4)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: _removePhoto,
                  child: const Icon(Icons.delete_outline_rounded),
                ),
              ),
            ],
          ])
        else
          Row(children: [
            Expanded(
              child: SizedBox(
                height: 52,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _ink,
                    side: const BorderSide(color: _line),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: _savingPhoto ? null : () => setState(() => _pending = null),
                  child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(flex: 2, child: _gradientButton('Save Photo', Icons.cloud_upload_rounded, _savePhoto, busy: _savingPhoto)),
          ]),
      ],
    );
  }

  Widget _statusPill(IconData icon, String text, Color color) => Container(
    key: ValueKey(text),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 14, color: color),
      const SizedBox(width: 5),
      Text(text, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: color)),
    ]),
  );

  // ── password card ──
  Widget _passwordCard() {
    final s = _strength;
    final p = _newCtrl.text;
    final labels = ['Too weak', 'Weak', 'Fair', 'Good', 'Strong'];
    final colors = [_red, _red, const Color(0xFFB7832F), const Color(0xFF2F7D52), _green];
    final match = _confirmCtrl.text.isNotEmpty && _confirmCtrl.text == p;
    final mismatch = _confirmCtrl.text.isNotEmpty && _confirmCtrl.text != p;
    final ready = _currentCtrl.text.isNotEmpty && p.length >= 8 && match;

    return _card(
      icon: Icons.lock_reset_rounded,
      title: 'Change Password',
      subtitle: 'Use a strong password you do not use elsewhere',
      children: [
        _passField(_currentCtrl, 'Current Password', Icons.lock_outline_rounded, _hideCurrent,
                () => setState(() => _hideCurrent = !_hideCurrent)),
        const SizedBox(height: 12),
        _passField(_newCtrl, 'New Password', Icons.key_rounded, _hideNew, () => setState(() => _hideNew = !_hideNew)),
        if (p.isNotEmpty) ...[
          const SizedBox(height: 10),
          Row(children: [
            for (var i = 0; i < 4; i++)
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 6,
                  margin: EdgeInsets.only(right: i < 3 ? 5 : 0),
                  decoration: BoxDecoration(
                    color: i < s ? colors[s] : const Color(0xFFEDE7E1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
            const SizedBox(width: 10),
            Text(labels[s], style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: colors[s])),
          ]),
          const SizedBox(height: 10),
          Wrap(spacing: 6, runSpacing: 6, children: [
            _rule('8+ characters', p.length >= 8),
            _rule('A–Z & a–z', RegExp(r'[A-Z]').hasMatch(p) && RegExp(r'[a-z]').hasMatch(p)),
            _rule('Number', RegExp(r'\d').hasMatch(p)),
            _rule('Symbol', RegExp(r'[^A-Za-z0-9]').hasMatch(p)),
          ]),
        ],
        const SizedBox(height: 12),
        _passField(_confirmCtrl, 'Confirm New Password', Icons.verified_user_outlined, _hideConfirm,
                () => setState(() => _hideConfirm = !_hideConfirm),
            suffixState: match ? true : (mismatch ? false : null)),
        if (mismatch)
          const Padding(
            padding: EdgeInsets.only(top: 6, left: 4),
            child: Text('Passwords do not match', style: TextStyle(color: _red, fontSize: 11.5, fontWeight: FontWeight.w700)),
          ),
        const SizedBox(height: 18),
        _gradientButton('Update Password', Icons.shield_rounded, ready ? _changePassword : null, busy: _savingPassword),
      ],
    );
  }

  Widget _rule(String text, bool ok) => AnimatedContainer(
    duration: const Duration(milliseconds: 200),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: ok ? _green.withValues(alpha: 0.1) : const Color(0xFFF5F1EE),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(ok ? Icons.check_circle_rounded : Icons.circle_outlined, size: 13, color: ok ? _green : _slate),
      const SizedBox(width: 4),
      Text(text, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: ok ? _green : _slate)),
    ]),
  );

  Widget _passField(TextEditingController c, String label, IconData icon, bool hidden, VoidCallback toggle, {bool? suffixState}) =>
      TextField(
        controller: c,
        obscureText: hidden,
        onChanged: (_) => setState(() {}),
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _ink),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: _slate, fontWeight: FontWeight.w700),
          floatingLabelStyle: const TextStyle(color: _maroon, fontWeight: FontWeight.w800),
          prefixIcon: Icon(icon, color: _maroon, size: 20),
          suffixIcon: Row(mainAxisSize: MainAxisSize.min, children: [
            if (suffixState != null)
              Icon(suffixState ? Icons.check_circle_rounded : Icons.cancel_rounded, color: suffixState ? _green : _red, size: 20),
            IconButton(
              icon: Icon(hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: _slate, size: 20),
              onPressed: toggle,
            ),
          ]),
          filled: true,
          fillColor: const Color(0xFFFBF8F5),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: _line)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: _line)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: _maroon, width: 1.4)),
        ),
      );

  // ── security / logout ──
  Widget _securityCard() => _card(
    icon: Icons.security_rounded,
    title: 'Security',
    subtitle: 'Session on this device',
    children: [
      _infoRow(Icons.person_pin_rounded, 'Login ID', _userId.isEmpty ? '—' : _userId),
      const SizedBox(height: 8),
      _infoRow(Icons.workspace_premium_rounded, 'Account Type', _roleLabel),
      const SizedBox(height: 16),
      SizedBox(
        height: 50,
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: _red,
            backgroundColor: _red.withValues(alpha: 0.05),
            side: BorderSide(color: _red.withValues(alpha: 0.35)),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          onPressed: _logout,
          icon: const Icon(Icons.logout_rounded, size: 19),
          label: const Text('Logout from this device', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5)),
        ),
      ),
    ],
  );

  Widget _infoRow(IconData icon, String label, String value) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
    decoration: BoxDecoration(color: const Color(0xFFFBF8F5), borderRadius: BorderRadius.circular(14)),
    child: Row(children: [
      Icon(icon, size: 18, color: _goldDark),
      const SizedBox(width: 10),
      Text(label, style: const TextStyle(color: _slate, fontWeight: FontWeight.w700, fontSize: 12.5)),
      const SizedBox(width: 10),
      Expanded(
        child: Text(value,
            maxLines: 1,
            textAlign: TextAlign.right,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: _ink, fontWeight: FontWeight.w900, fontSize: 13)),
      ),
    ]),
  );
}
