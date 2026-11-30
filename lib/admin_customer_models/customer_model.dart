library;

/// Data models for the Customer Management Module in Adi Shakti.

class AssociateRef {
  final String associateCode;
  final String associateName;
  final bool isVerified;

  AssociateRef({
    required this.associateCode,
    required this.associateName,
    required this.isVerified,
  });

  factory AssociateRef.fromJson(Map<String, dynamic> json) {
    return AssociateRef(
      associateCode: (json['associateCode'] ?? json['associateId'] ?? json['code'] ?? '').toString(),
      associateName: (json['associateName'] ?? json['name'] ?? '').toString(),
      isVerified: json['isVerified'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'associateCode': associateCode,
        'associateName': associateName,
        'isVerified': isVerified,
      };
}

class CustomerRecord {
  final String id;
  final String customerId; // e.g. customerCode / CUST-1001 / Login ID
  final String customerCode;
  String firstName;
  String lastName;
  String mobile;
  String email;
  String panNumber;
  String relation;
  String relationName;
  String address;
  String associateId;
  String associateName;
  String joiningDate;
  String status; // 'Active', 'Pending', 'Booked', 'Inactive'
  String? password; // Provided on registration HTTP 201

  CustomerRecord({
    required this.id,
    required this.customerId,
    this.customerCode = '',
    required this.firstName,
    this.lastName = '',
    required this.mobile,
    this.email = '',
    this.panNumber = '',
    this.relation = 'Father',
    this.relationName = '',
    required this.address,
    required this.associateId,
    required this.associateName,
    required this.joiningDate,
    this.status = 'Active',
    this.password,
  });

  String get fullName {
    if (firstName.isNotEmpty && lastName.isNotEmpty) {
      return '$firstName $lastName';
    }
    return firstName.isNotEmpty ? firstName : customerId;
  }

  factory CustomerRecord.fromJson(Map<String, dynamic> json) {
    String pick(Map m, List<String> keys) {
      for (final k in keys) {
        final v = m[k];
        if (v != null && v is! Map && v is! List && v.toString().trim().isNotEmpty) return v.toString().trim();
      }
      return '';
    }

    // associate can come as plain fields OR as a nested object (populated Mongo ref)
    Map assoc = const {};
    for (final k in ['associate', 'associateId', 'referredBy', 'sponsor', 'associateDetails']) {
      if (json[k] is Map) {
        assoc = json[k] as Map;
        break;
      }
    }
    final assocFirst = pick(assoc, ['firstName', 'first_name', 'name', 'fullName']);
    final assocLast = pick(assoc, ['lastName', 'last_name']);
    final assocNameNested = assocLast.isNotEmpty && !assocFirst.endsWith(assocLast) ? '$assocFirst $assocLast' : assocFirst;

    final code = pick(json, ['customerCode', 'customerId', 'customerID', 'custCode', 'loginId', 'code', 'id', '_id']);
    var fName = pick(json, ['firstName', 'first_name', 'customerName', 'fullName', 'name']);
    var lName = pick(json, ['lastName', 'last_name']);
    if (lName.isNotEmpty && fName.endsWith(lName)) lName = '';

    return CustomerRecord(
      id: pick(json, ['_id', 'id']).isNotEmpty ? pick(json, ['_id', 'id']) : code,
      customerId: code,
      customerCode: code,
      firstName: fName,
      lastName: lName,
      mobile: pick(json, ['mobileNo', 'mobile', 'phone', 'mobileNumber', 'contact']),
      email: pick(json, ['email', 'emailId']),
      panNumber: pick(json, ['pan', 'panNumber', 'panNo']),
      relation: pick(json, ['relation']).isNotEmpty ? pick(json, ['relation']) : 'Father',
      relationName: pick(json, ['relationName', 'relation_name']),
      address: pick(json, ['address', 'fullAddress']),
      associateId: pick(json, ['associateCode', 'associateId', 'associate_id', 'associateLoginId', 'sponsorId']).isNotEmpty
          ? pick(json, ['associateCode', 'associateId', 'associate_id', 'associateLoginId', 'sponsorId'])
          : pick(assoc, ['loginId', 'associateCode', 'code']),
      associateName: pick(json, ['associateName', 'associate_name', 'sponsorName']).isNotEmpty
          ? pick(json, ['associateName', 'associate_name', 'sponsorName'])
          : assocNameNested,
      joiningDate: () {
        final raw = pick(json, ['joiningDate', 'joinDate', 'registrationDate', 'createdAt', 'created_at']);
        final d = DateTime.tryParse(raw);
        if (d == null) return raw;
        final l = d.toLocal();
        return '${l.day.toString().padLeft(2, '0')}/${l.month.toString().padLeft(2, '0')}/${l.year}';
      }(),
      status: json['status'] is bool
          ? (json['status'] == true ? 'Active' : 'Inactive')
          : json['isActive'] is bool && pick(json, ['status']).isEmpty
              ? (json['isActive'] == true ? 'Active' : 'Inactive')
              : (pick(json, ['status']).isNotEmpty ? pick(json, ['status']) : 'Active'),
      password: pick(json, ['password', 'temporaryPassword', 'tempPassword', 'plainPassword']).isEmpty
          ? null
          : pick(json, ['password', 'temporaryPassword', 'tempPassword', 'plainPassword']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'customerId': customerId,
        'customerCode': customerCode,
        'firstName': firstName,
        'lastName': lastName,
        'mobileNo': mobile,
        'email': email,
        'pan': panNumber,
        'relation': relation,
        'relationName': relationName,
        'address': address,
        'associateCode': associateId,
        'associateName': associateName,
        'joiningDate': joiningDate,
        'status': status,
        if (password != null) 'password': password,
      };
}
