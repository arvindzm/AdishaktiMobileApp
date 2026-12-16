library;

/// Permission and User Management Data Models for Adi Shakti Admin Panel.

class UserDetailItem {
  final String id;
  String empCode;
  String joiningDate;
  String userType; // 'Admin', 'Associate', 'Customer', 'Manager'
  String fullName;
  String mobile;
  String email;
  String dob;
  String qualification;
  String bankName;
  String accountNumber;
  String ifscCode;
  String emergencyContact;
  String contactPerson;
  String bloodGroup;
  String panNo;
  String documentType;
  String documentNo;
  String expiryDate;
  String photo; // data:image/...;base64,... or URL
  String documentScan;
  String loginId;
  /// Plain password only if the server sends it (normally it is stored encrypted and never sent).
  String password;
  bool isActive;
  bool hasIdentityUpload;
  List<String> permissions; // permission keys, e.g. master_project_view

  UserDetailItem({
    required this.id,
    required this.empCode,
    required this.joiningDate,
    required this.userType,
    required this.fullName,
    required this.mobile,
    required this.email,
    required this.dob,
    required this.qualification,
    required this.bankName,
    required this.accountNumber,
    required this.ifscCode,
    required this.emergencyContact,
    this.contactPerson = '',
    this.bloodGroup = '',
    this.panNo = '',
    this.documentType = '',
    this.documentNo = '',
    this.expiryDate = '',
    this.photo = '',
    this.documentScan = '',
    this.loginId = '',
    this.password = '',
    this.isActive = true,
    this.hasIdentityUpload = false,
    this.permissions = const [],
  });

  /// Record from GET /users  (nested: bankDetails, emergencyContact, identity)
  factory UserDetailItem.fromApi(Map<String, dynamic> j) {
    Map<String, dynamic> sub(String k) => j[k] is Map ? Map<String, dynamic>.from(j[k]) : <String, dynamic>{};
    final bank = sub('bankDetails');
    final emer = sub('emergencyContact');
    final idn = sub('identity');
    String v(List<String> keys, [List<Map<String, dynamic>> extra = const []]) {
      for (final m in [...extra, j]) {
        for (final k in keys) {
          final x = m[k];
          if (x != null && x is! Map && x is! List && x.toString().trim().isNotEmpty) return x.toString().trim();
        }
      }
      return '';
    }

    final activeRaw = j['isActive'] ?? j['active'];
    final status = v(['status']).toLowerCase();
    final active = activeRaw is bool
        ? activeRaw
        : activeRaw != null
        ? activeRaw.toString().toLowerCase() == 'true'
        : (status.isEmpty || status == 'active' || status == 'true');
    final perms = j['permissions'];
    return UserDetailItem(
      id: v(['id', '_id', 'userId']),
      empCode: v(['employeeCode', 'empCode']),
      joiningDate: v(['joiningDate']).split('T').first,
      userType: v(['userType', 'designation', 'role']),
      fullName: v(['fullName', 'name']),
      mobile: v(['mobileNo', 'mobile', 'phone']),
      email: v(['emailId', 'email']),
      dob: v(['dob']).split('T').first,
      qualification: v(['qualification']),
      bankName: v(['bankName'], [bank]),
      accountNumber: v(['accountNumber', 'accountNo'], [bank]),
      ifscCode: v(['ifscCode', 'ifsc'], [bank]),
      emergencyContact: v(['contactNo', 'contactNumber'], [emer]),
      contactPerson: v(['contactPerson'], [emer]),
      bloodGroup: v(['bloodGroup'], [emer]),
      panNo: v(['panNo', 'pan'], [idn]),
      documentType: v(['documentType'], [idn]),
      documentNo: v(['documentNo'], [idn]),
      expiryDate: v(['expiryDate'], [idn]).split('T').first,
      photo: v(['photo', 'photoUrl', 'profilePhoto'], [idn]),
      documentScan: v(['documentScan'], [idn]),
      loginId: v(['loginId', 'username', 'employeeCode']),
      password: _plainOnly(v(['plainPassword', 'temporaryPassword', 'tempPass', 'passwordText', 'visiblePassword', 'initialPassword', 'tempPassword', 'password'])),
      isActive: active,
      hasIdentityUpload: v(['documentScan', 'photo'], [idn]).isNotEmpty,
      permissions: perms is List
          ? [
        for (final p in perms)
          if (p != null && '$p'.trim().isNotEmpty) '$p'.trim()
      ]
          : const [],
    );
  }

  /// Body for POST /users and PUT /users/:id
  Map<String, dynamic> toApiJson({String password = ''}) => {
    'fullName': fullName,
    if (empCode.isNotEmpty) 'employeeCode': empCode,
    'emailId': email,
    'mobileNo': mobile,
    if (password.isNotEmpty) 'password': password,
    'userType': userType,
    'joiningDate': joiningDate,
    'dob': dob,
    'qualification': qualification,
    'isActive': isActive,
    'bankDetails': {
      'bankName': bankName,
      'accountNumber': accountNumber,
      'ifscCode': ifscCode.toUpperCase(),
    },
    'emergencyContact': {
      'contactPerson': contactPerson,
      'contactNo': emergencyContact,
      'bloodGroup': bloodGroup,
    },
    'identity': {
      'documentType': documentType,
      'documentNo': documentNo,
      'expiryDate': expiryDate,
      'panNo': panNo.toUpperCase(),
      'photo': photo,
      'documentScan': documentScan,
    },
    'permissions': permissions,
  };

  factory UserDetailItem.fromJson(Map<String, dynamic> json) {
    return UserDetailItem(
      id: json['id'] as String? ?? '',
      empCode: json['empCode'] as String? ?? '',
      joiningDate: json['joiningDate'] as String? ?? '',
      userType: json['userType'] as String? ?? 'Associate',
      fullName: json['fullName'] as String? ?? '',
      mobile: json['mobile'] as String? ?? '',
      email: json['email'] as String? ?? '',
      dob: json['dob'] as String? ?? '',
      qualification: json['qualification'] as String? ?? '',
      bankName: json['bankName'] as String? ?? '',
      accountNumber: json['accountNumber'] as String? ?? '',
      ifscCode: json['ifscCode'] as String? ?? '',
      emergencyContact: json['emergencyContact'] as String? ?? '',
      isActive: json['isActive'] as bool? ?? true,
      hasIdentityUpload: json['hasIdentityUpload'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'empCode': empCode,
    'joiningDate': joiningDate,
    'userType': userType,
    'fullName': fullName,
    'mobile': mobile,
    'email': email,
    'dob': dob,
    'qualification': qualification,
    'bankName': bankName,
    'accountNumber': accountNumber,
    'ifscCode': ifscCode,
    'emergencyContact': emergencyContact,
    'isActive': isActive,
    'hasIdentityUpload': hasIdentityUpload,
  };
}

class SubmenuPermission {
  final String menuName;
  final String submenuName;
  bool canView;
  bool canAdd;
  bool canEdit;
  bool canDelete;

  SubmenuPermission({
    required this.menuName,
    required this.submenuName,
    this.canView = true,
    this.canAdd = true,
    this.canEdit = true,
    this.canDelete = false,
  });

  factory SubmenuPermission.fromJson(Map<String, dynamic> json) {
    return SubmenuPermission(
      menuName: json['menuName'] as String? ?? '',
      submenuName: json['submenuName'] as String? ?? '',
      canView: json['canView'] as bool? ?? true,
      canAdd: json['canAdd'] as bool? ?? true,
      canEdit: json['canEdit'] as bool? ?? true,
      canDelete: json['canDelete'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'menuName': menuName,
    'submenuName': submenuName,
    'canView': canView,
    'canAdd': canAdd,
    'canEdit': canEdit,
    'canDelete': canDelete,
  };
}

/// Result of POST /hr/employees (credentials are shown only once).
/// Hides hashed values (bcrypt / argon / sha) – only a readable password is shown.
String _plainOnly(String p) {
  if (p.isEmpty) return '';
  if (RegExp(r'^\$(2[aby]?|argon2|pbkdf2|scrypt)').hasMatch(p)) return '';
  if (p.length >= 40 && RegExp(r'^[A-Za-z0-9+/=.$]+$').hasMatch(p)) return '';
  return p;
}

class EmployeeCreateResult {
  final String message;
  final String id;
  final String employeeCode;
  final String loginId;
  final String initialPassword;

  const EmployeeCreateResult({
    required this.message,
    required this.id,
    required this.employeeCode,
    required this.loginId,
    required this.initialPassword,
  });
}

/// One row of the Permission Matrix (module-level rights).
class ModulePermission {
  final String module;
  bool view;
  bool create;
  bool edit;
  bool delete;
  bool export;

  ModulePermission({
    required this.module,
    this.view = false,
    this.create = false,
    this.edit = false,
    this.delete = false,
    this.export = false,
  });

  factory ModulePermission.fromJson(Map<String, dynamic> j) {
    bool b(String k) => j[k] == true || j[k].toString() == 'true';
    return ModulePermission(
      module: (j['module'] ?? '').toString(),
      view: b('view'),
      create: b('create'),
      edit: b('edit'),
      delete: b('delete'),
      export: b('export'),
    );
  }

  Map<String, dynamic> toJson() => {
    'module': module,
    'view': view,
    'create': create,
    'edit': edit,
    'delete': delete,
    'export': export,
  };
}

/// One action of a permission item, e.g. ("View", "master_project_view").
class PermAction {
  final String label;
  final String key;
  const PermAction(this.label, this.key);
}

/// One screen inside a module, e.g. "Project Master" with View / Create / Edit / Delete.
class PermCatalogItem {
  final String title;
  final List<PermAction> actions;
  PermCatalogItem(this.title, this.actions);
}

/// One module of GET /users/permissions/catalog.
class PermCatalogGroup {
  final String name;
  final List<PermCatalogItem> items;
  PermCatalogGroup(this.name, this.items);
  int get total => items.fold(0, (a, i) => a + i.actions.length);
  List<String> get keys => [
    for (final i in items)
      for (final a in i.actions) a.key
  ];

  static const _words = {
    'adduser': 'Add User',
    'userlist': 'User List',
    'setpermission': 'Set Permission',
    'plotsize': 'Plot Size',
    'plc': 'PLC',
    'emi': 'EMI',
    'tds': 'TDS',
    'kyc': 'KYC',
  };
  static const _modules = {
    'master': 'Masters',
    'masters': 'Masters',
    'perm': 'Permission',
    'permission': 'Permission',
    'team': 'Team',
    'associate': 'Associates',
    'customer': 'Customers',
    'plot': 'Plot & Booking',
    'booking': 'Plot & Booking',
    'dashboard': 'Dashboard',
    'report': 'Reports',
    'account': 'Accounts',
  };

  static String _title(String s) {
    final w = _words[s.toLowerCase()];
    if (w != null) return w;
    return s
        .split(RegExp(r'[_\s-]+'))
        .where((x) => x.isNotEmpty)
        .map((x) => _words[x.toLowerCase()] ?? '${x[0].toUpperCase()}${x.substring(1)}')
        .join(' ');
  }

  /// "master_project_view" -> ("Project", "View")
  static (String, String) splitKey(String key) {
    final parts = key.split(RegExp(r'[_.:]')).where((x) => x.isNotEmpty).toList();
    if (parts.length >= 3) return (_title(parts.sublist(1, parts.length - 1).join('_')), _title(parts.last));
    if (parts.length == 2) return (_title(parts.first), _title(parts.last));
    return (_title(key), 'Allow');
  }

  static String moduleOfKey(String key) {
    final p = key.split(RegExp(r'[_.:]')).first.toLowerCase();
    return _modules[p] ?? _title(p);
  }

  static String _keyOf(dynamic e) {
    if (e is Map) {
      for (final k in ['key', 'permission', 'value', 'id', 'name']) {
        final v = e[k];
        if (v != null && '$v'.contains('_')) return '$v'.trim();
      }
      return '';
    }
    return '$e'.trim();
  }

  static List<String> _keysIn(dynamic v) {
    if (v is List) return [for (final e in v) _keyOf(e)].where((x) => x.isNotEmpty).toList();
    if (v is Map) {
      for (final k in ['permissions', 'items', 'keys', 'actions', 'children']) {
        if (v[k] != null) return _keysIn(v[k]);
      }
      // {"master_project_view": "View Project", ...}
      final ks = v.keys.map((e) => '$e').where((k) => k.contains('_')).toList();
      if (ks.isNotEmpty) return ks;
      final out = <String>[];
      for (final x in v.values) {
        out.addAll(_keysIn(x));
      }
      return out;
    }
    return const [];
  }

  static List<PermCatalogItem> _items(List<String> keys) {
    final byItem = <String, List<PermAction>>{};
    for (final k in keys) {
      final (item, action) = splitKey(k);
      byItem.putIfAbsent(item, () => []).add(PermAction(action, k));
    }
    return [for (final e in byItem.entries) PermCatalogItem(e.key, e.value)];
  }

  /// Accepts: {catalog: {Module: [keys]}} / {catalog: [{module, permissions:[...]}]} / {allKeys: [...]}
  static List<PermCatalogGroup> parse(dynamic res) {
    final root = res is Map && res['data'] is Map ? res['data'] as Map : res;
    final groups = <PermCatalogGroup>[];
    final cat = root is Map ? (root['catalog'] ?? root['modules'] ?? root['groups']) : root;
    if (cat is Map) {
      cat.forEach((name, v) {
        final label = v is Map ? (v['label'] ?? v['title'] ?? v['name'] ?? name).toString() : name.toString();
        final keys = _keysIn(v);
        if (keys.isNotEmpty) groups.add(PermCatalogGroup(_title(label), _items(keys)));
      });
    } else if (cat is List) {
      for (final g in cat) {
        if (g is! Map) continue;
        final name = (g['module'] ?? g['label'] ?? g['title'] ?? g['name'] ?? g['group'] ?? '').toString();
        final keys = _keysIn(g);
        if (keys.isNotEmpty) groups.add(PermCatalogGroup(name.isEmpty ? moduleOfKey(keys.first) : _title(name), _items(keys)));
      }
    }
    if (groups.isEmpty && root is Map && root['allKeys'] is List) {
      final byModule = <String, List<String>>{};
      for (final k in _keysIn(root['allKeys'])) {
        byModule.putIfAbsent(moduleOfKey(k), () => []).add(k);
      }
      byModule.forEach((m, ks) => groups.add(PermCatalogGroup(m, _items(ks))));
    }
    return groups;
  }
}
