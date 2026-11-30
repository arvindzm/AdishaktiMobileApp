import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../admin_permissions_models/permissions_model.dart';
import '../../../admin_permissions_services/permissions_service.dart';
import '../../../features/admin/common/widgets/admin_drawer.dart';

// ─────────────── Brand colours ───────────────
const _pMaroon = Color(0xFF6B0F1A);
const _pDeep = Color(0xFF380808);
const _pGold = Color(0xFFD4AF37);
const _pGoldDark = Color(0xFFB8860B);
const _pCream = Color(0xFFFBF8F4);
const _pInk = Color(0xFF1E293B);
const _pSlate = Color(0xFF64748B);
const _pLine = Color(0xFFE2E8F0);
const _pGreen = Color(0xFF16A34A);
const _pRed = Color(0xFFDC2626);

/// One submenu card inside a module, with its allowed actions.
class _PermItem {
  final String title;
  final List<String> actions;
  const _PermItem(this.title, this.actions);
}

/// One module (Main Menu) of the Set Permission screen.
class _PermGroup {
  final String name;
  final String menu; // menu name sent to the API
  final IconData icon;
  final List<_PermItem> items;
  const _PermGroup(this.name, this.menu, this.icon, this.items);
  int get total => items.fold(0, (a, i) => a + i.actions.length);
}

/// Same modules / actions as the admin website (58 permissions).
const List<_PermGroup> _permGroups = [
  _PermGroup('Masters Module', 'Masters', Icons.dataset_outlined, [
    _PermItem('Project Master', ['View', 'Create', 'Edit', 'Delete']),
    _PermItem('Sector Master', ['View', 'Create', 'Edit', 'Delete']),
    _PermItem('Block Master', ['View', 'Create', 'Edit', 'Delete']),
    _PermItem('Plot Size Master', ['View', 'Create', 'Edit', 'Delete']),
    _PermItem('PLC Master', ['View', 'Create', 'Edit', 'Delete']),
    _PermItem('Plot Master', ['View', 'Create', 'Edit', 'Delete']),
    _PermItem('Bank Master', ['View', 'Create', 'Delete']),
    _PermItem('Set Charges', ['View', 'Edit']),
  ]),
  _PermGroup('Permission Module', 'Permission', Icons.admin_panel_settings_outlined, [
    _PermItem('Add User', ['View', 'Create', 'Edit']),
    _PermItem('User List', ['View', 'Edit', 'Delete']),
    _PermItem('Set Permission', ['View', 'Update']),
  ]),
  _PermGroup('Team Module', 'Team', Icons.account_tree_outlined, [
    _PermItem('Tree View', ['View']),
    _PermItem('Direct Team', ['View']),
  ]),
  _PermGroup('Associates Module', 'Associate', Icons.groups_2_outlined, [
    _PermItem('Level Registration', ['View', 'Create']),
    _PermItem('Level Associate List', ['View', 'Export']),
    _PermItem('Direct Registration', ['View', 'Create']),
    _PermItem('Direct Associate List', ['View', 'Export']),
    _PermItem('Monthly Payouts', ['View', 'Process']),
  ]),
  _PermGroup('Customer Module', 'Customer', Icons.person_outline_rounded, [
    _PermItem('Customer Registration', ['View', 'Create']),
    _PermItem('Customer List', ['View', 'Export']),
  ]),
  _PermGroup('Plot & Booking Module', 'Plot', Icons.home_work_outlined, [
    _PermItem('Plot Booking', ['View', 'Create']),
    _PermItem('Plot Approvals & Holds', ['View', 'Approve/Reject']),
  ]),
  _PermGroup('Dashboard Module', 'Dashboard', Icons.space_dashboard_outlined, [
    _PermItem('Dashboard Overview', ['View']),
  ]),
];

class PermissionsWorkflowScreen extends StatefulWidget {
  const PermissionsWorkflowScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<PermissionsWorkflowScreen> createState() => _PermissionsWorkflowScreenState();
}

class _PermissionsWorkflowScreenState extends State<PermissionsWorkflowScreen> {
  late int _activeTab;

  // ── Users ──
  List<UserDetailItem> _users = [];
  bool _isLoadingUsers = false;
  final _searchCtrl = TextEditingController();
  String _typeFilter = 'All';
  String _statusFilter = 'All';

  // ── Add / Edit user ──
  String? _editingId;
  bool _savingUser = false;
  final _empCodeCtrl = TextEditingController();
  final _joiningDateCtrl = TextEditingController();
  final _fullNameCtrl = TextEditingController();
  final _mobileCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _dobCtrl = TextEditingController();
  final _qualificationCtrl = TextEditingController();
  final _bankNameCtrl = TextEditingController();
  final _accNoCtrl = TextEditingController();
  final _ifscCtrl = TextEditingController();
  final _contactPersonCtrl = TextEditingController();
  final _contactNoCtrl = TextEditingController();
  final _docNoCtrl = TextEditingController();
  final _expiryCtrl = TextEditingController();
  final _panCtrl = TextEditingController();
  String _userType = 'Backoffice Staff';
  String? _bloodGroup;
  String? _docType;
  String _photo = '';
  String _docScan = '';
  String _docScanName = '';

  static const _userTypes = [
    'Backoffice Staff',
    'Branch Manager',
    'Accounts',
    'HR Department',
    'Sales',
    'Manager',
    'Office Staff',
  ];
  static const _bloodGroups = ['A+', 'A-', 'B+', 'B-', 'O+', 'O-', 'AB+', 'AB-'];
  static const _docTypes = ['Aadhaar Card', 'Voter ID', 'Passport', 'PAN Card', 'Driving Licence'];

  // ── Set permission ──
  String? _selectedUserId;
  bool _isLoadingDetails = false;
  bool _savingPerms = false;
  final Set<String> _granted = {};
  final Set<String> _openGroups = {'Masters Module'};

  static int get _totalPerms => _permGroups.fold(0, (a, g) => a + g.total);
  static String _key(_PermGroup g, _PermItem i, String a) => '${g.menu}|${i.title}|$a';

  @override
  void initState() {
    super.initState();
    _activeTab = widget.initialTab.clamp(0, 2);
    _joiningDateCtrl.text = _fmt(DateTime.now());
    _loadUsersData();
  }

  @override
  void didUpdateWidget(covariant PermissionsWorkflowScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) {
      setState(() => _activeTab = widget.initialTab.clamp(0, 2));
    }
  }

  @override
  void dispose() {
    for (final c in [
      _searchCtrl, _empCodeCtrl, _joiningDateCtrl, _fullNameCtrl, _mobileCtrl, _emailCtrl, _dobCtrl,
      _qualificationCtrl, _bankNameCtrl, _accNoCtrl, _ifscCtrl, _contactPersonCtrl, _contactNoCtrl,
      _docNoCtrl, _expiryCtrl, _panCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  // ═════════════════════════ helpers ═════════════════════════
  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  /// "2026-11-28" -> "28/11/2026" for showing in the form
  String _toUiDate(String s) {
    final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(s);
    return m == null ? s : '${m[3]}/${m[2]}/${m[1]}';
  }

  String _msg(Object e) => e.toString().replaceFirst('Exception: ', '');

  void _toast(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: error ? _pRed : const Color(0xFF15803D),
      ));
  }

  UserDetailItem? get _selectedUser {
    for (final u in _users) {
      if (u.id == _selectedUserId) return u;
    }
    return null;
  }

  // ═════════════════════════ data ═════════════════════════
  Future<void> _loadUsersData() async {
    setState(() => _isLoadingUsers = true);
    try {
      final list = await PermissionsService.fetchUsers();
      if (!mounted) return;
      setState(() {
        _users = list;
        if (_selectedUserId != null && !list.any((u) => u.id == _selectedUserId)) {
          _selectedUserId = null;
          _granted.clear();
        }
      });
    } catch (e) {
      _toast(_msg(e), error: true);
    } finally {
      if (mounted) setState(() => _isLoadingUsers = false);
    }
  }

  Future<void> _pickDate(TextEditingController c, {bool dob = false}) async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: dob ? DateTime(now.year - 25) : now,
      firstDate: DateTime(1950),
      lastDate: DateTime(now.year + 15, 12, 31),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(colorScheme: const ColorScheme.light(primary: _pMaroon)),
        child: child!,
      ),
    );
    if (d != null) setState(() => c.text = _fmt(d));
  }

  Future<void> _pickImage({required bool photo}) async {
    try {
      final x = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: photo ? 400 : 900,
        imageQuality: photo ? 60 : 55,
      );
      if (x == null) return;
      final bytes = await x.readAsBytes();
      final mime = x.name.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg';
      final data = 'data:$mime;base64,${base64Encode(bytes)}';
      setState(() {
        if (photo) {
          _photo = data;
        } else {
          _docScan = data;
          _docScanName = x.name;
        }
      });
    } catch (e) {
      _toast('Could not pick image: ${_msg(e)}', error: true);
    }
  }

  void _clearForm() {
    for (final c in [
      _empCodeCtrl, _fullNameCtrl, _mobileCtrl, _emailCtrl, _dobCtrl, _qualificationCtrl, _bankNameCtrl,
      _accNoCtrl, _ifscCtrl, _contactPersonCtrl, _contactNoCtrl, _docNoCtrl, _expiryCtrl, _panCtrl,
    ]) {
      c.clear();
    }
    _joiningDateCtrl.text = _fmt(DateTime.now());
    _userType = _userTypes.first;
    _bloodGroup = null;
    _docType = null;
    _photo = '';
    _docScan = '';
    _docScanName = '';
    _editingId = null;
  }

  void _startEdit(UserDetailItem u) {
    setState(() {
      _clearForm();
      _editingId = u.id;
      _empCodeCtrl.text = u.empCode;
      _joiningDateCtrl.text = _toUiDate(u.joiningDate);
      _userType = u.userType.isEmpty ? _userTypes.first : u.userType;
      _fullNameCtrl.text = u.fullName;
      _mobileCtrl.text = u.mobile;
      _emailCtrl.text = u.email;
      _dobCtrl.text = _toUiDate(u.dob);
      _qualificationCtrl.text = u.qualification;
      _bankNameCtrl.text = u.bankName;
      _accNoCtrl.text = u.accountNumber;
      _ifscCtrl.text = u.ifscCode;
      _contactPersonCtrl.text = u.contactPerson;
      _contactNoCtrl.text = u.emergencyContact;
      _bloodGroup = _bloodGroups.contains(u.bloodGroup) ? u.bloodGroup : null;
      _docType = _docTypes.contains(u.documentType) ? u.documentType : null;
      _docNoCtrl.text = u.documentNo;
      _expiryCtrl.text = _toUiDate(u.expiryDate);
      _panCtrl.text = u.panNo;
      _photo = u.photo;
      _docScan = u.documentScan;
      _docScanName = u.documentScan.isEmpty ? '' : 'Document attached';
      _activeTab = 0;
    });
  }

  Future<void> _saveUser() async {
    if (_savingUser) return;
    final name = _fullNameCtrl.text.trim();
    final mobile = _mobileCtrl.text.replaceAll(RegExp(r'\D'), '');
    final email = _emailCtrl.text.trim();
    String? err;
    if (_joiningDateCtrl.text.trim().isEmpty) err = 'Please select Joining Date';
    if (name.isEmpty) err ??= 'Please enter Full Name';
    if (mobile.length != 10) err ??= 'Please enter a valid 10-digit Mobile No';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) err ??= 'Please enter a valid Email Id';
    final pan = _panCtrl.text.trim().toUpperCase();
    if (pan.isNotEmpty && !RegExp(r'^[A-Z]{5}[0-9]{4}[A-Z]$').hasMatch(pan)) err ??= 'PAN Number is not valid (e.g. ABCDE1234F)';
    if (err != null) return _toast(err, error: true);

    final user = UserDetailItem(
      id: _editingId ?? '',
      empCode: _empCodeCtrl.text.trim().toUpperCase(),
      joiningDate: PermissionsService.toApiDate(_joiningDateCtrl.text),
      userType: _userType,
      fullName: name,
      mobile: mobile,
      email: email,
      dob: PermissionsService.toApiDate(_dobCtrl.text),
      qualification: _qualificationCtrl.text.trim(),
      bankName: _bankNameCtrl.text.trim(),
      accountNumber: _accNoCtrl.text.trim(),
      ifscCode: _ifscCtrl.text.trim(),
      emergencyContact: _contactNoCtrl.text.trim(),
      contactPerson: _contactPersonCtrl.text.trim(),
      bloodGroup: _bloodGroup ?? '',
      panNo: pan,
      documentType: _docType ?? '',
      documentNo: _docNoCtrl.text.trim(),
      expiryDate: PermissionsService.toApiDate(_expiryCtrl.text),
      photo: _photo,
      documentScan: _docScan,
    );

    setState(() => _savingUser = true);
    try {
      if (_editingId != null) {
        await PermissionsService.updateUser(_editingId!, user.toApiJson());
        _toast('Employee updated successfully.');
        setState(() {
          _clearForm();
          _activeTab = 1;
        });
      } else {
        final r = await PermissionsService.saveUser(user);
        _toast(r.message);
        setState(() {
          _clearForm();
          _activeTab = 1;
        });
        await _showCredentials(name, r);
      }
      await _loadUsersData();
    } catch (e) {
      _toast(_msg(e), error: true);
    } finally {
      if (mounted) setState(() => _savingUser = false);
    }
  }

  Future<void> _showCredentials(String name, EmployeeCreateResult r) async {
    if (!mounted || (r.loginId.isEmpty && r.initialPassword.isEmpty)) return;
    Widget row(String label, String value) => Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
      decoration: BoxDecoration(
        color: const Color(0xFFFBF5F2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _pGold.withValues(alpha: 0.4)),
      ),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(fontSize: 11, color: _pSlate, fontWeight: FontWeight.w700)),
            SelectableText(value, style: const TextStyle(fontSize: 15, color: _pInk, fontWeight: FontWeight.w900)),
          ]),
        ),
        IconButton(
          tooltip: 'Copy',
          icon: const Icon(Icons.copy_rounded, size: 18, color: _pMaroon),
          onPressed: () {
            Clipboard.setData(ClipboardData(text: value));
            _toast('$label copied');
          },
        ),
      ]),
    );
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Row(children: [
          Icon(Icons.verified_user_rounded, color: _pMaroon),
          SizedBox(width: 8),
          Expanded(child: Text('Login Credentials', style: TextStyle(fontWeight: FontWeight.w900, color: _pMaroon))),
        ]),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: _pInk)),
          const SizedBox(height: 10),
          row('Login ID', r.loginId),
          row('Initial Password', r.initialPassword),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: const Color(0xFFFFF7E6), borderRadius: BorderRadius.circular(10)),
            child: const Text('Note this password now – it will NOT be shown again.',
                style: TextStyle(fontSize: 12, color: Color(0xFF92400E), fontWeight: FontWeight.w700)),
          ),
        ]),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _pMaroon),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleUser(UserDetailItem user) async {
    final deactivate = user.isActive;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(deactivate ? 'Deactivate User?' : 'Activate User?',
            style: const TextStyle(fontWeight: FontWeight.w900, color: _pMaroon)),
        content: Text(deactivate
            ? '${user.fullName} will not be able to login. The record is NOT deleted.'
            : '${user.fullName} will be able to login again.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: deactivate ? _pRed : _pGreen),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(deactivate ? 'Deactivate' : 'Activate'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      if (deactivate) {
        _toast(await PermissionsService.deactivateUser(user.id));
      } else {
        await PermissionsService.activateUser(user.id);
        _toast('${user.fullName} is now Active');
      }
      await _loadUsersData();
    } catch (e) {
      _toast(_msg(e), error: true);
    }
  }

  // ── permissions ──
  Future<void> _loadUserPermissions(String userId) async {
    setState(() {
      _isLoadingDetails = true;
      _granted.clear();
    });
    try {
      final results = await Future.wait([
        for (final g in _permGroups) PermissionsService.fetchUserMenuPermissions(userId, g.menu),
      ]);
      if (!mounted) return;
      setState(() {
        for (var gi = 0; gi < _permGroups.length; gi++) {
          final g = _permGroups[gi];
          for (final raw in results[gi]) {
            final s = raw.trim();
            for (final i in g.items) {
              if (s == i.title) {
                // old format: only the submenu name -> all its actions
                for (final a in i.actions) {
                  _granted.add(_key(g, i, a));
                }
              } else {
                for (final a in i.actions) {
                  if (s.toLowerCase() == '${i.title}:$a'.toLowerCase()) _granted.add(_key(g, i, a));
                }
              }
            }
          }
        }
      });
    } catch (e) {
      _toast(_msg(e), error: true);
    } finally {
      if (mounted) setState(() => _isLoadingDetails = false);
    }
  }

  Future<void> _savePermissions() async {
    final uid = _selectedUserId;
    if (uid == null) return _toast('Please select a user first', error: true);
    if (_savingPerms) return;
    setState(() => _savingPerms = true);
    try {
      for (final g in _permGroups) {
        final list = <String>[
          for (final i in g.items)
            for (final a in i.actions)
              if (_granted.contains(_key(g, i, a))) '${i.title}:$a',
        ];
        await PermissionsService.saveUserMenuPermissions(uid, g.menu, list);
      }
      _toast('Permissions saved for ${_selectedUser?.fullName ?? 'user'}');
    } catch (e) {
      _toast(_msg(e), error: true);
    } finally {
      if (mounted) setState(() => _savingPerms = false);
    }
  }

  // ═════════════════════════ UI ═════════════════════════
  @override
  Widget build(BuildContext context) {
    const titles = ['Add User', 'User List', 'Set Permission'];
    const icons = [Icons.person_add_alt_1_rounded, Icons.groups_rounded, Icons.shield_outlined];
    return Scaffold(
      backgroundColor: _pCream,
      drawer: const AdminDrawer(),
      appBar: AdminPremiumAppBar(title: titles[_activeTab], icon: icons[_activeTab]),
      bottomNavigationBar: const AdminBottomNavBar(currentIndex: 0),
      body: RefreshIndicator(
        color: _pMaroon,
        onRefresh: _loadUsersData,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
          children: [
            _stepper(),
            const SizedBox(height: 14),
            if (_activeTab == 0) ..._addUserTab(),
            if (_activeTab == 1) ..._userListTab(),
            if (_activeTab == 2) ..._setPermissionTab(),
          ],
        ),
      ),
    );
  }

  // ── step bar ──
  Widget _stepper() {
    const steps = [
      (Icons.person_add_alt_1_rounded, 'Add User', 'Create / edit'),
      (Icons.groups_rounded, 'User List', 'Users & status'),
      (Icons.shield_outlined, 'Set Permission', 'Module access'),
    ];
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _pGold.withValues(alpha: 0.3)),
        boxShadow: [BoxShadow(color: _pDeep.withValues(alpha: 0.06), blurRadius: 14, offset: const Offset(0, 4))],
      ),
      child: Row(children: [
        for (var i = 0; i < steps.length; i++)
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _activeTab = i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
                decoration: BoxDecoration(
                  gradient: _activeTab == i
                      ? const LinearGradient(colors: [_pMaroon, _pDeep], begin: Alignment.topLeft, end: Alignment.bottomRight)
                      : null,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: _activeTab == i
                      ? [BoxShadow(color: _pMaroon.withValues(alpha: 0.35), blurRadius: 10, offset: const Offset(0, 4))]
                      : null,
                ),
                child: Column(children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _activeTab == i ? _pGold.withValues(alpha: 0.18) : const Color(0xFFFBF1F2),
                      border: Border.all(color: _activeTab == i ? _pGold : _pMaroon.withValues(alpha: 0.15)),
                    ),
                    child: Icon(steps[i].$1, size: 16, color: _activeTab == i ? _pGold : _pMaroon),
                  ),
                  const SizedBox(height: 5),
                  Text(steps[i].$2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w900,
                        color: _activeTab == i ? Colors.white : _pInk,
                      )),
                  Text(steps[i].$3,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                        color: _activeTab == i ? Colors.white70 : _pSlate,
                      )),
                ]),
              ),
            ),
          ),
      ]),
    );
  }

  Widget _hero(IconData icon, String title, String subtitle, {Widget? trailing}) => Container(
    padding: const EdgeInsets.fromLTRB(16, 16, 14, 16),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [_pDeep, _pMaroon, Color(0xFF8A1C24)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: _pGold.withValues(alpha: 0.45)),
      boxShadow: [BoxShadow(color: _pDeep.withValues(alpha: 0.25), blurRadius: 16, offset: const Offset(0, 6))],
    ),
    child: Row(children: [
      Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(colors: [Color(0xFFFFF1C1), _pGold, _pGoldDark]),
          border: Border.all(color: Colors.white.withValues(alpha: 0.6), width: 1.5),
        ),
        child: Icon(icon, color: _pDeep, size: 22),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(color: Colors.white, fontSize: 17.5, fontWeight: FontWeight.w900)),
          const SizedBox(height: 3),
          Text(subtitle,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.78), fontSize: 11.5, fontWeight: FontWeight.w600, height: 1.3)),
        ]),
      ),
      if (trailing != null) trailing,
    ]),
  );

  BoxDecoration _cardDeco() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(20),
    border: Border.all(color: _pGold.withValues(alpha: 0.22)),
    boxShadow: [BoxShadow(color: _pDeep.withValues(alpha: 0.05), blurRadius: 14, offset: const Offset(0, 4))],
  );

  Widget _section(IconData icon, String title, List<Widget> children, {Color? color}) => Container(
    margin: const EdgeInsets.only(top: 14),
    decoration: _cardDeco(),
    clipBehavior: Clip.antiAlias,
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: color == null ? const [_pMaroon, _pDeep] : [color, Color.lerp(color, Colors.black, 0.25)!],
          ),
        ),
        child: Row(children: [
          Icon(icon, size: 18, color: _pGold),
          const SizedBox(width: 8),
          Text(title, style: const TextStyle(color: Colors.white, fontSize: 14.5, fontWeight: FontWeight.w900)),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
      ),
    ]),
  );

  InputDecoration _deco(String hint, IconData? icon, {Widget? suffix}) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13.5, fontWeight: FontWeight.w500),
    prefixIcon: icon == null ? null : Icon(icon, color: _pMaroon, size: 20),
    suffixIcon: suffix,
    filled: true,
    fillColor: const Color(0xFFF8FAFC),
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _pLine)),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _pLine)),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _pMaroon, width: 1.4)),
  );

  Widget _label(String text, {String? badge}) => Padding(
    padding: const EdgeInsets.only(top: 10, bottom: 6),
    child: Row(children: [
      Text(text, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Color(0xFF334155))),
      if (badge != null) ...[
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(color: _pGold.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
          child: Text(badge, style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w900, color: _pGoldDark)),
        ),
      ],
    ]),
  );

  Widget _field(TextEditingController c, String label, String hint, IconData icon,
      {TextInputType? type, int? max, bool upper = false, String? badge, VoidCallback? onTap}) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _label(label, badge: badge),
        TextField(
          controller: c,
          readOnly: onTap != null,
          onTap: onTap,
          keyboardType: type,
          maxLength: max,
          textCapitalization: upper ? TextCapitalization.characters : TextCapitalization.none,
          inputFormatters: [
            if (type == TextInputType.phone) FilteringTextInputFormatter.digitsOnly,
            if (upper) TextInputFormatter.withFunction((o, n) => n.copyWith(text: n.text.toUpperCase())),
          ],
          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: _pInk),
          decoration: onTap != null
          // date fields: only the calendar icon, so the full date fits
              ? _deco(hint, null, suffix: const Icon(Icons.calendar_month_rounded, color: _pGoldDark, size: 20))
              .copyWith(counterText: '')
              : _deco(hint, icon).copyWith(counterText: ''),
        ),
      ]);

  Widget _drop(String label, IconData icon, String? value, List<String> items, ValueChanged<String?> onChanged) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _label(label),
        DropdownButtonFormField<String>(
          key: ValueKey('$label-$value'),
          initialValue: items.contains(value) ? value : null,
          isExpanded: true,
          borderRadius: BorderRadius.circular(14),
          dropdownColor: Colors.white,
          hint: const Text('Select', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13.5)),
          decoration: _deco('Select', icon),
          items: [
            for (final i in items)
              DropdownMenuItem(
                value: i,
                child: Text(i, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _pInk)),
              ),
          ],
          onChanged: onChanged,
        ),
      ]);

  Widget _two(Widget a, Widget b) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Expanded(child: a),
    const SizedBox(width: 10),
    Expanded(child: b),
  ]);

  // ── TAB 0: Add / Edit user ──
  List<Widget> _addUserTab() {
    final editing = _editingId != null;
    return [
      _hero(
        editing ? Icons.edit_note_rounded : Icons.badge_outlined,
        editing ? 'Edit Employee' : 'Employee Registration',
        editing
            ? 'Update the details of this office user'
            : 'Register office staff – login ID & password are generated automatically',
        trailing: editing
            ? TextButton(
          onPressed: () => setState(_clearForm),
          child: const Text('Cancel', style: TextStyle(color: _pGold, fontWeight: FontWeight.w900)),
        )
            : null,
      ),
      _section(Icons.person_rounded, 'Personal Information', [
        _two(
          _field(_empCodeCtrl, 'Employee Code', 'Auto', Icons.badge_outlined, upper: true, badge: editing ? null : 'AUTO'),
          _field(_joiningDateCtrl, 'Joining Date *', 'dd/mm/yyyy', Icons.event_available_rounded,
              onTap: () => _pickDate(_joiningDateCtrl)),
        ),
        _drop('User Type *', Icons.work_outline_rounded, _userType, {..._userTypes, _userType}.toList(),
                (v) => setState(() => _userType = v ?? _userType)),
        _field(_fullNameCtrl, 'Full Name *', 'Enter employee full name', Icons.person_outline_rounded),
        _two(
          _field(_mobileCtrl, 'Mobile No *', '10-digit mobile', Icons.phone_iphone_rounded, type: TextInputType.phone, max: 10),
          _field(_dobCtrl, 'DOB', 'dd/mm/yyyy', Icons.cake_outlined, onTap: () => _pickDate(_dobCtrl, dob: true)),
        ),
        _field(_emailCtrl, 'Email Id *', 'employee@auctech.com', Icons.alternate_email_rounded, type: TextInputType.emailAddress),
        _field(_qualificationCtrl, 'Qualification', 'e.g. B.Tech, MBA, MCA', Icons.school_outlined),
      ]),
      _section(Icons.account_balance_rounded, 'Bank Details', [
        _field(_bankNameCtrl, 'Bank Name', 'e.g. HDFC Bank, SBI', Icons.account_balance_outlined),
        _two(
          _field(_accNoCtrl, 'Account Number', 'Account number', Icons.numbers_rounded, type: TextInputType.phone, max: 18),
          _field(_ifscCtrl, 'IFSC Code', 'HDFC0001234', Icons.qr_code_2_rounded, upper: true, max: 11),
        ),
      ], color: const Color(0xFF8A5A14)),
      _section(Icons.phone_in_talk_rounded, 'Emergency Contact', [
        _field(_contactPersonCtrl, 'Contact Person', 'Name of contact', Icons.person_pin_outlined),
        _two(
          _field(_contactNoCtrl, 'Contact Number', 'Emergency phone', Icons.call_outlined, type: TextInputType.phone, max: 10),
          _drop('Blood Group', Icons.bloodtype_outlined, _bloodGroup, _bloodGroups, (v) => setState(() => _bloodGroup = v)),
        ),
      ], color: const Color(0xFF8A5A14)),
      _section(Icons.fingerprint_rounded, 'Identity & Photo', [
        _drop('Document Type', Icons.description_outlined, _docType, _docTypes, (v) => setState(() => _docType = v)),
        _field(_docNoCtrl, 'Document Number', 'Document number', Icons.pin_outlined),
        _two(
          _field(_expiryCtrl, 'Expiry Date', 'dd/mm/yyyy', Icons.event_busy_outlined, onTap: () => _pickDate(_expiryCtrl)),
          _field(_panCtrl, 'PAN Number', 'ABCDE1234F', Icons.credit_card_rounded, upper: true, max: 10),
        ),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: _photoPicker()),
          const SizedBox(width: 10),
          Expanded(child: _scanPicker()),
        ]),
      ], color: const Color(0xFF8A5A14)),
      const SizedBox(height: 18),
      _primaryButton(
        editing ? 'Update Employee' : 'Register Employee',
        editing ? Icons.save_rounded : Icons.how_to_reg_rounded,
        _savingUser,
        _saveUser,
      ),
    ];
  }

  Widget _photoPicker() {
    Widget avatar;
    if (_photo.startsWith('data:image')) {
      avatar = ClipOval(
        child: Image.memory(base64Decode(_photo.split(',').last), width: 64, height: 64, fit: BoxFit.cover, gaplessPlayback: true),
      );
    } else if (_photo.startsWith('http')) {
      avatar = ClipOval(child: Image.network(_photo, width: 64, height: 64, fit: BoxFit.cover));
    } else {
      avatar = const Icon(Icons.person_rounded, size: 34, color: _pMaroon);
    }
    return _uploadTile(
      child: Container(
        width: 64,
        height: 64,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xFFFBF1F2),
          border: Border.all(color: _pGold, width: 1.5),
        ),
        child: avatar,
      ),
      label: _photo.isEmpty ? 'Upload Photo' : 'Change Photo',
      icon: Icons.photo_camera_outlined,
      onTap: () => _pickImage(photo: true),
    );
  }

  Widget _scanPicker() => _uploadTile(
    child: Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: _docScan.isEmpty ? const Color(0xFFF1F5F9) : _pGreen.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(_docScan.isEmpty ? Icons.upload_file_rounded : Icons.task_rounded,
          size: 30, color: _docScan.isEmpty ? _pSlate : _pGreen),
    ),
    label: _docScan.isEmpty ? 'Document Scan' : (_docScanName.isEmpty ? 'Attached' : _docScanName),
    icon: Icons.attach_file_rounded,
    onTap: () => _pickImage(photo: false),
  );

  Widget _uploadTile({required Widget child, required String label, required IconData icon, required VoidCallback onTap}) =>
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _pGold.withValues(alpha: 0.5)),
            color: const Color(0xFFFFFCF5),
          ),
          child: Column(children: [
            child,
            const SizedBox(height: 8),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, size: 14, color: _pMaroon),
              const SizedBox(width: 4),
              Flexible(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: _pMaroon)),
              ),
            ]),
          ]),
        ),
      );

  Widget _primaryButton(String text, IconData icon, bool busy, VoidCallback onTap) => SizedBox(
    height: 52,
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [_pMaroon, _pDeep]),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: _pMaroon.withValues(alpha: 0.35), blurRadius: 14, offset: const Offset(0, 6))],
      ),
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        onPressed: busy ? null : onTap,
        icon: busy
            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
            : Icon(icon, size: 20, color: _pGold),
        label: Text(busy ? 'Please wait...' : text,
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15.5, color: Colors.white)),
      ),
    ),
  );

  // ── TAB 1: User list ──
  List<Widget> _userListTab() {
    final q = _searchCtrl.text.trim().toLowerCase();
    final types = {for (final u in _users) if (u.userType.isNotEmpty) u.userType}.toList()..sort();
    final list = _users.where((u) {
      if (_typeFilter != 'All' && u.userType != _typeFilter) return false;
      if (_statusFilter == 'Active' && !u.isActive) return false;
      if (_statusFilter == 'Inactive' && u.isActive) return false;
      if (q.isEmpty) return true;
      return [u.fullName, u.empCode, u.mobile, u.email, u.userType].any((x) => x.toLowerCase().contains(q));
    }).toList();
    final active = _users.where((u) => u.isActive).length;

    return [
      _hero(Icons.groups_rounded, 'Office User List', 'Office staff & managers (Associates and Customers are managed separately)',
          trailing: IconButton(
            tooltip: 'Add User',
            onPressed: () => setState(() {
              _clearForm();
              _activeTab = 0;
            }),
            icon: const Icon(Icons.person_add_alt_1_rounded, color: _pGold),
          )),
      const SizedBox(height: 12),
      Row(children: [
        _stat('Total', _users.length, _pMaroon, Icons.people_alt_rounded),
        const SizedBox(width: 8),
        _stat('Active', active, _pGreen, Icons.verified_rounded),
        const SizedBox(width: 8),
        _stat('Inactive', _users.length - active, _pRed, Icons.block_rounded),
      ]),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: _cardDeco(),
        child: Column(children: [
          TextField(
            controller: _searchCtrl,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontWeight: FontWeight.w700, color: _pInk),
            decoration: _deco('Search by code, name, mobile...', Icons.search_rounded,
                suffix: _searchCtrl.text.isEmpty
                    ? null
                    : IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18),
                  onPressed: () => setState(_searchCtrl.clear),
                )),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: _filterDrop(Icons.work_outline_rounded, _typeFilter, ['All', ...types],
                      (v) => setState(() => _typeFilter = v), allLabel: 'All User Types (${types.length})'),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _filterDrop(Icons.toggle_on_outlined, _statusFilter, const ['All', 'Active', 'Inactive'],
                      (v) => setState(() => _statusFilter = v), allLabel: 'All Status'),
            ),
          ]),
        ]),
      ),
      const SizedBox(height: 10),
      Row(children: [
        Text('${list.length} user(s)', style: const TextStyle(fontSize: 12.5, color: _pSlate, fontWeight: FontWeight.w800)),
        const Spacer(),
        TextButton.icon(
          onPressed: _isLoadingUsers ? null : _loadUsersData,
          icon: const Icon(Icons.refresh_rounded, size: 18, color: _pMaroon),
          label: const Text('Refresh', style: TextStyle(color: _pMaroon, fontWeight: FontWeight.w800)),
        ),
      ]),
      if (_isLoadingUsers && _users.isEmpty)
        const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(color: _pMaroon)))
      else if (list.isEmpty)
        _empty(Icons.person_search_rounded, _users.isEmpty ? 'No user added yet' : 'No user matches your search')
      else
        for (var i = 0; i < list.length; i++) _userCard(list[i], i + 1),
    ];
  }

  Widget _stat(String label, int value, Color color, IconData icon) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
      decoration: _cardDeco(),
      child: Row(children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
          child: Icon(icon, size: 16, color: color),
        ),
        const SizedBox(width: 8),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('$value', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: color)),
          Text(label, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: _pSlate)),
        ]),
      ]),
    ),
  );

  Widget _filterDrop(IconData icon, String value, List<String> items, ValueChanged<String> onChanged, {required String allLabel}) =>
      DropdownButtonFormField<String>(
        key: ValueKey('f-$allLabel-$value'),
        initialValue: items.contains(value) ? value : 'All',
        isExpanded: true,
        borderRadius: BorderRadius.circular(14),
        dropdownColor: Colors.white,
        decoration: _deco('', icon),
        items: [
          for (final i in items)
            DropdownMenuItem(
              value: i,
              child: Text(i == 'All' ? allLabel : i,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: _pInk)),
            ),
        ],
        onChanged: (v) => onChanged(v ?? 'All'),
      );

  Widget _empty(IconData icon, String text) => Container(
    margin: const EdgeInsets.only(top: 6),
    padding: const EdgeInsets.all(30),
    decoration: _cardDeco(),
    child: Column(children: [
      Icon(icon, size: 46, color: _pSlate.withValues(alpha: 0.5)),
      const SizedBox(height: 8),
      Text(text, style: const TextStyle(color: _pSlate, fontWeight: FontWeight.w800)),
    ]),
  );

  Widget _initials(String name, {double size = 46}) {
    final w = name.trim().split(RegExp(r'\s+')).where((x) => x.isNotEmpty).toList();
    final t = w.isEmpty ? '?' : (w.length > 1 ? '${w[0][0]}${w[1][0]}' : w[0][0]).toUpperCase();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(colors: [_pMaroon, _pDeep]),
        border: Border.all(color: _pGold, width: 1.6),
      ),
      child: Text(t, style: TextStyle(color: _pGold, fontWeight: FontWeight.w900, fontSize: size * 0.34)),
    );
  }

  Widget _avatar(UserDetailItem u) {
    if (u.photo.startsWith('data:image')) {
      try {
        return Container(
          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _pGold, width: 1.6)),
          child: ClipOval(child: Image.memory(base64Decode(u.photo.split(',').last), width: 46, height: 46, fit: BoxFit.cover)),
        );
      } catch (_) {}
    }
    return _initials(u.fullName);
  }

  Widget _pill(String text, Color color, {IconData? icon}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      if (icon != null) ...[Icon(icon, size: 11, color: color), const SizedBox(width: 3)],
      Text(text, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: color)),
    ]),
  );

  Widget _userCard(UserDetailItem u, int sn) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: _cardDeco(),
      child: Column(children: [
        Row(children: [
          _avatar(u),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(u.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: _pInk)),
              const SizedBox(height: 4),
              Wrap(spacing: 6, runSpacing: 4, children: [
                _pill(u.empCode.isEmpty ? '—' : u.empCode, _pMaroon, icon: Icons.badge_outlined),
                if (u.userType.isNotEmpty) _pill(u.userType, _pGoldDark),
              ]),
            ]),
          ),
          _pill(u.isActive ? 'Active' : 'Inactive', u.isActive ? _pGreen : _pRed,
              icon: u.isActive ? Icons.circle : Icons.block_rounded),
        ]),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: const Color(0xFFFBF8F4), borderRadius: BorderRadius.circular(14)),
          child: Column(children: [
            _infoRow(Icons.phone_iphone_rounded, u.mobile.isEmpty ? '—' : '+91 ${u.mobile}',
                Icons.event_available_rounded, u.joiningDate.isEmpty ? '—' : _toUiDate(u.joiningDate)),
            const SizedBox(height: 6),
            Row(children: [
              const Icon(Icons.alternate_email_rounded, size: 14, color: _pSlate),
              const SizedBox(width: 6),
              Expanded(
                child: Text(u.email.isEmpty ? '—' : u.email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: _pInk)),
              ),
            ]),
          ]),
        ),
        const SizedBox(height: 10),
        Row(children: [
          _miniBtn(Icons.visibility_outlined, 'View', const Color(0xFF0369A1), () => _showUserDetails(u)),
          const SizedBox(width: 6),
          _miniBtn(Icons.edit_outlined, 'Edit', _pGoldDark, () => _startEdit(u)),
          const SizedBox(width: 6),
          _miniBtn(Icons.shield_outlined, 'Rights', _pMaroon, () {
            setState(() {
              _selectedUserId = u.id;
              _activeTab = 2;
            });
            _loadUserPermissions(u.id);
          }),
          const Spacer(),
          _miniBtn(u.isActive ? Icons.person_off_outlined : Icons.how_to_reg_rounded, u.isActive ? 'Deactivate' : 'Activate',
              u.isActive ? _pRed : _pGreen, () => _toggleUser(u)),
        ]),
      ]),
    );
  }

  Widget _infoRow(IconData i1, String t1, IconData i2, String t2) => Row(children: [
    Icon(i1, size: 14, color: _pSlate),
    const SizedBox(width: 6),
    Expanded(child: Text(t1, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: _pInk))),
    Icon(i2, size: 14, color: _pSlate),
    const SizedBox(width: 6),
    Text(t2, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: _pInk)),
  ]);

  Widget _miniBtn(IconData icon, String label, Color color, VoidCallback onTap) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(10),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: color)),
      ]),
    ),
  );

  void _showUserDetails(UserDetailItem u) {
    Widget line(IconData i, String k, String v) => v.trim().isEmpty
        ? const SizedBox.shrink()
        : Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(children: [
        Icon(i, size: 17, color: _pMaroon),
        const SizedBox(width: 10),
        SizedBox(width: 110, child: Text(k, style: const TextStyle(color: _pSlate, fontWeight: FontWeight.w700, fontSize: 12.5))),
        Expanded(child: Text(v, style: const TextStyle(color: _pInk, fontWeight: FontWeight.w800, fontSize: 13))),
      ]),
    );
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.85),
          child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(18, 10, 18, 18), children: [
            Center(
              child: Container(width: 42, height: 4, decoration: BoxDecoration(color: _pLine, borderRadius: BorderRadius.circular(4))),
            ),
            const SizedBox(height: 14),
            Row(children: [
              _avatar(u),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(u.fullName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: _pMaroon)),
                  Text('${u.empCode} • ${u.userType}', style: const TextStyle(fontSize: 12, color: _pSlate, fontWeight: FontWeight.w700)),
                ]),
              ),
              _pill(u.isActive ? 'Active' : 'Inactive', u.isActive ? _pGreen : _pRed),
            ]),
            const Divider(height: 26),
            line(Icons.phone_iphone_rounded, 'Mobile', u.mobile),
            line(Icons.alternate_email_rounded, 'Email', u.email),
            line(Icons.event_available_rounded, 'Joining Date', _toUiDate(u.joiningDate)),
            line(Icons.cake_outlined, 'DOB', _toUiDate(u.dob)),
            line(Icons.school_outlined, 'Qualification', u.qualification),
            line(Icons.account_balance_outlined, 'Bank', u.bankName),
            line(Icons.numbers_rounded, 'Account No', u.accountNumber),
            line(Icons.qr_code_2_rounded, 'IFSC', u.ifscCode),
            line(Icons.person_pin_outlined, 'Contact Person', u.contactPerson),
            line(Icons.call_outlined, 'Contact No', u.emergencyContact),
            line(Icons.bloodtype_outlined, 'Blood Group', u.bloodGroup),
            line(Icons.description_outlined, 'Document', [u.documentType, u.documentNo].where((x) => x.isNotEmpty).join(' – ')),
            line(Icons.credit_card_rounded, 'PAN', u.panNo),
          ]),
        ),
      ),
    );
  }

  // ── TAB 2: Set permission ──
  List<Widget> _setPermissionTab() {
    final user = _selectedUser;
    final activeUsers = _users.where((u) => u.isActive || u.id == _selectedUserId).toList();
    final count = _granted.length;
    return [
      _hero(Icons.shield_outlined, 'Set User Permissions', 'Choose what each office user can view, create, edit or delete'),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: _cardDeco(),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _label('Select User to Configure Permissions *'),
          DropdownButtonFormField<String>(
            key: ValueKey('perm-user-$_selectedUserId-${_users.length}'),
            initialValue: activeUsers.any((u) => u.id == _selectedUserId) ? _selectedUserId : null,
            isExpanded: true,
            borderRadius: BorderRadius.circular(14),
            dropdownColor: Colors.white,
            hint: const Text('Select user', style: TextStyle(color: Color(0xFF94A3B8))),
            decoration: _deco('Select user', Icons.person_search_rounded),
            items: [
              for (final u in activeUsers)
                DropdownMenuItem(
                  value: u.id,
                  child: Text('${u.fullName} (${u.empCode}) — ${u.userType.toUpperCase()}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: _pInk)),
                ),
            ],
            onChanged: (v) {
              if (v == null) return;
              setState(() => _selectedUserId = v);
              _loadUserPermissions(v);
            },
          ),
          if (user != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFBF1F2),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _pMaroon.withValues(alpha: 0.12)),
              ),
              child: Row(children: [
                _initials(user.fullName, size: 38),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Editing: ${user.fullName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w900, color: _pInk, fontSize: 13.5)),
                    const SizedBox(height: 3),
                    Wrap(spacing: 6, children: [
                      _pill(user.empCode, _pMaroon),
                      if (user.userType.isNotEmpty) _pill(user.userType.toUpperCase(), _pGoldDark),
                    ]),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: count / _totalPerms,
                    minHeight: 8,
                    backgroundColor: const Color(0xFFF1F5F9),
                    valueColor: const AlwaysStoppedAnimation(_pGoldDark),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text('$count of $_totalPerms active',
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: _pMaroon)),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: _outlineBtn(Icons.done_all_rounded, 'Grant All', _pGreen, () {
                  setState(() {
                    for (final g in _permGroups) {
                      for (final i in g.items) {
                        for (final a in i.actions) {
                          _granted.add(_key(g, i, a));
                        }
                      }
                    }
                  });
                }),
              ),
              const SizedBox(width: 8),
              Expanded(child: _outlineBtn(Icons.remove_done_rounded, 'Revoke All', _pRed, () => setState(_granted.clear))),
            ]),
          ],
        ]),
      ),
      if (user == null)
        _empty(Icons.touch_app_outlined, 'Select a user to set permissions')
      else if (_isLoadingDetails)
        const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(color: _pMaroon)))
      else ...[
          for (final g in _permGroups) _groupCard(g),
          const SizedBox(height: 16),
          _primaryButton('Save Permissions', Icons.save_rounded, _savingPerms, _savePermissions),
        ],
    ];
  }

  Widget _outlineBtn(IconData icon, String label, Color color, VoidCallback onTap) => OutlinedButton.icon(
    style: OutlinedButton.styleFrom(
      foregroundColor: color,
      side: BorderSide(color: color.withValues(alpha: 0.5)),
      backgroundColor: color.withValues(alpha: 0.05),
      minimumSize: const Size(0, 44),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    onPressed: onTap,
    icon: Icon(icon, size: 18),
    label: Text(label, style: const TextStyle(fontWeight: FontWeight.w900)),
  );

  Widget _groupCard(_PermGroup g) {
    final on = [
      for (final i in g.items)
        for (final a in i.actions)
          if (_granted.contains(_key(g, i, a))) 1,
    ].length;
    final all = on == g.total;
    final open = _openGroups.contains(g.name);
    return Container(
      margin: const EdgeInsets.only(top: 12),
      decoration: _cardDeco(),
      clipBehavior: Clip.antiAlias,
      child: Column(children: [
        InkWell(
          onTap: () => setState(() => open ? _openGroups.remove(g.name) : _openGroups.add(g.name)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 6, 12),
            child: Row(children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: on > 0 ? const LinearGradient(colors: [_pMaroon, _pDeep]) : null,
                  color: on > 0 ? null : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(g.icon, size: 20, color: on > 0 ? _pGold : _pSlate),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(g.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: _pInk)),
                  const SizedBox(height: 2),
                  Text('$on / ${g.total} actions allowed',
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: on > 0 ? _pGoldDark : _pSlate)),
                ]),
              ),
              Transform.scale(
                scale: 0.85,
                child: Switch(
                  value: all,
                  activeThumbColor: _pGold,
                  activeTrackColor: _pMaroon,
                  onChanged: (v) => setState(() {
                    for (final i in g.items) {
                      for (final a in i.actions) {
                        v ? _granted.add(_key(g, i, a)) : _granted.remove(_key(g, i, a));
                      }
                    }
                  }),
                ),
              ),
              Icon(open ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded, color: _pSlate),
            ]),
          ),
        ),
        if (open)
          Container(
            color: const Color(0xFFFBF8F4),
            padding: const EdgeInsets.fromLTRB(10, 4, 10, 10),
            child: Column(children: [for (final i in g.items) _itemCard(g, i)]),
          ),
      ]),
    );
  }

  Widget _itemCard(_PermGroup g, _PermItem i) {
    final allOn = i.actions.every((a) => _granted.contains(_key(g, i, a)));
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: allOn ? _pGold.withValues(alpha: 0.6) : _pLine),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(i.title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: _pInk))),
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => setState(() {
              for (final a in i.actions) {
                allOn ? _granted.remove(_key(g, i, a)) : _granted.add(_key(g, i, a));
              }
            }),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              child: Text(allOn ? 'Uncheck All' : 'Check All',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: _pMaroon)),
            ),
          ),
        ]),
        const SizedBox(height: 8),
        Wrap(spacing: 6, runSpacing: 6, children: [for (final a in i.actions) _actionChip(g, i, a)]),
      ]),
    );
  }

  static const _actionIcons = {
    'View': Icons.visibility_outlined,
    'Create': Icons.add_circle_outline_rounded,
    'Edit': Icons.edit_outlined,
    'Delete': Icons.delete_outline_rounded,
    'Export': Icons.file_download_outlined,
    'Update': Icons.update_rounded,
    'Process': Icons.payments_outlined,
    'Approve/Reject': Icons.rule_rounded,
  };

  Widget _actionChip(_PermGroup g, _PermItem i, String a) {
    final k = _key(g, i, a);
    final on = _granted.contains(k);
    final color = a == 'Delete' ? _pRed : _pMaroon;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => setState(() => on ? _granted.remove(k) : _granted.add(k)),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: on ? color : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: on ? color : _pLine),
          boxShadow: on ? [BoxShadow(color: color.withValues(alpha: 0.25), blurRadius: 6, offset: const Offset(0, 2))] : null,
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(on ? Icons.check_circle_rounded : (_actionIcons[a] ?? Icons.circle_outlined),
              size: 15, color: on ? _pGold : _pSlate),
          const SizedBox(width: 5),
          Text(a, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: on ? Colors.white : _pInk)),
        ]),
      ),
    );
  }
}