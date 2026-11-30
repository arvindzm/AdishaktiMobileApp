library;

/// Data models for the Admin Team Module (Tree View, Direct, Downline & Customer Hierarchy).

class AssociateNode {
  final String associateId;
  String name;
  String mobile;
  String joiningDate;
  String sponsorId;
  String sponsorName;
  String designation;
  String legPosition; // 'Left', 'Right', 'Root'
  int totalDirects;
  int totalDownline;
  int level;
  String status; // 'Active', 'Inactive'
  List<AssociateNode> children;

  AssociateNode({
    required this.associateId,
    required this.name,
    required this.mobile,
    required this.joiningDate,
    required this.sponsorId,
    required this.sponsorName,
    required this.designation,
    required this.legPosition,
    required this.totalDirects,
    required this.totalDownline,
    this.level = 0,
    required this.status,
    List<AssociateNode>? children,
  }) : children = children ?? [];

  factory AssociateNode.fromJson(Map<String, dynamic> json) {
    return AssociateNode(
      associateId: json['associateId'] as String? ?? '',
      name: json['name'] as String? ?? '',
      mobile: json['mobile'] as String? ?? '',
      joiningDate: json['joiningDate'] as String? ?? '',
      sponsorId: json['sponsorId'] as String? ?? '',
      sponsorName: json['sponsorName'] as String? ?? '',
      designation: json['designation'] as String? ?? 'Associate',
      legPosition: json['legPosition'] as String? ?? 'Left',
      totalDirects: (json['totalDirects'] as num?)?.toInt() ?? 0,
      totalDownline: (json['totalDownline'] as num?)?.toInt() ?? 0,
      level: (json['level'] as num?)?.toInt() ?? 0,
      status: json['status'] as String? ?? 'Active',
      children: (json['children'] as List<dynamic>?)
              ?.map((c) => AssociateNode.fromJson(c as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() => {
        'associateId': associateId,
        'name': name,
        'mobile': mobile,
        'joiningDate': joiningDate,
        'sponsorId': sponsorId,
        'sponsorName': sponsorName,
        'designation': designation,
        'legPosition': legPosition,
        'totalDirects': totalDirects,
        'totalDownline': totalDownline,
        'level': level,
        'status': status,
        'children': children.map((c) => c.toJson()).toList(),
      };
}

/// Model representing an Associate record in the Admin Team Tree Directory.
class TeamAssociateModel {
  final String id;
  final String loginId;
  final String firstName;
  final String lastName;
  final String fullName;
  final String mobile;
  final String email;
  final String aadhaar;
  final String pan;
  final String designation;
  final String registrationType;
  final String sponsorId;
  final String sponsorName;
  final int totalCustomers;
  final int totalDownline;
  final String totalBusiness;
  final String joiningDate;
  final String status;
  final String city;
  final String address;

  TeamAssociateModel({
    required this.id,
    required this.loginId,
    required this.firstName,
    required this.lastName,
    required this.fullName,
    required this.mobile,
    this.email = '',
    this.aadhaar = '',
    this.pan = '',
    required this.designation,
    this.registrationType = 'Direct Associate',
    this.sponsorId = 'ROOT',
    this.sponsorName = 'Adi Shakti Head Office',
    this.totalCustomers = 0,
    this.totalDownline = 0,
    this.totalBusiness = '0.00',
    this.joiningDate = 'N/A',
    this.status = 'Active',
    this.city = 'N/A',
    this.address = '',
  });

  factory TeamAssociateModel.fromJson(Map<String, dynamic> json) {
    final rawName = (json['fullName'] ?? json['name'] ?? '').toString();
    String fName = (json['firstName'] ?? json['first_name'] ?? '').toString();
    String lName = (json['lastName'] ?? json['last_name'] ?? '').toString();

    if (fName.isEmpty && rawName.isNotEmpty) {
      final parts = rawName.trim().split(' ');
      fName = parts.first;
      if (parts.length > 1) lName = parts.sublist(1).join(' ');
    }

    final computedFullName = (fName.isNotEmpty || lName.isNotEmpty)
        ? '$fName $lName'.trim()
        : (rawName.isNotEmpty ? rawName : 'Associate');

    final code = (json['loginId'] ??
            json['associateCode'] ??
            json['associateId'] ??
            json['code'] ??
            json['id'] ??
            '')
        .toString();

    final desig = (json['designation'] ?? json['rank'] ?? json['level'] ?? 'Associate').toString();
    final regType = (json['registrationType'] ?? json['type'] ?? 'Direct Associate').toString();

    return TeamAssociateModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      loginId: code,
      firstName: fName,
      lastName: lName,
      fullName: computedFullName,
      mobile: (json['mobile'] ?? json['mobileNo'] ?? json['phone'] ?? '').toString(),
      email: (json['email'] ?? json['emailId'] ?? '').toString(),
      aadhaar: (json['aadhaar'] ?? json['aadharNo'] ?? '').toString(),
      pan: (json['pan'] ?? json['panNo'] ?? '').toString(),
      designation: desig,
      registrationType: regType,
      sponsorId: (json['sponsorId'] ?? json['sponsorCode'] ?? 'ROOT').toString(),
      sponsorName: (json['sponsorName'] ?? json['sponsor_name'] ?? 'Adi Shakti Head Office').toString(),
      totalCustomers: (json['totalCustomers'] ?? json['customerCount'] ?? json['customers'] as num?)?.toInt() ?? 0,
      totalDownline: (json['totalDownline'] ?? json['downlineCount'] ?? json['directs'] as num?)?.toInt() ?? 0,
      totalBusiness: (json['totalBusiness'] ?? json['networkBusiness'] ?? json['business'] ?? '0.00').toString(),
      joiningDate: (json['joiningDate'] ?? json['createdAt'] ?? 'N/A').toString().split('T').first,
      status: (json['status'] ?? 'Active').toString(),
      city: (json['city'] ?? json['district'] ?? 'N/A').toString(),
      address: (json['address'] ?? json['fullAddress'] ?? '').toString(),
    );
  }
}

/// Model representing a Customer registered under an Associate in the Team Tree.
class TeamCustomerModel {
  final String id;
  final String customerId;
  final String fullName;
  final String mobile;
  final String email;
  final String aadhaar;
  final String pan;
  final String address;
  final String joiningDate;
  final int totalBookings;
  final String totalAmount;
  final String status;
  final String associateCode;
  final String associateName;

  TeamCustomerModel({
    required this.id,
    required this.customerId,
    required this.fullName,
    required this.mobile,
    this.email = '',
    this.aadhaar = '',
    this.pan = '',
    this.address = '',
    this.joiningDate = 'N/A',
    this.totalBookings = 0,
    this.totalAmount = '0.00',
    this.status = 'Active',
    this.associateCode = '',
    this.associateName = '',
  });

  factory TeamCustomerModel.fromJson(Map<String, dynamic> json) {
    final rawName = (json['fullName'] ?? json['name'] ?? '').toString();
    final fName = (json['firstName'] ?? json['first_name'] ?? '').toString();
    final lName = (json['lastName'] ?? json['last_name'] ?? '').toString();
    final computedName = rawName.isNotEmpty
        ? rawName
        : ('$fName $lName'.trim().isNotEmpty ? '$fName $lName'.trim() : 'Customer');

    final code = (json['customerId'] ?? json['customerCode'] ?? json['code'] ?? json['loginId'] ?? json['id'] ?? '').toString();

    final assocCode = (json['associateCode'] ??
            json['associateId'] ??
            json['associate_id'] ??
            json['sponsorId'] ??
            json['sponsorCode'] ??
            json['introducerId'] ??
            json['referredBy'] ??
            json['agentId'] ??
            json['createdBy'] ??
            (json['associate'] is Map ? json['associate']['associateCode'] ?? json['associate']['associateId'] ?? json['associate']['_id'] : '') ??
            '')
        .toString();

    final assocName = (json['associateName'] ??
            json['associate_name'] ??
            json['sponsorName'] ??
            json['sponsor_name'] ??
            (json['associate'] is Map ? json['associate']['fullName'] ?? json['associate']['name'] : '') ??
            '')
        .toString();

    return TeamCustomerModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      customerId: code.isNotEmpty ? code : 'CUST-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
      fullName: computedName,
      mobile: (json['mobileNo'] ?? json['mobile'] ?? json['phone'] ?? '').toString(),
      email: (json['email'] ?? json['emailId'] ?? '').toString(),
      aadhaar: (json['aadhaar'] ?? json['aadharNo'] ?? '').toString(),
      pan: (json['pan'] ?? json['panNumber'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      joiningDate: (json['joiningDate'] ?? json['createdAt'] ?? json['created_at'] ?? 'N/A').toString().split('T').first,
      totalBookings: (json['totalBookings'] ?? json['bookingCount'] as num?)?.toInt() ?? 1,
      totalAmount: (json['totalAmount'] ?? json['amount'] ?? '0.00').toString(),
      status: (json['status'] ?? 'Active').toString(),
      associateCode: assocCode,
      associateName: assocName,
    );
  }
}
