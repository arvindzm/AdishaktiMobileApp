import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_assets.dart';
import '../../../../core/storage/session_storage.dart';
import '../../../../admin_permissions_models/permissions_model.dart';
import '../../../../admin_permissions_services/permissions_service.dart';
import '../../../shared/presentation/notifications_screen.dart';
import '../../../associate/profile/services/associate_kyc_service.dart';

// ════════════════════════════════════════════════════════════════════
//  PREMIUM ADMIN DRAWER (side bar)
// ════════════════════════════════════════════════════════════════════

class PremiumDrawerItem {
  final IconData icon;
  final String title;
  final String path;
  const PremiumDrawerItem({required this.icon, required this.title, required this.path});
}

class PremiumDrawerGroup {
  final IconData icon;
  final String title;
  final List<PremiumDrawerItem> items;
  const PremiumDrawerGroup({required this.icon, required this.title, required this.items});
}

const List<PremiumDrawerGroup> _adminMenu = [
  PremiumDrawerGroup(icon: Icons.work_outline_rounded, title: 'HR Management', items: [
    PremiumDrawerItem(icon: Icons.space_dashboard_outlined, title: 'HRMS Dashboard', path: '/admin/hrms'),
    PremiumDrawerItem(icon: Icons.badge_outlined, title: 'Employees', path: '/admin/hrms/employees'),
    PremiumDrawerItem(icon: Icons.apartment_outlined, title: 'Departments', path: '/admin/hrms/departments'),
    PremiumDrawerItem(icon: Icons.how_to_reg_outlined, title: 'Attendance', path: '/admin/hrms/attendance'),
    PremiumDrawerItem(icon: Icons.event_busy_outlined, title: 'Leaves', path: '/admin/hrms/leaves'),
    PremiumDrawerItem(icon: Icons.celebration_outlined, title: 'Holidays', path: '/admin/hrms/holidays'),
    PremiumDrawerItem(icon: Icons.more_time_outlined, title: 'Overtime', path: '/admin/hrms/overtime'),
    PremiumDrawerItem(icon: Icons.account_balance_wallet_outlined, title: 'Salary Structures', path: '/admin/hrms/salary-structures'),
    PremiumDrawerItem(icon: Icons.payments_outlined, title: 'Monthly Payroll', path: '/admin/hrms/payroll'),
    PremiumDrawerItem(icon: Icons.receipt_long_outlined, title: 'Payslips', path: '/admin/hrms/payslips'),
    PremiumDrawerItem(icon: Icons.history_outlined, title: 'Payroll History', path: '/admin/hrms/payroll-history'),
  ]),
  PremiumDrawerGroup(icon: Icons.store_outlined, title: 'Masters', items: [
    PremiumDrawerItem(icon: Icons.domain, title: 'Project Masters', path: '/admin/masters?step=0'),
    PremiumDrawerItem(icon: Icons.map_outlined, title: 'Sector Master', path: '/admin/masters?step=1'),
    PremiumDrawerItem(icon: Icons.grid_on, title: 'Block Master', path: '/admin/masters?step=2'),
    PremiumDrawerItem(icon: Icons.aspect_ratio, title: 'Plot Size Master', path: '/admin/masters?step=3'),
    PremiumDrawerItem(icon: Icons.grade_outlined, title: 'PLC Master', path: '/admin/masters?step=4'),
    PremiumDrawerItem(icon: Icons.home_work_outlined, title: 'Plot Master', path: '/admin/masters?step=5'),
    PremiumDrawerItem(icon: Icons.map_rounded, title: 'Plot Detail', path: '/admin/masters/plot-detail'),
    PremiumDrawerItem(icon: Icons.account_balance, title: 'Add Bank', path: '/admin/masters?step=6'),
    PremiumDrawerItem(icon: Icons.percent_rounded, title: 'Set Charges', path: '/admin/masters?step=7'),
  ]),
  PremiumDrawerGroup(icon: Icons.admin_panel_settings_outlined, title: 'Permission', items: [
    PremiumDrawerItem(icon: Icons.person_add_outlined, title: 'Add Users', path: '/admin/permissions?tab=0'),
    PremiumDrawerItem(icon: Icons.format_list_bulleted, title: 'User List', path: '/admin/permissions?tab=1'),
    PremiumDrawerItem(icon: Icons.security_outlined, title: 'Set Permission', path: '/admin/permissions?tab=2'),
  ]),
  PremiumDrawerGroup(icon: Icons.groups_outlined, title: 'Team', items: [
    PremiumDrawerItem(icon: Icons.account_tree_outlined, title: 'Tree', path: '/admin/team/tree'),
    PremiumDrawerItem(icon: Icons.person_outline, title: 'Direct', path: '/admin/team/direct'),
    PremiumDrawerItem(icon: Icons.alt_route_outlined, title: 'Downline', path: '/admin/team/downline'),
  ]),
  PremiumDrawerGroup(icon: Icons.badge_outlined, title: 'Associate', items: [
    PremiumDrawerItem(icon: Icons.app_registration, title: 'Level Registration', path: '/admin/associate/level-registration'),
    PremiumDrawerItem(icon: Icons.recent_actors_outlined, title: 'Level Associate List', path: '/admin/associate/level-associate-list'),
    PremiumDrawerItem(icon: Icons.person_add_alt_1_outlined, title: 'Direct Registration', path: '/admin/associate/direct-registration'),
    PremiumDrawerItem(icon: Icons.format_list_numbered, title: 'Direct Associate List', path: '/admin/associate/direct-associate-list'),
  ]),
  PremiumDrawerGroup(icon: Icons.people_outline_rounded, title: 'Customer', items: [
    PremiumDrawerItem(icon: Icons.person_add_outlined, title: 'Registration', path: '/admin/customer/registration'),
    PremiumDrawerItem(icon: Icons.format_list_bulleted, title: 'List', path: '/admin/customers'),
  ]),
  PremiumDrawerGroup(icon: Icons.location_city_outlined, title: 'Plot', items: [
    PremiumDrawerItem(icon: Icons.book_online_outlined, title: 'Booking', path: '/admin/plot/booking'),
    PremiumDrawerItem(icon: Icons.format_list_bulleted, title: 'List', path: '/admin/plot/booking-list'),
    PremiumDrawerItem(icon: Icons.payments_outlined, title: 'Pay Plot Amount', path: '/admin/plot/pay-amount'),
    PremiumDrawerItem(icon: Icons.price_check_outlined, title: 'Pay EMI', path: '/admin/plot/pay-emi'),
    PremiumDrawerItem(icon: Icons.cancel_outlined, title: 'Cancel Plot', path: '/admin/plot/cancel'),
    PremiumDrawerItem(icon: Icons.event_busy_outlined, title: 'Cancel Plot List', path: '/admin/plot/cancel-list'),
    PremiumDrawerItem(icon: Icons.front_hand_outlined, title: 'Hold Plot', path: '/admin/plot/hold'),
    PremiumDrawerItem(icon: Icons.list_alt, title: 'Plot Hold List', path: '/admin/plot/hold-list'),
    PremiumDrawerItem(icon: Icons.draw_outlined, title: 'Plot Registry', path: '/admin/plot/registry'),
    PremiumDrawerItem(icon: Icons.description_outlined, title: 'Plot Registry List', path: '/admin/plot/registry-list'),
    PremiumDrawerItem(icon: Icons.receipt_outlined, title: 'Print Receipt', path: '/admin/plot/print-receipt'),
    PremiumDrawerItem(icon: Icons.grid_view_outlined, title: 'Plot Status', path: '/admin/plot/status'),
  ]),
  PremiumDrawerGroup(icon: Icons.account_balance_wallet_outlined, title: 'Accounts', items: [
    PremiumDrawerItem(icon: Icons.rule_folder_outlined, title: 'Approve Payment', path: '/admin/accounts/approve-payment'),
    PremiumDrawerItem(icon: Icons.payments_outlined, title: 'Pay Payout', path: '/admin/accounts/pay-payout'),
    PremiumDrawerItem(icon: Icons.account_balance_outlined, title: 'Trial Balance', path: '/admin/accounts/trial-balance'),
    PremiumDrawerItem(icon: Icons.payment_outlined, title: 'Advance Payment', path: '/admin/accounts/advance-payment'),
    PremiumDrawerItem(icon: Icons.format_list_bulleted_outlined, title: 'Advance Payment List', path: '/admin/accounts/advance-payment-list'),
    PremiumDrawerItem(icon: Icons.book_outlined, title: 'Day Book', path: '/admin/accounts/day-book'),
    PremiumDrawerItem(icon: Icons.receipt_long_outlined, title: 'Expense Entry', path: '/admin/accounts/expense-entry'),
    PremiumDrawerItem(icon: Icons.add_card_outlined, title: 'Credit Other Income', path: '/admin/accounts/credit-other-income'),
    PremiumDrawerItem(icon: Icons.balance_outlined, title: 'Balance Sheet', path: '/admin/accounts/balance-sheet'),
  ]),
  PremiumDrawerGroup(icon: Icons.bar_chart_rounded, title: 'Reports', items: [
    PremiumDrawerItem(icon: Icons.summarize_outlined, title: 'Payout Report', path: '/admin/reports/payout'),
    PremiumDrawerItem(icon: Icons.handshake_outlined, title: 'Direct Payout Report', path: '/admin/reports/direct-payout'),
    PremiumDrawerItem(icon: Icons.calendar_month_outlined, title: 'Monthly Payout Report', path: '/admin/reports/monthly-payout'),
    PremiumDrawerItem(icon: Icons.emoji_events_outlined, title: 'Associate Performance', path: '/admin/reports/club-income'),
    PremiumDrawerItem(icon: Icons.collections_bookmark_outlined, title: 'Payment Collection Report', path: '/admin/reports/collection'),
    PremiumDrawerItem(icon: Icons.event_repeat_outlined, title: 'Due Installment Statement', path: '/admin/reports/due-installment'),
    PremiumDrawerItem(icon: Icons.money_off_outlined, title: 'Bounced Cheque Records', path: '/admin/reports/cheque-bounce'),
    PremiumDrawerItem(icon: Icons.account_balance_outlined, title: 'Bank Statement', path: '/admin/reports/bank-transactions'),
    PremiumDrawerItem(icon: Icons.groups_outlined, title: 'Self & Team Business', path: '/admin/reports/self-team-business'),
    PremiumDrawerItem(icon: Icons.pie_chart_outline, title: 'Project Plot Summary', path: '/admin/reports/plot-count'),
  ]),
  PremiumDrawerGroup(icon: Icons.menu_book_outlined, title: 'Ledger', items: [
    PremiumDrawerItem(icon: Icons.badge_outlined, title: 'Associate Ledger', path: '/admin/ledger/associate'),
    PremiumDrawerItem(icon: Icons.work_outline, title: 'Employee Ledger', path: '/admin/ledger/employee'),
    PremiumDrawerItem(icon: Icons.people_outline, title: 'Customer Ledger', path: '/admin/ledger/customer'),
  ]),
  PremiumDrawerGroup(icon: Icons.settings_outlined, title: 'Settings', items: [
    PremiumDrawerItem(icon: Icons.manage_accounts_outlined, title: 'Account Settings', path: '/settings'),
  ]),
];

/// Name / ID / email shown in the drawer header.
class DrawerIdentity {
  final String name;
  final String id;
  final String email;
  const DrawerIdentity({this.name = '', this.id = '', this.email = ''});
}

/// Initials for the round avatar (top-right): always from the person's NAME
/// (e.g. "Rajiv Admin" -> "RA"). Never digits from the login ID.
Future<String> sessionInitials({String fallback = 'AD'}) async {
  var name = ((await SessionStorage.getUserName()) ?? '').trim();
  if (name.isEmpty && await AdminSidebarAccess.isEmployee()) {
    final u = AdminSidebarAccess.me ?? await AdminSidebarAccess.savedUser();
    name = (u?.fullName ?? '').trim();
  }
  return initialsOf(name, fallback: fallback);
}

/// Round avatar content: the logged-in user's photo (associate KYC photo) or [fallback] (initials).
/// The photo is loaded once per user; a broken / missing image shows [fallback].
class SessionAvatar extends StatelessWidget {
  const SessionAvatar({super.key, required this.size, required this.fallback});

  final double size;
  final Widget fallback;

  static final Set<String> _asked = {};

  static Future<String> _key() async {
    final id = ((await SessionStorage.getUserId()) ?? '').trim().toUpperCase();
    final role = ((await SessionStorage.getRole()) ?? '').trim().toLowerCase();
    if (id.isNotEmpty && role.contains('associate') && !AssociateKycService.photos.value.containsKey(id) && _asked.add(id)) {
      AssociateKycService.fetchKycDetails().then((_) {}, onError: (_) {});
    }
    return id;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _key(),
      builder: (context, snap) {
        final id = snap.data ?? '';
        return ValueListenableBuilder<Map<String, String>>(
          valueListenable: AssociateKycService.photos,
          builder: (context, photos, _) {
            final url = id.isEmpty ? '' : (photos[id] ?? '');
            if (url.isEmpty) return fallback;
            return ClipOval(
              child: Image.network(
                url,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Center(child: fallback),
              ),
            );
          },
        );
      },
    );
  }
}

String initialsOf(String name, {String fallback = 'AD'}) {
  final parts = name.split(RegExp(r'[\s@._-]+')).where((p) => p.isNotEmpty && RegExp(r'[A-Za-z]').hasMatch(p[0])).toList();
  if (parts.isEmpty) return fallback;
  return parts.take(2).map((p) => p[0].toUpperCase()).join();
}

Future<DrawerIdentity> _loadAdminIdentity() async {
  var name = ((await SessionStorage.getUserName()) ?? '').trim();
  final userId = ((await SessionStorage.getUserId()) ?? '').trim();
  final code = ((await SessionStorage.getUserCode()) ?? '').trim();
  var email = ((await SessionStorage.getUserEmail()) ?? '').trim();
  // Employee: name/email from the saved employee record
  if (await AdminSidebarAccess.isEmployee()) {
    final u = AdminSidebarAccess.me ?? await AdminSidebarAccess.savedUser();
    if (name.isEmpty && u != null) name = u.fullName.trim();
    if (email.isEmpty && u != null) email = u.email.trim();
  }
  // Never show a bare login number as the name ("123654") – show it as the ID chip instead
  final nameIsId = name.isEmpty || name == userId || RegExp(r'^[0-9]+$').hasMatch(name);
  return DrawerIdentity(
    name: nameIsId ? '' : name,
    id: code.isNotEmpty ? code : userId,
    email: email.isNotEmpty ? email : (userId.contains('@') ? userId : ''),
  );
}

// ═══════════════════ SIDEBAR PERMISSIONS ═══════════════════
// Every admin sidebar option becomes a permission in "Set Permission":
//   menu_<group>_<item>_<action>   e.g. menu_masters_project-masters_view
// A sub-admin user only sees the sidebar options whose "View" is allowed.

/// Admin sidebar menu (read-only), used by the Set Permission screen.
List<PremiumDrawerGroup> get adminSidebarMenu => _adminMenu;

String _permSlug(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');

/// Actions offered for an option of [group]
List<String> sidebarActions(String group) =>
    group.toLowerCase().contains('report') ? const ['View', 'Export'] : const ['View', 'Create', 'Edit', 'Delete'];

String sidebarPermKey(String group, String item, String action) => 'menu_${_permSlug(group)}_${_permSlug(item)}_${action.toLowerCase()}';

/// Permission catalog built from the admin sidebar (same groups & options).
List<PermCatalogGroup> adminSidebarPermissionCatalog() => [
  for (final g in _adminMenu)
    PermCatalogGroup(g.title, [
      for (final i in g.items)
        PermCatalogItem(i.title, [for (final a in sidebarActions(g.title)) PermAction(a, sidebarPermKey(g.title, i.title, a))]),
    ]),
];

/// Which sidebar options the logged-in user may see.
///  • Main admin (not in User List)      -> everything
///  • Admin-panel user with menu_ perms   -> only allowed options
///  • EMPLOYEE login                      -> ONLY allowed options (nothing if none given)
class AdminSidebarAccess {
  static Set<String>? _allowed; // null = full access (main admin)
  static UserDetailItem? me; // logged-in Permission-module user (employee)
  static const _kPerms = 'employee_permissions';
  static const _kUser = 'employee_user_json';

  static void reset() {
    _allowed = null;
    me = null;
  }

  static String _n(String s) => s.trim().toLowerCase();

  static Future<bool> isEmployee() async => _n((await SessionStorage.getRole()) ?? '') == 'employee';

  /// Called by the login screen for an employee login (user object from the login API).
  static Future<void> saveLoginUser(Map<String, dynamic>? user) async {
    final p = await SharedPreferences.getInstance();
    final perms = user?['permissions'];
    await p.setStringList(_kPerms, perms is List ? perms.map(_permOf).where((e) => e.isNotEmpty).toList() : const []);
    await p.setString(_kUser, jsonEncode(user ?? const {}));
    reset();
  }

  /// A permission may come as a plain string or as {key: ..} / {permission: ..}
  static String _permOf(dynamic e) {
    if (e is Map) {
      for (final k in ['key', 'permission', 'value', 'name', 'id']) {
        final v = e[k];
        if (v != null && '$v'.trim().isNotEmpty) return '$v'.trim();
      }
      return '';
    }
    return '$e'.trim();
  }

  static Future<Set<String>> _savedPerms() async {
    final p = await SharedPreferences.getInstance();
    return (p.getStringList(_kPerms) ?? const []).toSet();
  }

  /// Employee record saved at login (name, code, photo …)
  static Future<UserDetailItem?> savedUser() async {
    try {
      final p = await SharedPreferences.getInstance();
      final s = p.getString(_kUser);
      if (s == null || s.isEmpty) return null;
      final m = jsonDecode(s);
      return m is Map && m.isNotEmpty ? UserDetailItem.fromApi(Map<String, dynamic>.from(m)) : null;
    } catch (_) {
      return null;
    }
  }

  // ── Backend permission keys -> sidebar options ──
  // Set Permission screen saves 2 kinds of keys:
  //   • sidebar keys : menu_permission_user-list_view
  //   • API keys     : perm_userlist_view / users_create / master_project_view …
  // The drawer only understood sidebar keys, so API keys showed "No modules assigned".
  // Here every API key is matched to the sidebar option with the same name.
  static const _actions = {'view', 'read', 'list', 'create', 'add', 'edit', 'update', 'delete', 'remove', 'export', 'approve', 'all', 'manage', 'access'};
  static const _prefixes = {'perm', 'permission', 'permissions', 'menu', 'module', 'api', 'admin'};

  static String _flat(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '');
  static String _single(String s) => s.endsWith('s') && s.length > 4 ? s.substring(0, s.length - 1) : s;

  static bool _same(String a, String b) {
    if (a.isEmpty || b.isEmpty) return false;
    a = _single(a);
    b = _single(b);
    if (a == b) return true;
    if (a.length >= 6 && b.length >= 6 && (a.endsWith(b) || b.endsWith(a))) return true;
    return false;
  }

  /// Adds the matching `menu_..._view` (and same action) keys for every non-sidebar key.
  static Set<String> expand(Set<String> perms) {
    final out = <String>{...perms};
    for (final raw in perms) {
      final key = raw.trim().toLowerCase();
      if (key.isEmpty || key.startsWith('menu_')) continue;
      final parts = key.split(RegExp(r'[_.:\-\s/]+')).where((x) => x.isNotEmpty).toList();
      while (parts.isNotEmpty && _prefixes.contains(parts.first)) {
        parts.removeAt(0);
      }
      var action = 'view';
      if (parts.length > 1 && _actions.contains(parts.last)) action = parts.removeLast();
      if (parts.isEmpty) continue;
      final body = parts.join();
      final rest = parts.skip(1).join();
      final act = const {'read', 'list', 'access'}.contains(action)
          ? 'view'
          : const {'add'}.contains(action)
          ? 'create'
          : const {'update'}.contains(action)
          ? 'edit'
          : const {'remove'}.contains(action)
          ? 'delete'
          : action;

      for (final g in _adminMenu) {
        final gs = _flat(g.title);
        final wholeGroup = _single(body) == _single(gs);
        for (final i in g.items) {
          final its = _flat(i.title);
          final hit = wholeGroup ||
              _same(body, its) ||
              _same(body, '$gs$its') ||
              (parts.length > 1 && _single(parts.first) == _single(gs) && (_same(rest, its) || (rest.length >= 4 && its.startsWith(rest))));
          if (!hit) continue;
          out.add(sidebarPermKey(g.title, i.title, 'View')); // any right on an option = can open it
          for (final a in sidebarActions(g.title)) {
            if (act == 'all' || act == 'manage' || a.toLowerCase() == act) out.add(sidebarPermKey(g.title, i.title, a));
          }
        }
      }
    }
    return out;
  }

  /// Fresh permissions: admin -> GET /users (match login ID); employee -> GET /users/:id -> login copy.
  static Future<Set<String>?> load() async {
    final meId = _n((await SessionStorage.getUserId()) ?? '');
    final code = _n((await SessionStorage.getUserCode()) ?? '');
    final mail = _n((await SessionStorage.getUserEmail()) ?? '');
    if (meId.isEmpty && code.isEmpty) return null;
    final ids = {meId, code, mail}..remove('');
    final employee = await isEmployee();
    Set<String>? allowed;
    UserDetailItem? found;
    // GET /users (all users) is admin-only on the backend -> an employee token gets 403.
    // So only admins read the list; an employee reads its own record below (GET /users/:id).
    if (!employee) {
      try {
        final users = await PermissionsService.fetchUsers().timeout(const Duration(seconds: 8));
        final hit = users.where((u) => [u.loginId, u.empCode, u.email, u.mobile, u.id].map(_n).any(ids.contains));
        if (hit.isNotEmpty) found = hit.first;
      } catch (e) {
        debugPrint('[SIDEBAR] GET /users failed: $e');
      }
    }

    if (employee) {
      final saved = await savedUser();
      // Employee: own record via GET /users/:id (saved record id from login)
      if (found == null && saved != null && saved.id.isNotEmpty) {
        try {
          found = await PermissionsService.fetchUser(saved.id).timeout(const Duration(seconds: 8));
        } catch (e) {
          debugPrint('[SIDEBAR] GET /users/${saved.id} failed: $e');
        }
      }
      found ??= saved;
      final raw = found != null && found.permissions.isNotEmpty ? found.permissions.map(_permOf).toSet() : await _savedPerms();
      final p = await SharedPreferences.getInstance();
      await p.setStringList(_kPerms, raw.toList());
      allowed = expand(raw);
      debugPrint('[SIDEBAR] employee perms from API: $raw');
      debugPrint('[SIDEBAR] modules shown: ${filter(allowed).map((g) => '${g.title}(${g.items.length})').toList()}');
      me = found;
    } else if (found != null) {
      final perms = found.permissions.map(_permOf).toSet();
      // Sidebar permissions not set yet for this user -> keep old behaviour (full menu)
      if (!_n(found.userType).contains('super') && perms.isNotEmpty && perms.any((k) => k.startsWith('menu_'))) allowed = expand(perms);
    }
    _allowed = allowed;
    return allowed;
  }

  static Set<String>? get current => _allowed;

  static List<PremiumDrawerGroup> filter(Set<String>? allowed) {
    if (allowed == null) return _adminMenu;
    return [
      for (final g in _adminMenu)
        if (g.items.any((i) => allowed.contains(sidebarPermKey(g.title, i.title, 'View'))))
          PremiumDrawerGroup(
            icon: g.icon,
            title: g.title,
            items: [
              for (final i in g.items)
                if (allowed.contains(sidebarPermKey(g.title, i.title, 'View'))) i
            ],
          ),
    ];
  }

  /// Route guard for employees: may this path be opened? (uses the saved permissions)
  static Future<bool> employeeMayOpen(String path) async {
    final allowed = _allowed ?? expand(await _savedPerms());
    for (final g in filter(allowed)) {
      for (final i in g.items) {
        final base = i.path.split('?').first;
        if (path == base || path.startsWith('$base/')) return true;
      }
    }
    return false;
  }

  /// True if [action] is allowed on a sidebar option (use in screens for Add/Edit/Delete buttons).
  static bool can(String group, String item, String action) => _allowed == null || _allowed!.contains(sidebarPermKey(group, item, action));
}

class AdminDrawer extends StatefulWidget {
  const AdminDrawer({super.key});

  @override
  State<AdminDrawer> createState() => _AdminDrawerState();
}

class _AdminDrawerState extends State<AdminDrawer> {
  List<PremiumDrawerGroup> _groups = AdminSidebarAccess.filter(AdminSidebarAccess.current);
  bool _employee = false;

  @override
  void initState() {
    super.initState();
    AdminSidebarAccess.isEmployee().then((e) {
      if (mounted && e) setState(() => _employee = true);
    });
    AdminSidebarAccess.load().then((a) {
      if (mounted) setState(() => _groups = AdminSidebarAccess.filter(a));
    });
  }

  @override
  Widget build(BuildContext context) {
    return PremiumAppDrawer(
      key: ValueKey('${_groups.length}-$_employee'),
      roleLabel: _employee ? 'EMPLOYEE' : 'ADMINISTRATOR',
      dashboardPath: _employee ? '/employee' : '/admin',
      footerLabel: _employee ? 'Ādi Shakti Employee • v1.0.0' : 'Ādi Shakti Admin • v1.0.0',
      fallbackName: _employee ? 'Employee' : 'Admin',
      groups: _groups,
      loadIdentity: _loadAdminIdentity,
    );
  }
}

/// Premium side bar used by Admin, Associate and Customer.
class PremiumAppDrawer extends StatefulWidget {
  const PremiumAppDrawer({
    super.key,
    required this.roleLabel,
    required this.dashboardPath,
    required this.footerLabel,
    required this.fallbackName,
    required this.groups,
    required this.loadIdentity,
  });

  final String roleLabel;
  final String dashboardPath;
  final String footerLabel;
  final String fallbackName;
  final List<PremiumDrawerGroup> groups;
  final Future<DrawerIdentity> Function() loadIdentity;

  @override
  State<PremiumAppDrawer> createState() => _PremiumAppDrawerState();
}

class _PremiumAppDrawerState extends State<PremiumAppDrawer> {
  late final Future<DrawerIdentity> _identity = widget.loadIdentity().catchError((_) => const DrawerIdentity());

  static const _maroon = Color(0xFF6B0F1A);
  static const _deepMaroon = Color(0xFF3A0A10);
  static const _gold = Color(0xFFC9A24A);
  static const _goldLight = Color(0xFFF3E3B5);
  static const _ink = Color(0xFF2B1D1F);
  static const _slate = Color(0xFF7D6E6A);

  /// Single-open accordion
  String? _expandedMenu;
  String _query = '';
  String _location = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    try {
      _location = GoRouterState.of(context).uri.toString();
    } catch (_) {
      _location = '';
    }
    // Auto-open the group of the current page (only first time)
    if (_expandedMenu == null) {
      for (final g in widget.groups) {
        if (g.items.any((i) => _isActive(i.path))) {
          _expandedMenu = g.title;
          break;
        }
      }
    }
  }

  bool _isActive(String path) {
    if (_location.isEmpty) return false;
    return _location == path || Uri.decodeFull(_location) == path;
  }

  void _navigateTo(BuildContext context, String path) {
    HapticFeedback.selectionClick();
    Navigator.pop(context);
    context.go(path);
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: const Color(0xFFFAF6F0),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(28)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          _header(context),
          _searchBox(),
          Expanded(child: _query.trim().isEmpty ? _menuList(context) : _searchResults(context)),
          _footer(context),
        ],
      ),
    );
  }

  // ── Header ──
  Widget _header(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF4A0E14), _deepMaroon, Color(0xFF2A060A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          // Decorative gold rings
          Positioned(right: -60, top: -60, child: _ring(200, 0.18)),
          Positioned(right: -20, top: -20, child: _ring(120, 0.14)),
          Positioned(left: -40, bottom: -70, child: _ring(150, 0.10)),
          // Gold bottom hairline
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 1.5,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [
                  _gold.withValues(alpha: 0),
                  _gold.withValues(alpha: 0.8),
                  _gold.withValues(alpha: 0),
                ]),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Logo on a white card so the maroon "Adi Shakti" text stays visible
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: _gold.withValues(alpha: 0.7), width: 1.2),
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 14, offset: const Offset(0, 6))],
                      ),
                      child: Image.asset(
                        AppAssets.logo,
                        height: 50,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Icon(Icons.admin_panel_settings, color: _deepMaroon, size: 44),
                      ),
                    ),
                    const SizedBox(height: 14),
                    FutureBuilder<DrawerIdentity>(
                      future: _identity,
                      builder: (context, snap) {
                        final loading = snap.connectionState != ConnectionState.done;
                        final idn = snap.data ?? const DrawerIdentity();
                        final name = idn.name.trim().isNotEmpty ? idn.name.trim() : widget.fallbackName;
                        final showEmail = idn.email.trim().isNotEmpty && idn.email.trim() != name;
                        return Column(
                          children: [
                            loading
                                ? Container(
                              width: 140,
                              height: 18,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                            )
                                : Text(
                              name,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 18,
                                letterSpacing: -0.2,
                              ),
                            ),
                            if (showEmail) ...[
                              const SizedBox(height: 3),
                              Text(
                                idn.email.trim(),
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.65),
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                            const SizedBox(height: 10),
                            Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(colors: [_goldLight, _gold]),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                                    const Icon(Icons.verified_rounded, size: 12, color: _deepMaroon),
                                    const SizedBox(width: 4),
                                    Text(widget.roleLabel,
                                        style: const TextStyle(color: _deepMaroon, fontSize: 9.5, fontWeight: FontWeight.w900, letterSpacing: 0.8)),
                                  ]),
                                ),
                                if (idn.id.trim().isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.10),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
                                    ),
                                    child: Text('ID: ${idn.id.trim()}',
                                        style: const TextStyle(color: _goldLight, fontSize: 10.5, fontWeight: FontWeight.w700)),
                                  ),
                              ],
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _ring(double size, double alpha) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: _gold.withValues(alpha: alpha), width: 1.2),
    ),
  );

  // ── Search ──
  Widget _searchBox() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFEDE4E2)),
          boxShadow: [BoxShadow(color: _maroon.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: TextField(
          onChanged: (v) => setState(() => _query = v),
          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: _ink),
          decoration: const InputDecoration(
            hintText: 'Search menu...',
            hintStyle: TextStyle(fontSize: 13, color: _slate, fontWeight: FontWeight.w500),
            prefixIcon: Icon(Icons.search_rounded, color: _maroon, size: 20),
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
            contentPadding: EdgeInsets.symmetric(vertical: 12),
          ),
        ),
      ),
    );
  }

  // ── Menu list ──
  Widget _menuList(BuildContext context) {
    final onDashboard = _location == widget.dashboardPath || _location.isEmpty;
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 6, 6, 8),
          child: Text(widget.dashboardPath == '/employee' ? 'MY WORKSPACE' : 'OVERVIEW',
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.4, color: _slate)),
        ),
        // Dashboard (highlighted)
        _tapTile(
          onTap: () => _navigateTo(context, widget.dashboardPath),
          active: onDashboard,
          radius: 16,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Row(children: [
            _iconTile(Icons.dashboard_rounded, active: onDashboard),
            const SizedBox(width: 12),
            Expanded(
              child: Text('Dashboard',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                    color: onDashboard ? Colors.white : _ink,
                  )),
            ),
            _chevron(onDashboard),
          ]),
        ),
        if (widget.dashboardPath == '/employee') ...[
          const SizedBox(height: 6),
          _workspaceTile(context, Icons.fingerprint_rounded, 'My Attendance', '/employee/attendance'),
          const SizedBox(height: 6),
          _workspaceTile(context, Icons.beach_access_rounded, 'My Leaves', '/employee/leaves'),
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 16, 6, 8),
          child: Text(widget.dashboardPath == '/employee' ? 'ASSIGNED MODULES' : 'MANAGEMENT',
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.4, color: _slate)),
        ),
        for (final g in widget.groups) _group(context, g),
        if (widget.groups.isEmpty)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFECE3D8))),
            child: const Row(children: [
              Icon(Icons.lock_clock_outlined, color: _maroon, size: 20),
              SizedBox(width: 10),
              Expanded(child: Text('No modules assigned yet. Admin can give access from Permission.', style: TextStyle(fontSize: 12, color: _slate, fontWeight: FontWeight.w700))),
            ]),
          ),
      ],
    );
  }

  /// Employee self-service item (My Attendance / My Leaves)
  Widget _workspaceTile(BuildContext context, IconData icon, String title, String path) {
    final active = _location == path;
    return _tapTile(
      onTap: () => _navigateTo(context, path),
      active: active,
      radius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      child: Row(children: [
        _iconTile(icon, active: active),
        const SizedBox(width: 12),
        Expanded(
          child: Text(title, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: active ? Colors.white : _ink)),
        ),
        _chevron(active),
      ]),
    );
  }

  /// Rounded tappable tile. Decoration sits on a Container and the ripple is
  /// clipped to the same radius, so no square grey box shows behind the
  /// rounded button (the old Ink + shadow combo leaked a rectangle on web).
  Widget _tapTile({
    required VoidCallback onTap,
    required bool active,
    required Widget child,
    double radius = 16,
    EdgeInsets padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      decoration: BoxDecoration(
        gradient: active ? const LinearGradient(colors: [_maroon, _deepMaroon], begin: Alignment.topLeft, end: Alignment.bottomRight) : null,
        color: active ? null : Colors.white,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: active ? _gold.withValues(alpha: 0.55) : const Color(0xFFECE3D8)),
        boxShadow: [
          BoxShadow(
            color: _maroon.withValues(alpha: active ? 0.28 : 0.05),
            blurRadius: active ? 14 : 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(radius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          splashColor: (active ? _goldLight : _gold).withValues(alpha: 0.18),
          highlightColor: Colors.transparent,
          hoverColor: (active ? Colors.white : _gold).withValues(alpha: 0.06),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }

  Widget _chevron(bool active) => Container(
    width: 26,
    height: 26,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: active ? Colors.white.withValues(alpha: 0.14) : const Color(0xFFF6F0E8),
    ),
    child: Icon(Icons.arrow_forward_ios_rounded, size: 11, color: active ? _goldLight : _slate),
  );

  Widget _iconTile(IconData icon, {bool active = false}) => Container(
    width: 36,
    height: 36,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(11),
      gradient: active
          ? LinearGradient(colors: [Colors.white.withValues(alpha: 0.22), Colors.white.withValues(alpha: 0.08)])
          : LinearGradient(
        colors: [_maroon.withValues(alpha: 0.10), _gold.withValues(alpha: 0.10)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    ),
    child: Icon(icon, size: 19, color: active ? _goldLight : _maroon),
  );

  Widget _group(BuildContext context, PremiumDrawerGroup g) {
    final open = _expandedMenu == g.title;
    final hasActive = g.items.any((i) => _isActive(i.path));

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: open || hasActive ? _gold.withValues(alpha: 0.55) : const Color(0xFFECE3D8)),
          boxShadow: [BoxShadow(color: _maroon.withValues(alpha: open ? 0.08 : 0.04), blurRadius: open ? 14 : 8, offset: const Offset(0, 4))],
        ),
        child: Column(
          children: [
            Material(
              color: open ? const Color(0xFFFBF3E4) : Colors.transparent,
              child: InkWell(
                splashColor: _gold.withValues(alpha: 0.15),
                highlightColor: Colors.transparent,
                hoverColor: _gold.withValues(alpha: 0.06),
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _expandedMenu = open ? null : g.title);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  child: Row(children: [
                    _iconTile(g.icon),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(g.title,
                          style: TextStyle(
                            fontWeight: open || hasActive ? FontWeight.w800 : FontWeight.w700,
                            fontSize: 14,
                            color: open || hasActive ? _maroon : _ink,
                          )),
                    ),
                    if (hasActive && !open)
                      Container(
                        width: 7,
                        height: 7,
                        margin: const EdgeInsets.only(right: 8),
                        decoration: const BoxDecoration(color: _gold, shape: BoxShape.circle),
                      ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: open ? _maroon : const Color(0xFFF6F0E8),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text('${g.items.length}',
                          style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: open ? Colors.white : _slate)),
                    ),
                    const SizedBox(width: 8),
                    AnimatedRotation(
                      turns: open ? 0.5 : 0,
                      duration: const Duration(milliseconds: 250),
                      child: Icon(Icons.keyboard_arrow_down_rounded, color: open ? _maroon : _slate, size: 22),
                    ),
                  ]),
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: open
                  ? Padding(
                padding: const EdgeInsets.fromLTRB(28, 8, 8, 10),
                child: Container(
                  decoration: BoxDecoration(
                    border: Border(left: BorderSide(color: _gold.withValues(alpha: 0.45), width: 1.5)),
                  ),
                  child: Column(children: [for (final it in g.items) _subItem(context, it)]),
                ),
              )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }

  Widget _subItem(BuildContext context, PremiumDrawerItem it, {String? groupTitle}) {
    final active = _isActive(it.path);
    return Padding(
      padding: const EdgeInsets.only(left: 8, top: 2, bottom: 2),
      child: Material(
        color: active ? const Color(0xFFFBF3E4) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _navigateTo(context, it.path),
          splashColor: _gold.withValues(alpha: 0.15),
          highlightColor: Colors.transparent,
          hoverColor: _gold.withValues(alpha: 0.08),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
            child: Row(children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(9),
                  color: active ? _maroon : _maroon.withValues(alpha: 0.07),
                ),
                child: Icon(it.icon, size: 15, color: active ? _goldLight : _maroon),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(it.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                          color: active ? _maroon : _ink,
                        )),
                    if (groupTitle != null) Text(groupTitle, style: const TextStyle(fontSize: 10.5, color: _slate, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, size: 17, color: active ? _maroon : _slate.withValues(alpha: 0.5)),
            ]),
          ),
        ),
      ),
    );
  }

  // ── Search results ──
  Widget _searchResults(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final results = <Widget>[];
    for (final g in widget.groups) {
      for (final it in g.items) {
        if (it.title.toLowerCase().contains(q) || g.title.toLowerCase().contains(q)) {
          results.add(_subItem(context, it, groupTitle: g.title));
        }
      }
    }
    if (results.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.search_off_rounded, size: 40, color: _slate),
            SizedBox(height: 6),
            Text('No menu found', style: TextStyle(fontWeight: FontWeight.w700, color: _slate)),
          ]),
        ),
      );
    }
    return ListView(padding: const EdgeInsets.fromLTRB(6, 6, 12, 12), children: results);
  }

  // ── Footer ──
  Widget _footer(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFFECE3D8))),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _tapTile(
              active: true,
              radius: 14,
              padding: const EdgeInsets.symmetric(vertical: 12),
              onTap: () async {
                // Ask first – same popup as the profile sheet
                final ok = await showPremiumLogoutDialog(context);
                if (!ok || !context.mounted) return;
                final router = GoRouter.of(context);
                Navigator.of(context).maybePop(); // close the drawer
                await SessionStorage.clear();
                router.go('/');
              },
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.logout_rounded, color: _goldLight, size: 19),
                  SizedBox(width: 8),
                  Text('Logout', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14.5)),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(widget.footerLabel, style: const TextStyle(fontSize: 10, color: _slate, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
//  PREMIUM PROFILE SHEET (opens when top-bar avatar / name is tapped)
//  Shared by Admin, Associate and Customer dashboards.
// ════════════════════════════════════════════════════════════════════

class PremiumProfileAction {
  final IconData icon;
  final String title;
  final String subtitle;
  final String path;
  const PremiumProfileAction(this.icon, this.title, this.subtitle, this.path);
}

Future<void> showPremiumProfileSheet(
    BuildContext context, {
      required String roleLabel,
      required List<PremiumProfileAction> actions,
      String fallbackName = '',
      String fallbackId = '',
      String extraInfo = '',
    }) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => _PremiumProfileSheet(
      parentContext: context,
      roleLabel: roleLabel,
      actions: actions,
      fallbackName: fallbackName,
      fallbackId: fallbackId,
      extraInfo: extraInfo,
    ),
  );
}

class _PremiumProfileSheet extends StatefulWidget {
  const _PremiumProfileSheet({
    required this.parentContext,
    required this.roleLabel,
    required this.actions,
    required this.fallbackName,
    required this.fallbackId,
    required this.extraInfo,
  });

  final BuildContext parentContext;
  final String roleLabel;
  final List<PremiumProfileAction> actions;
  final String fallbackName;
  final String fallbackId;
  final String extraInfo;

  @override
  State<_PremiumProfileSheet> createState() => _PremiumProfileSheetState();
}

class _PremiumProfileSheetState extends State<_PremiumProfileSheet> {
  static const _maroon = Color(0xFF6B0F1A);
  static const _deep = Color(0xFF3A0A10);
  static const _gold = Color(0xFFC9A24A);
  static const _goldLight = Color(0xFFF3E3B5);
  static const _ink = Color(0xFF2B1D1F);
  static const _slate = Color(0xFF7D6E6A);
  static const _red = Color(0xFFB4232C);

  late final Future<List<String?>> _info = Future.wait([
    SessionStorage.getUserName(),
    SessionStorage.getUserEmail(),
    SessionStorage.getUserCode(),
    SessionStorage.getUserId(),
  ]);

  void _go(String path) {
    HapticFeedback.selectionClick();
    Navigator.pop(context);
    if (widget.parentContext.mounted) widget.parentContext.go(path);
  }

  Future<void> _logout() async {
    final ok = await showPremiumLogoutDialog(context);
    if (ok != true || !mounted) return;
    Navigator.pop(context);
    await SessionStorage.clear();
    if (widget.parentContext.mounted) widget.parentContext.go('/');
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFFAF6F0),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _header(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _gold.withValues(alpha: 0.28)),
                  boxShadow: [BoxShadow(color: _maroon.withValues(alpha: 0.05), blurRadius: 14, offset: const Offset(0, 6))],
                ),
                child: Column(children: [
                  for (var i = 0; i < widget.actions.length; i++) ...[
                    if (i > 0) const Divider(height: 1, indent: 66, endIndent: 16, color: Color(0xFFECE3D8)),
                    _actionRow(widget.actions[i]),
                  ],
                ]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: _logout,
                  child: Ink(
                    height: 52,
                    decoration: BoxDecoration(
                      color: _red.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _red.withValues(alpha: 0.35)),
                    ),
                    child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.logout_rounded, color: _red, size: 19),
                      SizedBox(width: 8),
                      Text('Logout', style: TextStyle(color: _red, fontSize: 15, fontWeight: FontWeight.w900)),
                    ]),
                  ),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Text('Adi Shakti Coloniser & Homebuilders',
                  textAlign: TextAlign.center, style: TextStyle(color: _slate, fontSize: 10.5, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    return FutureBuilder<List<String?>>(
      future: _info,
      builder: (context, snap) {
        String v(int i) => (snap.data != null && snap.data!.length > i) ? (snap.data![i] ?? '').trim() : '';
        final userId = v(3);
        final saved = v(0);
        final name = saved.isNotEmpty && !RegExp(r'^[0-9]+$').hasMatch(saved)
            ? saved
            : widget.fallbackName.trim().isNotEmpty
            ? widget.fallbackName.trim()
            : 'My Account';
        final email = v(1);
        final id = v(2).isNotEmpty ? v(2) : (widget.fallbackId.isNotEmpty ? widget.fallbackId : userId);
        final showEmail = email.isNotEmpty && email != name;
        final initials = initialsOf(name);

        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [_maroon, _deep], begin: Alignment.topLeft, end: Alignment.bottomRight),
          ),
          child: Stack(children: [
            Positioned(
              right: -50,
              top: -60,
              child: Container(
                width: 170,
                height: 170,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: _gold.withValues(alpha: 0.16), width: 1.2),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 1.5,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [
                    _gold.withValues(alpha: 0),
                    _gold.withValues(alpha: 0.8),
                    _gold.withValues(alpha: 0),
                  ]),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 10, 20),
              child: Column(children: [
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 6),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Stack(clipBehavior: Clip.none, children: [
                      Container(
                        padding: const EdgeInsets.all(2.5),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const SweepGradient(colors: [_gold, _goldLight, _gold, Color(0xFF9C7A2E), _gold]),
                          boxShadow: [BoxShadow(color: _gold.withValues(alpha: 0.4), blurRadius: 14)],
                        ),
                        child: Container(
                          width: 62,
                          height: 62,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(colors: [Color(0xFFFFFCF7), Color(0xFFF6E7C8)]),
                          ),
                          child: SessionAvatar(
                            size: 62,
                            fallback: Text(initials.isEmpty ? 'U' : initials,
                                style: const TextStyle(color: _maroon, fontSize: 22, fontWeight: FontWeight.w900)),
                          ),
                        ),
                      ),
                      Positioned(
                        right: 2,
                        bottom: 2,
                        child: Container(
                          width: 15,
                          height: 15,
                          decoration: BoxDecoration(
                            color: const Color(0xFF2F7D52),
                            shape: BoxShape.circle,
                            border: Border.all(color: _deep, width: 2.5),
                          ),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                        if (showEmail) ...[
                          const SizedBox(height: 2),
                          Text(email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12)),
                        ],
                        const SizedBox(height: 9),
                        Wrap(spacing: 6, runSpacing: 6, children: [
                          _chip(widget.roleLabel.toUpperCase(), gold: true, icon: Icons.verified_rounded),
                          if (id.isNotEmpty && id != name) _chip('ID: $id'),
                          if (widget.extraInfo.isNotEmpty) _chip(widget.extraInfo),
                        ]),
                        const SizedBox(height: 8),
                        Row(children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(color: Color(0xFF2F7D52), shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 6),
                          Text('Active session',
                              style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 11, fontWeight: FontWeight.w600)),
                        ]),
                      ]),
                    ),
                  ),
                  // (close X button removed – sheet closes by swipe down / tap outside)
                ]),
              ]),
            ),
          ]),
        );
      },
    );
  }

  Widget _chip(String text, {bool gold = false, IconData? icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        gradient: gold ? const LinearGradient(colors: [_goldLight, _gold]) : null,
        color: gold ? null : Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: gold ? null : Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[
          Icon(icon, size: 12, color: _deep),
          const SizedBox(width: 4),
        ],
        Text(text,
            style: TextStyle(
              color: gold ? _deep : _goldLight,
              fontSize: gold ? 9.5 : 10.5,
              fontWeight: FontWeight.w900,
              letterSpacing: gold ? 0.6 : 0,
            )),
      ]),
    );
  }

  Widget _actionRow(PremiumProfileAction a) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _go(a.path),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          child: Row(children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [_gold.withValues(alpha: 0.22), _gold.withValues(alpha: 0.08)]),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(a.icon, color: _maroon, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(a.title, style: const TextStyle(color: _ink, fontSize: 14.5, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(a.subtitle, style: const TextStyle(color: _slate, fontSize: 11.5)),
              ]),
            ),
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _maroon.withValues(alpha: 0.06),
              ),
              child: const Icon(Icons.chevron_right_rounded, color: _maroon, size: 20),
            ),
          ]),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
//  PREMIUM ADMIN BOTTOM NAV BAR (same look & feel as Associate/Customer)
//  Used by every Admin screen: AdminBottomNavBar(currentIndex: _currentNavIndex)
// ════════════════════════════════════════════════════════════════════
class AdminBottomNavBar extends StatelessWidget {
  const AdminBottomNavBar({super.key, required this.currentIndex});

  final int currentIndex;

  static const _routes = ['/admin', '/admin/plots', '/admin/associate/level-associate-list', '/admin/customers'];
  static const _labels = ['Dashboard', 'Properties', 'Associates', 'Clients'];
  static const _icons = [Icons.dashboard_outlined, Icons.home_work_outlined, Icons.groups_outlined, Icons.people_outline_rounded];
  static const _activeIcons = [Icons.dashboard_rounded, Icons.home_work_rounded, Icons.groups_rounded, Icons.people_rounded];

  static const _deepMaroon = Color(0xFF3A0A10);
  static const _maroon = Color(0xFF6B0F1A);
  static const _gold = Color(0xFFC9A24A);
  static const _goldLight = Color(0xFFF3E3B5);

  /// Tab that was active when the user tapped – the next page's bar
  /// starts its gold pill here and glides to the new tab.
  static int? _slideFrom;

  void _onTap(BuildContext context, int i) {
    HapticFeedback.selectionClick();
    String? here;
    try {
      here = GoRouterState.of(context).uri.path;
    } catch (_) {}
    if (here == _routes[i]) return; // already on this tab
    _slideFrom = currentIndex.clamp(0, _routes.length - 1);
    context.go(_routes[i]);
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final sel = currentIndex.clamp(0, _routes.length - 1);
    final from = (_slideFrom ?? sel).toDouble();
    _slideFrom = null;

    return Container(
      color: Colors.transparent,
      padding: EdgeInsets.only(bottom: bottomPadding > 0 ? bottomPadding * 0.4 : 6),
      child: Container(
        height: 72,
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: const LinearGradient(
            colors: [Color(0xFF4A0E14), _deepMaroon, Color(0xFF2A060A)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: _gold.withValues(alpha: 0.28), width: 1),
          boxShadow: [
            BoxShadow(color: _deepMaroon.withValues(alpha: 0.45), blurRadius: 20, offset: const Offset(0, 8)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: LayoutBuilder(builder: (context, c) {
            final w = c.maxWidth / _routes.length;
            return Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: 1.2,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [
                        _gold.withValues(alpha: 0),
                        _gold.withValues(alpha: 0.7),
                        _gold.withValues(alpha: 0),
                      ]),
                    ),
                  ),
                ),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: from, end: sel.toDouble()),
                  duration: const Duration(milliseconds: 420),
                  curve: Curves.easeOutBack,
                  builder: (context, v, _) => Stack(children: [
                    Positioned(
                      left: w * v + 6,
                      top: 7,
                      bottom: 7,
                      width: w - 12,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          gradient: const LinearGradient(
                            colors: [Color(0xFF8B1A24), _maroon],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                          border: Border.all(color: _gold.withValues(alpha: 0.45)),
                          boxShadow: [
                            BoxShadow(color: _maroon.withValues(alpha: 0.6), blurRadius: 12, offset: const Offset(0, 3)),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      left: w * v + w / 2 - 9,
                      top: 3,
                      child: Container(
                        width: 18,
                        height: 3,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [_gold, _goldLight]),
                          borderRadius: BorderRadius.circular(3),
                          boxShadow: [BoxShadow(color: _gold.withValues(alpha: 0.8), blurRadius: 6)],
                        ),
                      ),
                    ),
                  ]),
                ),
                Row(
                  children: List.generate(_routes.length, (i) {
                    final active = i == sel;
                    return Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        splashColor: _gold.withValues(alpha: 0.15),
                        highlightColor: Colors.transparent,
                        onTap: () => _onTap(context, i),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AnimatedScale(
                              scale: active ? 1.12 : 1,
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeOutBack,
                              child: active
                                  ? ShaderMask(
                                shaderCallback: (r) => const LinearGradient(
                                  colors: [_goldLight, _gold],
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                ).createShader(r),
                                child: Icon(_activeIcons[i], color: Colors.white, size: 23),
                              )
                                  : Icon(_icons[i], color: Colors.white.withValues(alpha: 0.6), size: 22),
                            ),
                            const SizedBox(height: 3),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                _labels[i],
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                                  color: active ? _goldLight : Colors.white.withValues(alpha: 0.6),
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
//  PREMIUM PAGE APP BAR – same look as the Dashboard header
//  (menu button • logo • page title + role pill • bell • avatar ring)
//  Use on pages opened from the bottom bar: Properties / Associates / Clients.
// ════════════════════════════════════════════════════════════════════
class AdminPremiumAppBar extends StatelessWidget implements PreferredSizeWidget {
  const AdminPremiumAppBar({
    super.key,
    required this.title,
    this.icon = Icons.dashboard_rounded,
    this.portalLabel = 'ADMIN',
    this.profileRoleLabel = 'Administrator',
    this.profileFallbackName = 'Admin',
    this.profileActions = const [
      PremiumProfileAction(Icons.manage_accounts_outlined, 'Account Settings', 'Edit profile photo & change password', '/settings'),
      PremiumProfileAction(Icons.notifications_none_rounded, 'Notifications', 'Bookings, payouts & team updates', '/notifications'),
    ],
  });

  final String title;
  final IconData icon;
  final String portalLabel;

  /// Profile sheet (avatar tap) – defaults are the admin ones, other
  /// portals (e.g. Associate) pass their own.
  final String profileRoleLabel;
  final String profileFallbackName;
  final List<PremiumProfileAction> profileActions;

  static const _pMaroon = Color(0xFF6B0F1A);
  static const _pDeep = Color(0xFF3A0A10);
  static const _pGold = Color(0xFFC9A24A);
  static const _pGoldDark = Color(0xFF9C7A2E);
  static const _pGoldLight = Color(0xFFF3E3B5);
  static const _pCream = Color(0xFFFAF6F0);

  @override
  Size get preferredSize => const Size.fromHeight(72);

  void _openProfile(BuildContext context) {
    showPremiumProfileSheet(
      context,
      roleLabel: profileRoleLabel,
      fallbackName: profileFallbackName,
      actions: profileActions,
    );
  }

  Widget _square({required Widget child, required VoidCallback onTap}) => Material(
    color: _pCream,
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _pGold.withValues(alpha: 0.25)),
        ),
        child: child,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: _pMaroon.withValues(alpha: 0.06), blurRadius: 14, offset: const Offset(0, 4))],
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 72,
          child: Stack(children: [
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                  // Menu (opens drawer)
                  Builder(
                    builder: (ctx) => _square(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        Scaffold.of(ctx).openDrawer();
                      },
                      child: const Icon(Icons.menu_rounded, color: _pMaroon, size: 24),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Image.asset(
                    AppAssets.logo,
                    height: 42,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Icon(Icons.home_work_rounded, color: _pMaroon, size: 30),
                  ),
                  const SizedBox(width: 8),
                  // Page title + role pill
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(icon, size: 14, color: _pGoldDark),
                        const SizedBox(width: 5),
                        ShaderMask(
                          blendMode: BlendMode.srcIn,
                          shaderCallback: (r) => const LinearGradient(colors: [_pGoldDark, _pGold]).createShader(r),
                          child: Text(title, maxLines: 1, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, letterSpacing: 0.1)),
                        ),
                        const SizedBox(width: 7),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [_pMaroon, _pDeep]),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: _pGold.withValues(alpha: 0.6), width: 0.8),
                          ),
                          child: Text(portalLabel,
                              style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: _pGoldLight, letterSpacing: 0.7)),
                        ),
                      ]),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Bell with live unread count
                  ValueListenableBuilder<int>(
                    valueListenable: NotificationStore.unreadCount,
                    builder: (context, count, _) => Stack(clipBehavior: Clip.none, children: [
                      _square(
                        onTap: () => context.go('/notifications'),
                        child: const Icon(Icons.notifications_rounded, color: _pMaroon, size: 23),
                      ),
                      if (count > 0)
                        Positioned(
                          right: -5,
                          top: -5,
                          child: Container(
                            constraints: const BoxConstraints(minWidth: 19, minHeight: 19),
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: const Color(0xFFB4232C),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: Text(count > 9 ? '9+' : '$count',
                                style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w900)),
                          ),
                        ),
                    ]),
                  ),
                  const SizedBox(width: 10),
                  // Avatar ring
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      _openProfile(context);
                    },
                    child: Stack(clipBehavior: Clip.none, children: [
                      Container(
                        padding: const EdgeInsets.all(2.2),
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: SweepGradient(colors: [_pGold, _pMaroon, _pGold, _pGoldLight, _pGold]),
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                          child: CircleAvatar(
                            radius: 17,
                            backgroundColor: _pDeep,
                            child: SessionAvatar(
                              size: 34,
                              fallback: FutureBuilder<String>(
                                future: sessionInitials(fallback: portalLabel.toUpperCase().startsWith('EMP') ? 'EM' : portalLabel.toUpperCase().startsWith('ASSOC') ? 'AS' : 'AD'),
                                builder: (context, snap) {
                                  final t = snap.data ?? '';
                                  return Text(t, style: const TextStyle(color: _pGoldLight, fontWeight: FontWeight.w900, fontSize: 12));
                                },
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        right: 1,
                        bottom: 1,
                        child: Container(
                          width: 11,
                          height: 11,
                          decoration: BoxDecoration(
                            color: const Color(0xFF2F7D52),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                        ),
                      ),
                    ]),
                  ),
                ]),
              ),
            ),
            // Gold hairline at the bottom
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 1.2,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [
                    _pGold.withValues(alpha: 0),
                    _pGold.withValues(alpha: 0.55),
                    _pGold.withValues(alpha: 0),
                  ]),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
//  LOGOUT CONFIRMATION (same popup for Drawer + Profile sheet,
//  Admin / Associate / Customer)
// ════════════════════════════════════════════════════════════════════
const _lgRed = Color(0xFFB4232C);
const _lgInk = Color(0xFF2B1D1F);
const _lgSlate = Color(0xFF7D6E6A);

/// Shows "Logout? Are you sure…" and returns true only when the user taps Logout.
Future<bool> showPremiumLogoutDialog(BuildContext context) async {
  HapticFeedback.mediumImpact();
  final ok = await showDialog<bool>(
    context: context,
    builder: (d) => AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(shape: BoxShape.circle, color: _lgRed.withValues(alpha: 0.10)),
          child: const Icon(Icons.logout_rounded, color: _lgRed, size: 28),
        ),
        const SizedBox(height: 14),
        const Text('Logout?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: _lgInk)),
        const SizedBox(height: 6),
        const Text('Are you sure you want to logout from your account?',
            textAlign: TextAlign.center, style: TextStyle(color: _lgSlate, fontSize: 13, height: 1.4)),
      ]),
      actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      actions: [
        Row(children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => Navigator.pop(d, false),
              style: OutlinedButton.styleFrom(
                foregroundColor: _lgInk,
                minimumSize: const Size.fromHeight(46),
                side: const BorderSide(color: Color(0xFFECE3D8)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton(
              onPressed: () => Navigator.pop(d, true),
              style: FilledButton.styleFrom(
                backgroundColor: _lgRed,
                minimumSize: const Size.fromHeight(46),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Logout', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ),
        ]),
      ],
    ),
  );
  return ok == true;
}
