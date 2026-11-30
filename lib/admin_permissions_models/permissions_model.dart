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
  bool isActive;
  bool hasIdentityUpload;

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
    this.isActive = true,
    this.hasIdentityUpload = false,
  });

  /// Record from GET /hr/employees
  factory UserDetailItem.fromApi(Map<String, dynamic> j) {
    String v(List<String> keys) {
      for (final k in keys) {
        final x = j[k];
        if (x != null && x.toString().trim().isNotEmpty) return x.toString().trim();
      }
      return '';
    }

    final status = v(['status']);
    return UserDetailItem(
      id: v(['id', '_id', 'userId']),
      empCode: v(['employeeCode', 'empCode']),
      joiningDate: v(['joiningDate']).split('T').first,
      userType: v(['userType', 'designation', 'role']),
      fullName: v(['fullName', 'name']),
      mobile: v(['mobileNo', 'mobile']),
      email: v(['emailId', 'email']),
      dob: v(['dob']).split('T').first,
      qualification: v(['qualification']),
      bankName: v(['bankName']),
      accountNumber: v(['accountNumber', 'accountNo']),
      ifscCode: v(['ifscCode']),
      emergencyContact: v(['contactNo', 'emergencyContact']),
      contactPerson: v(['contactPerson']),
      bloodGroup: v(['bloodGroup']),
      panNo: v(['panNo']),
      documentType: v(['documentType']),
      documentNo: v(['documentNo']),
      expiryDate: v(['expiryDate']).split('T').first,
      photo: v(['photo', 'photoUrl', 'profilePhoto']),
      documentScan: v(['documentScan']),
      loginId: v(['loginId', 'username']),
      isActive: status.isEmpty || status.toLowerCase() == 'active',
      hasIdentityUpload: v(['documentScan', 'photo']).isNotEmpty,
    );
  }

  /// Body for POST /hr/employees
  Map<String, dynamic> toApiJson() => {
    if (empCode.isNotEmpty) 'employeeCode': empCode,
    if (empCode.isNotEmpty) 'empCode': empCode,
    'joiningDate': joiningDate,
    'userType': userType,
    'designation': userType,
    'role': userType,
    'fullName': fullName,
    'name': fullName,
    'mobileNo': mobile,
    'mobile': mobile,
    'emailId': email,
    'email': email,
    'dob': dob,
    'qualification': qualification,
    'bankName': bankName,
    'accountNumber': accountNumber,
    'accountNo': accountNumber,
    'ifscCode': ifscCode.toUpperCase(),
    'contactPerson': contactPerson,
    'contactNo': emergencyContact,
    'bloodGroup': bloodGroup,
    'panNo': panNo.toUpperCase(),
    'documentType': documentType,
    'documentNo': documentNo,
    'expiryDate': expiryDate,
    'documentScan': documentScan,
    'photo': photo,
    'status': isActive ? 'Active' : 'Inactive',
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